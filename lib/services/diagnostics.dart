import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

/// 閃退／卡頓回報：Firebase Crashlytics＋Sentry（兩邊收到一樣的錯誤、breadcrumb 和目前分數）。
///
/// 只有呼叫過 [init] 才會送資料（正式版的 main 會呼叫）；測試和沒初始化時全部不做事。
/// Sentry 要編譯時帶 DSN：`--dart-define-from-file=config/sentry.json`（檔案不進 git），沒帶就只用 Crashlytics。
/// Sentry 另外會抓 iOS 的 App Hang（主執行緒卡超過 2 秒，卡死被滑掉也會在下次開 App 時送出）和 Android 的 ANR。
///
/// 除了閃退，另外抓兩種「卡住」：
/// - 單一畫面超過 [longFrame] 才畫完：當下回報一筆非致命錯誤。
/// - 遊戲中整個卡死、玩家只好把 App 滑掉：Crashlytics 抓不到，所以每局開始時記一個「進行中」標記，
///   正常結束或切到背景時清掉；下次打開 App 時標記還在，就回報上次停在幾分。
class Diagnostics {
  Diagnostics._();

  static const longFrame = Duration(seconds: 2);
  static const _roundKey = 'diag_round_in_progress';

  static const _sentryDsn = String.fromEnvironment('SENTRY_DSN');

  static FirebaseCrashlytics? _crashlytics;
  static bool _sentry = false;
  static SharedPreferences? _prefs;
  static String? _round; // 目前這局的描述（模式、分數、配對數），切到背景時用來暫存
  static bool _reportingLongFrame = false;

  static bool get enabled => _crashlytics != null || _sentry;

  /// 初始化 Firebase 和 Crashlytics，接上錯誤處理，並檢查上次是不是玩到一半就沒了。
  /// 任何一步失敗都只印 log，不影響遊戲。
  static Future<void> init() async {
    // Sentry 先初始化：它會接上 FlutterError／PlatformDispatcher 的錯誤處理，下面 Crashlytics 再串在它後面
    if (_sentryDsn.isNotEmpty) {
      try {
        await SentryFlutter.init((options) {
          options.dsn = _sentryDsn;
          options.environment = kReleaseMode ? 'production' : 'debug';
          options.sendDefaultPii = false;
          options.tracesSampleRate = 0; // 只要錯誤和卡頓，不收效能追蹤
          options.enableAppHangTracking = true;
          options.appHangTimeoutInterval = const Duration(seconds: 2);
          options.anrEnabled = true;
        });
        _sentry = true;
      } catch (e, st) {
        debugPrint('Sentry 初始化失敗：$e\n$st');
      }
    }
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      final crashlytics = FirebaseCrashlytics.instance;
      await crashlytics.setCrashlyticsCollectionEnabled(true);
      _crashlytics = crashlytics;
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        crashlytics.recordFlutterFatalError(details);
        previousOnError?.call(details);
      };
      final previousPlatformOnError = PlatformDispatcher.instance.onError;
      PlatformDispatcher.instance.onError = (error, stack) {
        crashlytics.recordError(error, stack, fatal: true);
        previousPlatformOnError?.call(error, stack);
        return true;
      };
    } catch (e, st) {
      debugPrint('Crashlytics 初始化失敗：$e\n$st');
      _crashlytics = null;
    }
    if (!enabled) return;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    WidgetsBinding.instance.addObserver(_LifecycleWatcher());
    _prefs = await SharedPreferences.getInstance();
    await _reportUnfinishedRound();
  }

  /// 留一筆 breadcrumb（出事時會一起附在報告裡）。
  static void log(String message) {
    _crashlytics?.log(message);
    if (_sentry) Sentry.addBreadcrumb(Breadcrumb(message: message, category: 'game'));
  }

  /// 回報一筆非致命錯誤。
  static void recordNonFatal(Object error, StackTrace? stack, {String? reason}) {
    _crashlytics?.recordError(error, stack, reason: reason, fatal: false);
    if (_sentry) {
      Sentry.captureException(error, stackTrace: stack, withScope: (scope) {
        if (reason != null) scope.setTag('reason', reason);
      });
    }
  }

  /// 開新的一局。
  static void roundStarted({required String mode, required bool feverStart}) {
    if (!enabled) return;
    log('round start mode=$mode feverStart=$feverStart');
    _crashlytics?.setCustomKey('mode', mode);
    if (_sentry) Sentry.configureScope((scope) => scope.setTag('mode', mode));
    roundProgress(mode: mode, score: 0, matches: 0);
  }

  /// 這局的進度：每配對一組呼叫一次。
  static void roundProgress({required String mode, required int score, required int matches}) {
    if (!enabled) return;
    _crashlytics?.setCustomKey('score', score);
    _crashlytics?.setCustomKey('matches', matches);
    if (_sentry) {
      Sentry.configureScope((scope) => scope.setContexts('round', {'mode': mode, 'score': score, 'matches': matches}));
    }
    if (matches > 0 && matches % 10 == 0) log('progress score=$score matches=$matches');
    _round = 'mode=$mode score=$score matches=$matches at=${DateTime.now().toIso8601String()}';
    _prefs?.setString(_roundKey, _round!);
  }

  /// 這局正常結束（結算、離開畫面）。
  static void roundEnded({required int score, required int matches}) {
    if (!enabled) return;
    log('round end score=$score matches=$matches');
    _round = null;
    _prefs?.remove(_roundKey);
  }

  static Future<void> _reportUnfinishedRound() async {
    final last = _prefs?.getString(_roundKey);
    if (last == null) return;
    await _prefs?.remove(_roundKey);
    recordNonFatal(
      UnfinishedRoundError(last),
      StackTrace.empty,
      reason: '上次打開 App 時遊戲玩到一半就沒了（可能卡死被滑掉或閃退）',
    );
  }

  static void _onTimings(List<FrameTiming> timings) {
    if (_reportingLongFrame) return;
    for (final t in timings) {
      final total = t.totalSpan;
      if (total < longFrame) continue;
      _reportingLongFrame = true; // 卡一次常會連續好幾幀，只報第一幀
      recordNonFatal(
        LongFrameError(
          totalMs: total.inMilliseconds,
          buildMs: t.buildDuration.inMilliseconds,
          rasterMs: t.rasterDuration.inMilliseconds,
        ),
        StackTrace.empty,
        reason: '畫面卡住超過 ${longFrame.inSeconds} 秒',
      );
      Timer(const Duration(seconds: 30), () => _reportingLongFrame = false);
      return;
    }
  }
}

/// 切到背景時先把「進行中」標記拿掉（系統之後可能把 App 收掉，那不算卡死），回到前景再放回去。
class _LifecycleWatcher with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final prefs = Diagnostics._prefs;
    final round = Diagnostics._round;
    if (prefs == null || round == null) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      prefs.remove(Diagnostics._roundKey);
      Diagnostics.log('app paused');
    } else if (state == AppLifecycleState.resumed) {
      prefs.setString(Diagnostics._roundKey, round);
      Diagnostics.log('app resumed');
    }
  }
}

/// 上次遊戲玩到一半就沒了。
class UnfinishedRoundError implements Exception {
  UnfinishedRoundError(this.lastState);
  final String lastState;
  @override
  String toString() => 'UnfinishedRound($lastState)';
}

/// 單一畫面花太久才畫完。
class LongFrameError implements Exception {
  LongFrameError({required this.totalMs, required this.buildMs, required this.rasterMs});
  final int totalMs;
  final int buildMs;
  final int rasterMs;
  @override
  String toString() => 'LongFrame(total=${totalMs}ms build=${buildMs}ms raster=${rasterMs}ms)';
}
