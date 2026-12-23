// 商店截圖用：用假存檔在模擬器上走到各個畫面，給電腦那邊截圖。不是一般的測試，平常不用跑。
//
// 執行：tools/store_screenshots.sh（會跑這支測試，看到 SHOT <名稱> 就用 simctl 截圖）
// 每個畫面印出 SHOT 後停 [_hold] 毫秒不動，讓截圖抓得到。
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_market_match/game/night_market_data.dart';
import 'package:night_market_match/game/stall_unlock.dart';
import 'package:night_market_match/screens/game_launcher.dart';
import 'package:night_market_match/screens/goldfish_screen.dart';
import 'package:night_market_match/screens/stall_screen.dart';
import 'package:night_market_match/screens/street_screen.dart';
import 'package:night_market_match/services/purchase_service.dart';
import 'package:night_market_match/game/stall_event.dart';
import 'package:night_market_match/screens/achievements_screen.dart';
import 'package:night_market_match/screens/endless_screen.dart';
import 'package:night_market_match/screens/food_guide_screen.dart';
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

const _hold = 3000;

/// 告訴電腦這邊「現在截圖」，然後停著不動等它截完。
Future<void> shot(String name) async {
  debugPrint('SHOT $name');
  await Future<void>.delayed(const Duration(milliseconds: _hold));
}

Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

final _now = DateTime.now();

/// 看起來玩了一陣子的存檔：Lv.10 名店、霓虹裝潢、撈金魚攤開幕、教學都看過，不會跳任何說明。
final _saved = <String, Object>{
  'coins': 12860,
  'unlocked': 16,
  for (var i = 0; i < 15; i++) 'stars_$i': 3,
  'endless_best_score': 286400,
  'foods': [for (final f in foods) f.id],
  'reminder_asked': true,
  'tutorial_done': true,
  'tutorial_home_tour': -1,
  'street_intro_seen': true,
  'stall_feature_seen': [for (final f in StallFeature.values) f.name],
  'stall_unlock_checked': true,
  'decor_dot_seen': <String>[],
  'popularity_overflow_seen': true,
  'stall_name': '夜市翻牌Kilik',
  'stall_last': _now.toIso8601String(),
  'stall_opened_at': _now.subtract(const Duration(days: 9)).toIso8601String(),
  'stall_level': 10,
  'stall_flavors': ['original', 'saltPepper', 'spicy', 'plum', 'cheese'],
  'stall_stock': 120,
  'stall_heat': 96.0,
  'stall_heat_at': _now.toIso8601String(),
  'stall_decor': ['signNeon', 'lightsStar', 'gacha'],
  'stall_decor_on_sign': 'signNeon',
  'stall_decor_on_lights': 'lightsStar',
  'stall_decor_on_ornament': 'gacha',
  'decor_sets_found': ['neon'],
  'decor_sets_done': ['neon'],
  'booth_opened_goldfish': true,
  'play_tickets': 9,
  // 排行榜頁顯示的個人最佳
  'fish_best_score': 186,
  'stall_income_total': 48620,
  'daily_ad_challenge_best':
      '${_now.year}-${_now.month.toString().padLeft(2, '0')}-${_now.day.toString().padLeft(2, '0')}|23800',
};

Map<int, Food> _table(WidgetTester tester) => {
      for (final e in find
          .byWidgetPredicate((w) =>
              w is CardWidget &&
              !w.isMatched &&
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('card_'))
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

// 觸控直接當成真的手指送進 App：測試工具自己的點擊會在畫面上畫十字準星，錄影會錄到。
var _pointer = 900;

void _send(PointerEvent e) => GestureBinding.instance.handlePointerEvent(e);

/// 一根手指沿著 [path] 滑過去（每點間隔 [stepMs]），最後放開。
Future<void> _swipe(List<Offset> path, {int stepMs = 16}) async {
  final id = _pointer++;
  _send(PointerDownEvent(pointer: id, position: path.first));
  for (var i = 1; i < path.length; i++) {
    await wait(stepMs);
    _send(PointerMoveEvent(pointer: id, position: path[i], delta: path[i] - path[i - 1]));
  }
  await wait(stepMs);
  _send(PointerUpEvent(pointer: id, position: path.last));
}

Future<void> _tapAt(Offset at) => _swipe([at, at], stepMs: 40);

Future<void> _tap(WidgetTester tester, String key) async {
  final f = find.byKey(ValueKey(key));
  if (f.evaluate().isEmpty) return;
  await _tapAt(tester.getCenter(f));
}

Widget _app(Widget home) => MaterialApp(key: UniqueKey(), debugShowCheckedModeBanner: false, home: home);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  binding.shouldPropagateDevicePointerEvents = true;

  late ProgressStore store;
  late GameLauncher launcher;
  final ads = _NoAds();
  final sounds = _Silent();

  setUp(() async {
    SharedPreferences.setMockInitialValues(_saved);
    store = await ProgressStore.load();
    launcher = GameLauncher(
        store: store,
        ads: ads,
        sounds: sounds,
        purchases: const ClosedPurchaseService(),
        leaderboards: _ShowLeaderboard(),
        random: Random(7),
        previewSeconds: 2);
  });

  /// 等某個按鈕出現（最多 [ms] 毫秒），出現了回傳 true。
  Future<bool> waitFor(WidgetTester tester, String key, {int ms = 15000}) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      if (find.byKey(ValueKey(key)).evaluate().isNotEmpty) return true;
      await wait(150);
    }
    return false;
  }

  /// 讓夜市街再發生一次指定的事件：清掉這個時段抽過、加持中、暫停營業的紀錄。
  Future<void> resetEvent(StallEvent e) async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in ['stall_event_day', 'stall_event_at', 'stall_boost_until', 'stall_pause_until']) {
      await prefs.remove(k);
    }
    StreetScreen.debugForceEvent = e;
  }

  /// 慢慢往下捲（手指拖著走，不甩）。
  Future<void> scrollDown(WidgetTester tester, double by) async {
    final c = tester.getCenter(find.byType(Scaffold).first);
    final from = Offset(c.dx, c.dy + by / 2);
    await _swipe([for (var i = 0; i <= 60; i++) from - Offset(0, by * i / 60)], stepMs: 20);
    await wait(300);
  }

  testWidgets('商店截圖', (tester) async {
    // --dart-define=SHOTS=stall,fish 只拍這幾段（空的 = 全部）
    const only = String.fromEnvironment('SHOTS');
    bool want(String part) => only.isEmpty || only.split(',').contains(part);
    if (want('street')) {
      // 夜市街（不發生事件）
      StreetScreen.debugForceEvent = null;
      await (await SharedPreferences.getInstance())
          .setString('stall_event_day', ProgressStore.stallEventSlot(DateTime.now()));
      await tester.pumpWidget(_app(StreetScreen(launcher: launcher)));
      await wait(2500);
      await shot('street_start');
      for (final stop in ['cards', 'fish', 'coins', 'balloons', 'rings', 'pinball']) {
        await _tap(tester, 'street_dot_$stop');
        await wait(1800);
        await shot('street_$stop');
      }
    }

    if (want('event')) {
      // 突發事件：網紅打卡、觀光團、警察臨檢
      for (final e in [StallEvent.influencer, StallEvent.tourGroup, StallEvent.police]) {
        await resetEvent(e);
        await tester.pumpWidget(_app(StreetScreen(launcher: launcher)));
        if (e == StallEvent.police && await waitFor(tester, 'police_game')) {
          await wait(1200);
          await shot('event_police_game');
          for (var i = 0; i < 12; i++) {
            await _tap(tester, 'police_item_$i');
            await wait(260);
          }
        } else {
          await wait(2500);
          await shot('event_${e.name}_arrive');
        }
        if (await waitFor(tester, 'event_ok', ms: 20000)) {
          await wait(1200);
          await shot('event_${e.name}');
          await _tap(tester, 'event_ok');
        }
        await wait(2500);
        await shot('event_${e.name}_after');
      }
      StreetScreen.debugForceEvent = null;
    }

    if (want('stall')) {
      // 我的攤位、擂台、裝潢（先清掉警察臨檢留下的暫停營業、事件加持）
      final prefs = await SharedPreferences.getInstance();
      for (final k in ['stall_event_at', 'stall_boost_until', 'stall_pause_until']) {
        await prefs.remove(k);
      }
      await prefs.setString('stall_event_day', ProgressStore.stallEventSlot(DateTime.now()));
      await tester.pumpWidget(_app(StallScreen(launcher: launcher)));
      await wait(2500);
      await shot('stall_top');
      await scrollDown(tester, 500);
      await wait(800);
      await shot('stall_mid');
      await _tap(tester, 'stall_tab_rival');
      await wait(2500);
      await shot('stall_rival');
      await _tap(tester, 'stall_tab_decor');
      await wait(2000);
      await shot('stall_decor');
    }

    if (want('endless')) {
      // 夜市大胃王：一直翻對，進大胃王時間後截幾張
      await tester.pumpWidget(_app(EndlessScreen(
          store: store,
          ads: ads,
          sounds: sounds,
          random: Random(3),
          previewSeconds: 2,
          leaderboards: _ShowLeaderboard())));
      for (var i = 0; i < 40; i++) {
        await wait(250);
        if (find.byKey(const ValueKey('card_0')).evaluate().isNotEmpty && i > 10) break;
      }
      var feverShots = 0;
      var matched = 0;
      final end = DateTime.now().add(const Duration(seconds: 40));
      while (DateTime.now().isBefore(end) && feverShots < 3) {
        final p = _pair(tester);
        if (p == null) {
          await wait(300);
          continue;
        }
        await _tap(tester, 'card_${p.$1}');
        await wait(200);
        await _tap(tester, 'card_${p.$2}');
        await wait(450);
        // 連續配對 5 組進大胃王時間，第 6、8、10 組時截圖
        matched++;
        if (matched == 6 || matched == 8 || matched == 10) {
          await shot('endless_fever_${feverShots++}');
        }
      }
      await wait(600);
      await shot('endless_last');
    }

    if (want('fish')) {
      // 撈金魚：撈幾次後截圖
      await tester.pumpWidget(_app(GoldfishScreen(launcher: launcher)));
      await wait(1500);
      await shot('fish_start');
      final pool = find.byKey(const ValueKey('fish_pool'));
      for (var round = 0; round < 6; round++) {
        final state = tester.state(find.byType(GoldfishScreen)) as dynamic;
        if (state.game.isEnded as bool) break;
        final fish = (state.game.fish as List).cast<dynamic>();
        if (fish.isEmpty) {
          await wait(300);
          continue;
        }
        final rect = tester.getRect(pool);
        final scale = (rect.width - 18) / 100;
        Offset screen(Point<double> p) =>
            rect.topLeft + Offset(p.x * scale + 9, p.y * scale + 9 + GoldfishScreen.fingerOffset);
        dynamic best = fish.first;
        var bestN = 0;
        for (final f in fish) {
          final at = f.at as Point<double>;
          final n = fish.where((g) => (g.at as Point<double>).distanceTo(at) < 10).length;
          if (n > bestN) (best, bestN) = (f, n);
        }
        final id = _pointer++;
        var last = screen(best.at as Point<double>);
        _send(PointerDownEvent(pointer: id, position: last));
        for (var k = 0; k < 8; k++) {
          await wait(60);
          final next = screen(best.at as Point<double>);
          _send(PointerMoveEvent(pointer: id, position: next, delta: next - last));
          last = next;
        }
        if (round == 3) {
          // 網子還壓在水裡時截一張
          await shot('fish_catch');
        }
        _send(PointerUpEvent(pointer: id, position: last));
        await wait(900);
        await shot('fish_$round');
      }
    }

    if (want('rank')) {
      // 排行榜
      await tester.pumpWidget(_app(AchievementsScreen(store: store, sounds: sounds, leaderboards: _ShowLeaderboard())));
      await wait(800);
      await _tap(tester, 'tab_leaderboards');
      await wait(1500);
      await shot('rank');
    }

    if (want('guide')) {
      // 小吃圖鑑
      await tester.pumpWidget(_app(FoodGuideScreen(store: store)));
      await wait(1500);
      await shot('guide');
    }

    debugPrint('SHOT_DONE');
  }, timeout: const Timeout(Duration(minutes: 8)));
}
