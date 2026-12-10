// 查「大胃王 15 萬分以上會卡住」用：在模擬器上一直翻對，玩到很高分，記錄每一段最慢的畫面要畫多久。
// 不是一般的測試，平常不用跑。
//
// 執行：flutter run -t integration_test/endless_soak_test.dart -d <模擬器 ID>
// 每 10 組印一行 SOAK_LOG，分數、組數、經過時間、這段最慢的一格畫面（毫秒）、平均畫面時間。
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_market_match/game/night_market_data.dart';
import 'package:night_market_match/screens/endless_screen.dart';
import 'package:night_market_match/services/ad_service.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:night_market_match/services/sound_service.dart';
import 'package:night_market_match/widgets/card_widget.dart';
import 'package:night_market_match/widgets/rolling_number.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoAds implements AdService {
  @override
  Future<bool> showRewarded() async => false;
  @override
  Future<void> showInterstitial() async {}
}

class _Silent implements SoundService {
  @override
  bool muted = true;
  @override
  bool musicOn = false;
  @override
  double musicVolume = 0;
  @override
  double sfxVolume = 0;
  @override
  void play(Sfx sfx) {}
  @override
  void pauseMusic() {}
  @override
  void resumeMusic() {}
}

Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

Map<int, Food> _table(WidgetTester tester) => {
      for (final e in find
          .byWidgetPredicate((w) =>
              w is CardWidget && w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('card_'))
          .evaluate())
        int.parse(((e.widget as CardWidget).key! as ValueKey<String>).value.substring(5)):
            (e.widget as CardWidget).food,
    };

(int, int)? _pair(WidgetTester tester) {
  final t = _table(tester);
  for (final a in t.keys) {
    for (final b in t.keys) {
      if (b > a && t[a] == t[b]) return (a, b);
    }
  }
  return null;
}

int _score(WidgetTester tester) {
  final w = tester.widget(find.byKey(const ValueKey('score')));
  return w is RollingNumber ? w.value : int.parse((w as Text).data!);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('大胃王一直翻對玩到 25 萬分', (tester) async {
    SharedPreferences.setMockInitialValues({'reminder_asked': true});
    final store = await ProgressStore.load();

    // 收集畫面時間
    var worstMs = 0.0;
    var totalMs = 0.0;
    var frames = 0;
    void onTimings(List<FrameTiming> timings) {
      for (final t in timings) {
        final ms = t.totalSpan.inMicroseconds / 1000;
        worstMs = max(worstMs, ms);
        totalMs += ms;
        frames++;
      }
    }

    SchedulerBinding.instance.addTimingsCallback(onTimings);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: EndlessScreen(store: store, ads: _NoAds(), sounds: _Silent(), random: Random(1), previewSeconds: 0),
    ));
    await wait(1500);

    final start = DateTime.now();
    var matches = 0;
    var idle = 0;
    while (_score(tester) < 250000) {
      final p = _pair(tester);
      if (p == null) {
        await wait(300); // 吃光後等下一波上菜
        if (++idle > 100) fail('等了 30 秒還沒有可以翻的牌，分數 ${_score(tester)}');
        continue;
      }
      idle = 0;
      await tester.tap(find.byKey(ValueKey('card_${p.$1}')), warnIfMissed: false);
      await tester.pump();
      await wait(150);
      await tester.tap(find.byKey(ValueKey('card_${p.$2}')), warnIfMissed: false);
      await tester.pump();
      await wait(450);
      matches++;
      if (matches % 10 == 0) {
        final secs = DateTime.now().difference(start).inSeconds;
        debugPrint('SOAK_LOG score=${_score(tester)} matches=$matches t=${secs}s '
            'worstFrameMs=${worstMs.toStringAsFixed(1)} avgFrameMs=${(frames == 0 ? 0 : totalMs / frames).toStringAsFixed(1)} frames=$frames');
        worstMs = 0;
        totalMs = 0;
        frames = 0;
      }
    }
    debugPrint('SOAK_DONE score=${_score(tester)} matches=$matches');
    SchedulerBinding.instance.removeTimingsCallback(onTimings);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
