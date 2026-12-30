import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';

import 'game/game_booth.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/ad_service.dart';
import 'services/diagnostics.dart';
import 'services/economy.dart';
import 'services/leaderboard_service.dart';
import 'services/progress_store.dart';
import 'services/purchase_service.dart';
import 'services/push_service.dart';
import 'services/reminder_service.dart';
import 'services/review_service.dart';
import 'services/screen_tracker.dart';
import 'services/season_board_service.dart';
import 'services/sound_service.dart';
import 'services/store_purchase_service.dart';
import 'services/update_service.dart';
import 'l10n/l10n.dart';
import 'theme.dart';
import 'widgets/update_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 閃退／卡頓回報（Crashlytics＋Sentry）：只有正式版送；debug 版要測時加 --dart-define=CRASHLYTICS=true
  // Sentry 的 DSN 用 --dart-define-from-file=config/sentry.json 帶進去（檔案不進 git）
  if (kReleaseMode || const bool.fromEnvironment('CRASHLYTICS')) await Diagnostics.init();
  // 遊戲只有直式版面，手機橫放也不轉（iOS 另外在 Info.plist 只開直式）
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final store = await ProgressStore.load();
  // 經濟統計（Firebase Analytics）：只有正式版送；debug 版要測時加 --dart-define=ANALYTICS=true
  if (kReleaseMode || const bool.fromEnvironment('ANALYTICS')) {
    try {
      await Economy.init();
      store.logEconomySnapshot();
    } catch (_) {
      // 統計開不起來不影響遊戲
    }
  }
  // 強制更新檢查：和開場動畫同時跑，進首頁後版本太舊就跳出「請更新」
  final updates = UpdateService();
  final updateCheck = updates.needsUpdate();
  final ads = AdMobService();
  final sounds = AudioSoundService(
    muted: store.muted,
    musicOn: store.musicOn,
    musicVolume: store.musicVolume(defaultMusicVolume),
    sfxVolume: store.sfxVolume(defaultSfxVolume),
  );
  // 音效在開場動畫播放時載入，動畫播完、音效也好了才進首頁
  final soundsReady = sounds.init();
  // 儲值：正式版串接 App Store／Google Play；debug 版用假商店（不會扣款），
  // 要在 debug 版測真的商店時加 --dart-define=REAL_STORE=true
  // Android 正式版先不開放儲值（Google Play 的內購商品還沒建立），建好後用 --dart-define=ANDROID_IAP=true 打開
  const androidIap = bool.fromEnvironment('ANDROID_IAP');
  final PurchaseService purchases;
  if (kReleaseMode && defaultTargetPlatform == TargetPlatform.android && !androidIap) {
    purchases = const ClosedPurchaseService();
  } else if (kReleaseMode || const bool.fromEnvironment('REAL_STORE')) {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // iOS 改用 StoreKit 1：StoreKit 2 在 iOS 26／TestFlight 上，未結案的交易開 App 時不會重送，
      // 付了款收不到通知就無法發放、也無法結案，同款商品之後還會開不了付款視窗。
      // 要在第一次用到 InAppPurchase.instance（建立 StorePurchaseService）之前呼叫。
      // ignore: deprecated_member_use
      await InAppPurchaseStoreKitPlatform.enableStoreKit1();
    }
    final storePurchases = StorePurchaseService(store);
    storePurchases.init(); // 先聽購買串流，才收得到上次沒處理完的付款；不等商品載入
    purchases = storePurchases;
  } else {
    purchases = DevPurchaseService();
  }
  // 每日提醒：設定時區和通知（不會跳權限詢問）；有開就重排，沒設定過的玩家預設開啟（iOS 安靜通知）
  final reminders = LocalReminderService();
  reminders.init().then((_) {
    startReminders(store, reminders);
    // 遠端推播（新版上架、活動消息）：只有正式版開；debug 版要測時加 --dart-define=PUSH=true
    // 通知頻道和本機通知要等上面的 init 好了才能用
    if (kReleaseMode || const bool.fromEnvironment('PUSH')) PushService.init();
  });
  // 排行榜：iPhone 用 Game Center；Android 等 Play 遊戲服務設定好再接
  final LeaderboardService leaderboards = defaultTargetPlatform == TargetPlatform.iOS
      ? GameCenterLeaderboardService(
          bestScores: () => {
            Leaderboard.endless: store.endlessBest,
            Leaderboard.daily: store.dailyChallengeBest,
            Leaderboard.goldfish: store.fishBestScore,
            Leaderboard.stallIncome: store.stallIncomeTotal,
            Leaderboard.balloons: store.boothRankedBest(GameBooth.balloons),
            Leaderboard.rings: store.boothRankedBest(GameBooth.rings),
            Leaderboard.pinball: store.boothRankedBest(GameBooth.pinball),
          },
        )
      : const NoLeaderboardService();
  // 大胃王賽季排行榜（Firebase）：只有正式版開，免得測試分數混進真的榜；debug 版要測時加 --dart-define=SEASON_BOARD=true
  final SeasonBoardService seasonBoard = kReleaseMode || const bool.fromEnvironment('SEASON_BOARD')
      ? FirestoreSeasonBoardService()
      : const NoSeasonBoardService();
  // 上次沒送出去的本季最高分（沒網路、App 被關掉）開 App 後補送；
  // 晚一點再送，不跟推播等其他 Firebase 功能同時初始化
  unawaited(Future.delayed(const Duration(seconds: 8), () => syncSeasonScore(store, seasonBoard)));
  // 評分提示：記下第一次開到這個版本的時間（裝了幾天後才問）
  final reviews = ReviewPrompter(store: store)..markSeen();
  runApp(NightMarketMatchApp(
    store: store,
    reviews: reviews,
    leaderboards: leaderboards,
    seasonBoard: seasonBoard,
    ads: ads,
    sounds: sounds,
    purchases: purchases,
    reminders: reminders,
    loading: soundsReady,
    updateCheck: updateCheck,
    recheckUpdate: updates.needsUpdate,
    storeUrl: updates.storeUrl,
  ));
  // 畫面出來後才取得廣告同意（歐洲等地區會跳出 Google 的同意表單）、載入廣告，不擋開場動畫
  ads.init();
  // 已登入 Game Center 的玩家不會看到畫面；沒登入的系統會跳一次登入提示
  if (leaderboards is GameCenterLeaderboardService) leaderboards.signIn();
}

class NightMarketMatchApp extends StatefulWidget {
  const NightMarketMatchApp({
    super.key,
    required this.store,
    required this.ads,
    required this.sounds,
    required this.purchases,
    this.reminders,
    this.leaderboards = const NoLeaderboardService(),
    this.seasonBoard = const NoSeasonBoardService(),
    this.reviews,
    this.loading,
    this.updateCheck,
    this.recheckUpdate,
    this.storeUrl,
  });

  final ReminderService? reminders;

  /// 排行榜（iPhone 是 Game Center）。
  final LeaderboardService leaderboards;

  /// 大胃王賽季排行榜。
  final SeasonBoardService seasonBoard;

  /// 評分提示。
  final ReviewPrompter? reviews;

  /// 強制更新檢查的結果（true 表示必須更新），null 表示不檢查。
  final Future<bool>? updateCheck;

  /// App 從背景回來時重新檢查要不要更新，null 表示不重新檢查。
  final Future<bool> Function()? recheckUpdate;

  /// 「前往更新」要開的商店頁面。
  final Uri? storeUrl;

  final ProgressStore store;
  final AdService ads;
  final SoundService sounds;

  /// 開場動畫期間要等完的載入工作。
  final Future<void>? loading;
  final PurchaseService purchases;

  @override
  State<NightMarketMatchApp> createState() => _NightMarketMatchAppState();
}

class _NightMarketMatchAppState extends State<NightMarketMatchApp> with WidgetsBindingObserver {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<String>? _deliveredLater;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 晚到的付款（App 中途被關掉、待處理付款完成）發放後提示玩家
    final purchases = widget.purchases;
    if (purchases is StorePurchaseService) {
      _deliveredLater = purchases.deliveredLater.listen((_) {
        _messenger.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.app01)));
      });
    }
  }

  @override
  void dispose() {
    _deliveredLater?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// App 切到背景時停音樂（Android 不會自動停），回來時恢復。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.sounds.resumeMusic();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      widget.sounds.pauseMusic();
      // 離開 App 時依最新進度重排提醒（例如已經簽到了，就改成明天提醒）
      if (widget.store.reminderOn) widget.reminders?.reschedule(widget.store);
    }
  }

  /// 換頁統計（Firebase 的 screen_view）。
  final _screens = ScreenTracker();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: _messenger,
      navigatorObservers: [_screens],
      title: l10n.app02,
      debugShowCheckedModeBanner: false,
      // 多語系：文字在 lib/l10n/*.arb；語言依手機設定挑選，和 [l10n] 用同一套規則
      locale: resolveAppLocale(WidgetsBinding.instance.platformDispatcher.locales),
      supportedLocales: supportedAppLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: NightColors.night,
        colorScheme: ColorScheme.fromSeed(
          seedColor: NightColors.lantern,
          brightness: Brightness.dark,
        ),
      ),
      home: SplashScreen(
        loading: widget.loading,
        next: (_) {
          final home = HomeScreen(
            store: widget.store,
            ads: widget.ads,
            sounds: widget.sounds,
            purchases: widget.purchases,
            reminders: widget.reminders,
            leaderboards: widget.leaderboards,
            seasonBoard: widget.seasonBoard,
            reviews: widget.reviews,
          );
          final check = widget.updateCheck;
          final storeUrl = widget.storeUrl;
          if (check == null || storeUrl == null) return home;
          return UpdateGate(check: check, recheck: widget.recheckUpdate, storeUrl: storeUrl, child: home);
        },
      ),
    );
  }
}
