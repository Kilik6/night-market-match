// 宣傳影片用：在模擬器上自動玩一輪，給螢幕錄影。不是一般的測試，平常不用跑。
//
// 執行：flutter test integration_test/promo_test.dart -d <模擬器 ID>
// 每一段開始時會印出 PROMO_MARK <名稱> <毫秒時間>，剪片時用來對時間。
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_market_match/game/matching_game.dart';
import 'package:night_market_match/game/night_market_data.dart';
import 'package:night_market_match/screens/food_guide_screen.dart';
import 'package:night_market_match/screens/game_screen.dart';
import 'package:night_market_match/screens/home_screen.dart';
import 'package:night_market_match/services/ad_service.dart';
import 'package:night_market_match/services/leaderboard_service.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:night_market_match/services/sound_service.dart';
import 'package:night_market_match/widgets/card_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 錄影時不播廣告。
class _NoAds implements AdService {
  @override
  Future<bool> showRewarded() async => false;

  @override
  Future<void> showInterstitial() async {}
}

/// 錄影抓不到聲音，音樂和音效之後剪片時再配。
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

/// 首頁顯示排行榜按鈕用（不會真的打開 Game Center）。
class _ShowLeaderboard implements LeaderboardService {
  @override
  bool get available => true;
  @override
  Future<void> submit(Leaderboard board, int score) async {}
  @override
  Future<void> show(Leaderboard board) async {}
  @override
  Future<void> showAll() async {}
}

void mark(String name) => debugPrint('PROMO_MARK $name ${DateTime.now().millisecondsSinceEpoch}');

Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

/// 看起來玩了一陣子的存檔：有星星、有金幣、圖鑑收集齊全。
final _saved = <String, Object>{
  'coins': 3776,
  'unlocked': 6,
  for (var i = 0; i < 5; i++) 'stars_$i': 3,
  'endless_best_score': 57200,
  'foods': [for (final f in foods) f.id],
  'reminder_asked': true,
};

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

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)), warnIfMissed: false);
  await tester.pump();
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  late ProgressStore store;
  final ads = _NoAds();
  final sounds = _Silent();

  setUp(() async {
    SharedPreferences.setMockInitialValues(_saved);
    store = await ProgressStore.load();
  });

  testWidgets('宣傳影片', (tester) async {
    // 1. 首頁
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      home: HomeScreen(store: store, ads: ads, sounds: sounds, leaderboards: _ShowLeaderboard()),
    ));
    await wait(800);
    mark('home');
    await wait(2500);

    // 2. 夜市大胃王：一直翻對，衝連擊、大胃王時間、全部吃光
    await _tap(tester, 'endless');
    await wait(400);
    mark('endless_preview');
    // 等開局翻開記位置的時間結束（翻開時點牌沒有反應）
    for (var i = 0; i < 40; i++) {
      await wait(250);
      if (find.byKey(const ValueKey('card_0')).evaluate().isNotEmpty && i > 8) break;
    }
    mark('endless_play');
    final end = DateTime.now().add(const Duration(seconds: 32));
    while (DateTime.now().isBefore(end)) {
      final p = _pair(tester);
      if (p == null) {
        await wait(300); // 下一波上菜中
        continue;
      }
      await _tap(tester, 'card_${p.$1}');
      await wait(220);
      await _tap(tester, 'card_${p.$2}');
      await wait(520);
    }
    mark('endless_done');
    await wait(1200);

    // 3. 夜市走透透：一攤三顆星過關
    final level = MatchingGame(level: levels[2], random: Random(5));
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      home: GameScreen(levelIndex: 2, store: store, ads: ads, sounds: sounds, random: Random(5), previewSeconds: 2),
    ));
    mark('level_preview');
    await wait(2600);
    mark('level_play');
    for (var i = 0; i < level.cards.length; i++) {
      if (level.isMatched[i]) continue;
      final j =
          List.generate(level.cards.length, (k) => k).firstWhere((k) => k != i && level.cards[k] == level.cards[i]);
      level.pick(i);
      level.pick(j);
      await _tap(tester, 'card_$i');
      await wait(200);
      await _tap(tester, 'card_$j');
      await wait(480);
    }
    await wait(1500);
    mark('level_win');
    await wait(3000);

    // 4. 小吃圖鑑：20 種台灣小吃
    await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), debugShowCheckedModeBanner: false, home: FoodGuideScreen(store: store)));
    await wait(600);
    mark('guide');
    await wait(1200);
    await tester.fling(find.byType(Scrollable).first, const Offset(0, -900), 900);
    await wait(2500);
    mark('end');
    await wait(500);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
