import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:night_market_match/game/cutlet_flavor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/achievements.dart';
import 'package:night_market_match/game/card_skins.dart';
import 'package:night_market_match/game/daily_challenge.dart';
import 'package:night_market_match/game/endless_game.dart';
import 'package:night_market_match/game/gear_advice.dart';
import 'package:night_market_match/game/fish_shop.dart';
import 'package:night_market_match/game/goldfish_game.dart';
import 'package:night_market_match/screens/card_modes_screen.dart';
import 'package:night_market_match/screens/goldfish_screen.dart';
import 'package:night_market_match/game/balloon_game.dart';
import 'package:night_market_match/game/balloon_shop.dart';
import 'package:night_market_match/game/game_booth.dart';
import 'package:night_market_match/game/pinball_game.dart';
import 'package:night_market_match/game/pinball_shop.dart';
import 'package:night_market_match/game/ring_shop.dart';
import 'package:night_market_match/game/ring_toss_game.dart';
import 'package:night_market_match/screens/balloon_screen.dart';
import 'package:night_market_match/screens/pinball_screen.dart';
import 'package:night_market_match/screens/ring_toss_screen.dart';
import 'package:night_market_match/game/items.dart';
import 'package:night_market_match/game/stall.dart';
import 'package:night_market_match/game/stall_customers.dart';
import 'package:night_market_match/game/street_crowd.dart';
import 'package:night_market_match/game/cooking.dart';
import 'package:night_market_match/game/stall_decor.dart';
import 'package:night_market_match/game/season.dart';
import 'package:night_market_match/game/season_names.dart';
import 'package:night_market_match/services/season_board_service.dart';
import 'season_board_test.dart' show FakeSeasonBoard;
import 'package:night_market_match/game/stall_unlock.dart';
import 'package:night_market_match/game/stall_event.dart';
import 'package:night_market_match/widgets/play_ticket.dart';
import 'package:night_market_match/widgets/flavor_cutlet.dart';
import 'package:night_market_match/widgets/stall_dialog.dart';
import 'package:night_market_match/widgets/rival_card.dart';
import 'package:night_market_match/widgets/stall_event_dialogs.dart';
import 'package:night_market_match/screens/level_select_screen.dart';
import 'package:night_market_match/services/economy.dart';
import 'package:night_market_match/game/matching_game.dart';
import 'package:night_market_match/game/night_market_data.dart';
import 'package:night_market_match/game/rival.dart';
import 'package:night_market_match/game/wheel.dart';
import 'package:night_market_match/screens/endless_screen.dart';
import 'package:night_market_match/screens/game_screen.dart';
import 'package:night_market_match/screens/home_screen.dart';
import 'package:night_market_match/screens/how_to_play_screen.dart';
import 'package:night_market_match/widgets/howto_pics.dart';
import 'package:night_market_match/screens/stall_screen.dart';
import 'package:night_market_match/screens/cooking_screen.dart';
import 'package:night_market_match/screens/street_screen.dart';
import 'package:night_market_match/screens/settings_screen.dart';
import 'package:night_market_match/screens/shop_screen.dart';
import 'package:night_market_match/widgets/goldfish_art.dart';
import 'package:night_market_match/screens/splash_screen.dart';
import 'package:night_market_match/services/ad_service.dart';
import 'package:night_market_match/services/leaderboard_service.dart';
import 'package:night_market_match/services/review_service.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:night_market_match/screens/achievements_screen.dart';
import 'package:night_market_match/screens/daily_screen.dart';
import 'package:night_market_match/services/purchase_service.dart';
import 'package:night_market_match/services/reminder_service.dart';
import 'package:night_market_match/services/share_service.dart';
import 'package:night_market_match/services/sound_service.dart';
import 'package:night_market_match/widgets/restore_dialog.dart';
import 'package:night_market_match/widgets/card_mark_art.dart';
import 'package:night_market_match/widgets/card_widget.dart';
import 'package:night_market_match/widgets/coin.dart';
import 'package:night_market_match/widgets/game_widgets.dart';
import 'package:night_market_match/widgets/match_effects.dart';
import 'package:night_market_match/widgets/prize_wheel.dart';
import 'package:night_market_match/widgets/rolling_number.dart';
import 'package:night_market_match/widgets/street_art.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 找含有金幣圖示的文字（畫面上 🪙 會換成金幣圖示，所以用原本的文字比對）。
Finder findCoinText(String text) => find.byWidgetPredicate((w) => w is CoinText && w.text == text);

/// 測試遊戲機制用的固定關卡（牌數 12～24 張、時間寬鬆），連擊、道具、結算等測試都用這一組，
/// 這樣調整正式關卡的牌數和時間時，不會影響遊戲機制的測試。正式關卡另外在「內容資料」測試。
const testLevels = <Level>[
  Level(name: '南機場夜市', city: '台北', pairs: 6, seconds: 60),
  Level(name: '城隍廟夜市', city: '新竹', pairs: 8, seconds: 70),
  Level(name: '中壢觀光夜市', city: '桃園', pairs: 10, seconds: 85),
  Level(name: '樂華夜市', city: '新北', pairs: 10, seconds: 70),
  Level(name: '華西街夜市', city: '台北', pairs: 12, seconds: 95),
  Level(name: '大東夜市', city: '台南', pairs: 12, seconds: 80),
  Level(name: '文化路夜市', city: '嘉義', pairs: 8, seconds: 45),
  Level(name: '東大門夜市', city: '花蓮', pairs: 10, seconds: 60),
  Level(name: '一中街', city: '台中', pairs: 12, seconds: 75),
  Level(name: '瑞豐夜市', city: '高雄', pairs: 10, seconds: 50),
  Level(name: '寧夏夜市', city: '台北', pairs: 12, seconds: 70),
  Level(name: '羅東夜市', city: '宜蘭', pairs: 12, seconds: 65),
  Level(name: '基隆廟口夜市', city: '基隆', pairs: 12, seconds: 62),
  Level(name: '花園夜市', city: '台南', pairs: 12, seconds: 58),
  Level(name: '六合夜市', city: '高雄', pairs: 12, seconds: 55),
  Level(name: '饒河街夜市', city: '台北', pairs: 12, seconds: 52),
  Level(name: '逢甲夜市', city: '台中', pairs: 12, seconds: 50),
  Level(name: '士林夜市', city: '台北', pairs: 12, seconds: 48),
];

/// 假的廣告服務：記錄被呼叫幾次，並可決定獎勵型廣告是否成功。
class FakeAdService implements AdService {
  bool rewardSucceeds = true;
  int rewardedShown = 0;
  int interstitialShown = 0;

  @override
  Future<bool> showRewarded() async {
    rewardedShown++;
    return rewardSucceeds;
  }

  @override
  Future<void> showInterstitial() async => interstitialShown++;
}

class FakeAdPrivacy implements AdPrivacy {
  bool required = false;
  int shown = 0;

  @override
  bool get privacyOptionsRequired => required;

  @override
  Future<void> showPrivacyOptions() async => shown++;
}

int pairOf(MatchingGame g, int i) =>
    List.generate(g.cards.length, (j) => j).firstWhere((j) => j != i && g.cards[j] == g.cards[i]);
int differentFrom(MatchingGame g, int i) =>
    List.generate(g.cards.length, (j) => j).firstWhere((j) => g.cards[j] != g.cards[i]);

/// 依序把所有牌配對完。
void solve(MatchingGame g) {
  for (var i = 0; i < g.cards.length; i++) {
    if (g.isMatched[i]) continue;
    g.pick(i);
    g.pick(pairOf(g, i));
  }
}

// ---------- 夜市大胃王：從畫面讀出桌上的牌 ----------

/// 畫面上桌的牌：格子位置 → 小吃（蓋著的牌也讀得到是什麼）。相撞動畫裡的牌沒有 key，不算。
Map<int, Food> tableOnScreen(WidgetTester tester) => {
      for (final e in find
          .byWidgetPredicate((w) =>
              w is CardWidget && w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('card_'))
          .evaluate())
        int.parse(((e.widget as CardWidget).key! as ValueKey<String>).value.substring(5)):
            (e.widget as CardWidget).food,
    };

/// 桌上的一組對子。
(int, int) pairOnScreen(WidgetTester tester) {
  final table = tableOnScreen(tester);
  for (final a in table.keys) {
    for (final b in table.keys) {
      if (b > a && table[a] == table[b]) return (a, b);
    }
  }
  throw StateError('桌上沒有對子');
}

/// 桌上兩張不一樣的牌；只剩一組時回傳 null。
(int, int)? mismatchOnScreen(WidgetTester tester) {
  final table = tableOnScreen(tester);
  for (final a in table.keys) {
    for (final b in table.keys) {
      if (b > a && table[a] != table[b]) return (a, b);
    }
  }
  return null;
}

/// 大胃王畫面上某個 key 的文字；總分是拉霸數字，讀它目前顯示的數字。
String endlessText(WidgetTester tester, String key) {
  final widget = tester.widget(find.byKey(ValueKey(key)));
  return widget is RollingNumber ? '${widget.value}' : (widget as Text).data!;
}

/// 點一組對子（只點，不等動畫）。
Future<void> tapEndlessPair(WidgetTester tester) async {
  final (a, b) = pairOnScreen(tester);
  await tester.tap(find.byKey(ValueKey('card_$a')));
  await tester.tap(find.byKey(ValueKey('card_$b')));
  await tester.pump();
}

/// 等相撞動畫（吃光的話，相撞完新的一波直接上桌）。
Future<void> settleEndlessEat(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 1550)); // 翻開、定格、吸過去、消失
  await tester.pump(const Duration(milliseconds: 700)); // 加分數字飛到總分（吃光的獎勵最晚，約 2.2 秒）
}

/// 吃一組。
Future<void> eatEndlessPair(WidgetTester tester) async {
  await tapEndlessPair(tester);
  await settleEndlessEat(tester);
}

/// 翻錯一次，等牌蓋回去（滿 3 次老闆會加菜）。桌上只剩一組時先吃掉（會吃光、上下一波）。
Future<void> missEndlessPair(WidgetTester tester) async {
  var pair = mismatchOnScreen(tester);
  if (pair == null) {
    await eatEndlessPair(tester);
    pair = mismatchOnScreen(tester)!;
  }
  final (a, b) = pair;
  await tester.tap(find.byKey(ValueKey('card_$a')));
  await tester.tap(find.byKey(ValueKey('card_$b')));
  await tester.pump();
  await tester.pump(mismatchHideDelay + const Duration(milliseconds: 50));
  await tester.pump(cardFlipDuration);
}

/// 桌子塞滿了嗎（訊息列顯示吃不下了）。
bool endlessFull() => find.text('桌子塞滿了，吃不下了！').evaluate().isNotEmpty;

/// 一直翻錯到桌子塞滿；[showDialog] 為 true 時再等結算視窗跳出來。
Future<void> fillEndlessTable(WidgetTester tester, {bool showDialog = true}) async {
  while (!endlessFull()) {
    await missEndlessPair(tester);
  }
  if (!showDialog) return;
  await tester.pump(EndlessScreenState.fullPause);
  await tester.pump(const Duration(milliseconds: 400));
}

/// 大胃王收攤：按右上角 X；還能喝酸梅湯時會先問，在確認框按「收攤回首頁」。
Future<void> closeEndlessResult(WidgetTester tester) async {
  // 首頁有一直動的動畫，不能用 pumpAndSettle，照 settle 的做法等固定時間
  await tester.tap(find.byKey(const ValueKey('dialog_close')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  final confirm = find.byKey(const ValueKey('close_confirm'));
  if (confirm.evaluate().isEmpty) return; // 喝過酸梅湯：直接收攤
  await tester.tap(confirm);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// 收攤後離開，再用同一份存檔重新進大胃王（以前的「再吃一輪」）。
Future<void> replayEndless(WidgetTester tester, Widget Function() screen) async {
  await closeEndlessResult(tester);
  await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: screen()));
  await tester.pump();
}

/// 假的排行榜：記錄送出的分數和打開過哪個排行榜。
class FakeLeaderboardService implements LeaderboardService {
  final submitted = <(Leaderboard, int)>[];
  final shown = <Leaderboard>[];

  @override
  bool get available => true;

  @override
  Future<void> submit(Leaderboard board, int score) async => submitted.add((board, score));

  @override
  Future<void> show(Leaderboard board) async => shown.add(board);

  int shownAll = 0;

  @override
  Future<void> showAll() async => shownAll++;
}

/// 假的分享：記錄分享了什麼。
class FakeShareService implements ScoreShareService {
  final shared = <ScoreCard>[];

  @override
  Future<void> share(ScoreCard card, {Rect? origin}) async => shared.add(card);

  final texts = <String>[];

  @override
  Future<void> shareText(String text, {Rect? origin}) async => texts.add(text);
}

/// 假的評分視窗：記錄跳了幾次。
class FakeReviewService implements ReviewService {
  int requested = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> requestReview() async => requested++;
}

/// 已經裝了很久、玩過很多局的玩家（評分提示的條件都符合）。
/// 撈金魚攤已經開幕：走透透過了 4 攤，開幕動畫看過、第一次免費也用掉了。
/// 射氣球、套圈圈、彈珠台開幕動畫都看過了（存檔的攤位等級、撈金魚等級夠高時，進夜市街才不會先播開幕）。
const boothsOpened = <String, Object>{
  'booth_opened_balloons': true,
  'booth_opened_rings': true,
  'booth_opened_pinball': true,
};

const fishOpen = <String, Object>{
  'stars_0': 1,
  'stars_1': 1,
  'stars_2': 1,
  'stars_3': 1,
  'booth_opened_goldfish': true,
  'booth_free_goldfish': true,
};

const reviewReady = <String, Object>{'review_first_seen': '2026-01-01T00:00:00.000', 'stat_endless_rounds': 10};

/// 假的每日提醒：記錄有沒有排程、取消。
class FakeReminderService implements ReminderService {
  FakeReminderService({this.allow = true});

  bool allow;
  int asked = 0;
  int scheduled = 0;
  int cancelled = 0;

  @override
  Future<bool> requestPermission() async {
    asked++;
    if (allow) quiet = false;
    return allow;
  }

  /// 不跳詢問就能開（iOS 安靜通知、Android 12 以下）。
  bool quietAllowed = true;
  int quietTried = 0;

  /// 目前是不是 iOS 的安靜通知；requestPermission 允許後會變 false（升級成一般通知）。
  bool quiet = false;

  @override
  Future<bool> enableQuietly() async {
    quietTried++;
    if (quietAllowed) quiet = true;
    return quietAllowed;
  }

  @override
  Future<bool> isQuiet() async => quiet;

  @override
  Future<void> reschedule(ProgressStore store) async => scheduled++;

  @override
  Future<void> cancelAll() async => cancelled++;
}

/// 每次都回傳「玩家取消」的假商店。
class _CancelPurchases implements PurchaseService {
  @override
  bool get open => true;

  @override
  Future<PurchaseResult> buy(String productId) async => PurchaseResult.cancelled;

  @override
  Future<Set<String>?> restore() async => {};

  @override
  String? price(String productId) => null;

  @override
  bool get deliversContent => false;
}

/// 付款結果由測試決定何時回來，用來檢查等待商店回應時的畫面。
class _SlowPurchases implements PurchaseService {
  Completer<PurchaseResult>? pending;

  @override
  bool get open => true;

  @override
  Future<PurchaseResult> buy(String productId) => (pending = Completer<PurchaseResult>()).future;

  @override
  Future<Set<String>?> restore() async => {};

  @override
  String? price(String productId) => null;

  @override
  bool get deliversContent => false;
}

/// 假的音效服務：只記錄播了哪些音效。
class FakeSoundService implements SoundService {
  final played = <Sfx>[];

  @override
  bool muted = false;

  @override
  void play(Sfx sfx) {
    if (!muted) played.add(sfx);
  }

  @override
  bool musicOn = true;

  @override
  double musicVolume = defaultMusicVolume;

  @override
  double sfxVolume = defaultSfxVolume;

  /// 背景音樂的暫停／恢復紀錄。
  final musicEvents = <String>[];

  @override
  void pauseMusic() => musicEvents.add('pause');

  @override
  void resumeMusic() => musicEvents.add('resume');
}

void main() {
  // 賽季另外測（大胃王賽季那一組）；其他測試當作這個月沒有賽季，不管哪天跑結果都一樣
  setUp(() => ScoreSeason.debugSeasons = const []);

  group('MatchingGame', () {
    test('每一關的牌數 = 組數 × 2，每種小吃各 2 張', () {
      for (final level in levels) {
        final g = MatchingGame(level: level, random: Random(1));
        expect(g.cards.length, level.pairs * 2);
        for (final f in g.cards.toSet()) {
          expect(g.cards.where((c) => c == f).length, 2);
        }
        expect(g.timeLeft, level.seconds);
      }
    });

    test('翻錯會鎖住，蓋回後才能再翻；翻兩張算 1 步', () {
      final g = MatchingGame(level: testLevels[0], random: Random(1));
      g.pick(0);
      expect(g.steps, 0, reason: '只翻一張還不算一步');
      g.pick(pairOf(g, 0));
      expect(g.steps, 1);

      final a = List.generate(g.cards.length, (j) => j).firstWhere((j) => !g.isMatched[j]);
      final b = List.generate(g.cards.length, (j) => j).firstWhere((j) => !g.isMatched[j] && g.cards[j] != g.cards[a]);
      g.pick(a);
      expect(g.pick(b), PickResult.mismatched);
      expect(g.isLocked, isTrue);

      final other = List.generate(g.cards.length, (j) => j).firstWhere((j) => !g.isOpen[j]);
      expect(g.pick(other), PickResult.ignored);
      expect(g.steps, 2, reason: '翻錯也算一步，鎖住時點牌不算');

      g.hideMismatched();
      expect(g.isOpen[a], isFalse);
      expect(g.isOpen[b], isFalse);
      expect(g.isLocked, isFalse);
    });

    test('全部配對完成：過關、算星數和金幣', () {
      final g = MatchingGame(level: testLevels[0], random: Random(1));
      for (var s = 0; s < 10; s++) {
        g.tick();
      }
      solve(g);
      expect(g.isWon, isTrue);
      expect(g.timeLeft, 50);
      expect(g.steps, 6, reason: '全對就是組數');
      expect(g.stars, 3);
      expect(g.coinsEarned(), 240, reason: '6 組 × 40');
    });

    test('金幣依星數每組 20／30／40；重玩只補星數進步的差額', () {
      MatchingGame after(int seconds) {
        final g = MatchingGame(level: testLevels[0], random: Random(1));
        for (var s = 0; s < seconds; s++) {
          g.tick();
        }
        expect(g.coinsEarned(), 0, reason: '還沒過關');
        solve(g);
        return g;
      }

      expect([after(50), after(40), after(10)].map((g) => (g.stars, g.coinsEarned())), [(1, 120), (2, 180), (3, 240)]);
      expect([0, 1, 2, 3].map((p) => after(10).coinsEarned(previousBest: p)), [240, 120, 60, 0]);
      expect(after(50).coinsEarned(previousBest: 3), 0, reason: '比之前差不會倒扣');
    });

    test('星數依剩餘時間比例', () {
      int starsWith(int secondsUsed) {
        final g = MatchingGame(level: testLevels[0], random: Random(1));
        for (var s = 0; s < secondsUsed; s++) {
          g.tick();
        }
        solve(g);
        return g.stars;
      }

      expect(starsWith(20), 3); // 剩 40/60
      expect(starsWith(35), 2); // 剩 25/60
      expect(starsWith(50), 1); // 剩 10/60
    });

    test('時間到就結束，不能再翻牌，也沒有金幣', () {
      final g = MatchingGame(level: testLevels[0], random: Random(1));
      var timeUp = false;
      for (var s = 0; s < 60; s++) {
        timeUp = g.tick();
      }
      expect(timeUp, isTrue);
      expect(g.isEnded, isTrue);
      expect(g.isWon, isFalse);
      expect(g.pick(0), PickResult.ignored);
      expect(g.coinsEarned(), 0);
    });

    test('偷看：每局一次，偷看期間不能翻牌，翻錯等待中的牌會先蓋回', () {
      final g = MatchingGame(level: testLevels[0], random: Random(1));
      g.pick(0);
      g.pick(differentFrom(g, 0));
      expect(g.startPeek(), isTrue);
      expect(g.isOpen.where((o) => o).length, 0);
      expect(List.generate(g.cards.length, g.isFaceUp).every((f) => f), isTrue);
      expect(g.pick(1), PickResult.ignored);

      g.endPeek();
      expect(g.isFaceUp(1), isFalse);
      expect(g.pick(1), PickResult.firstPicked);
      expect(g.startPeek(), isFalse); // 已經用過
    });

    test('時間到可以看廣告 +15 秒繼續，每局一次', () {
      final g = MatchingGame(level: testLevels[0], random: Random(1));
      expect(g.revive(), isFalse); // 還沒時間到
      for (var s = 0; s < 60; s++) {
        g.tick();
      }
      expect(g.revive(), isTrue);
      expect(g.isEnded, isFalse);
      expect(g.timeLeft, 15);
      expect(g.pick(0), PickResult.firstPicked);

      for (var s = 0; s < 15; s++) {
        g.tick();
      }
      expect(g.isEnded, isTrue);
      expect(g.revive(), isFalse);
    });
  });

  group('道具與裝備', () {
    MatchingGame newGame({int level = 0, int bonus = 0, double multiplier = 1}) => MatchingGame(
          level: testLevels[level],
          random: Random(1),
          bonusSeconds: bonus,
          coinMultiplier: multiplier,
        );

    test('放大鏡：配對已翻開的那張，沒翻牌就配第一組；每局一次', () {
      final g = newGame();
      g.pick(3);
      final partner = pairOf(g, 3);
      expect(g.useItem(ItemType.magnifier), isTrue);
      expect(g.isMatched[3] && g.isMatched[partner], isTrue);
      expect(g.firstPickedIndex, isNull);
      expect(g.steps, 0, reason: '放大鏡不算步');
      expect(g.useItem(ItemType.magnifier), isFalse);

      final g2 = newGame();
      g2.useItem(ItemType.magnifier);
      expect(g2.isMatched[0], isTrue);
      expect(g2.matchedPairs, 1);
    });

    test('放大鏡：翻錯等待中不能用；配完最後一組會過關', () {
      final g = newGame();
      g.pick(0);
      g.pick(differentFrom(g, 0));
      expect(g.canUseItem(ItemType.magnifier), isFalse);
      g.hideMismatched();
      expect(g.canUseItem(ItemType.magnifier), isTrue);

      final g2 = newGame();
      final lastPair = g2.cards.last;
      for (var i = 0; i < g2.cards.length; i++) {
        if (g2.isMatched[i] || g2.cards[i] == lastPair) continue;
        g2.pick(i);
        g2.pick(pairOf(g2, i));
      }
      expect(g2.pairsLeft, 1);
      g2.useItem(ItemType.magnifier);
      expect(g2.isWon, isTrue);
    });

    test('沙漏 +10 秒，時間到之後不能用', () {
      final g = newGame();
      g.tick();
      g.useItem(ItemType.hourglass);
      expect(g.timeLeft, 69);

      final g2 = newGame();
      for (var s = 0; s < 60; s++) {
        g2.tick();
      }
      expect(g2.useItem(ItemType.hourglass), isFalse);
    });

    test('護身符是大胃王限定，走透透不能用；翻錯次數照算', () {
      final g = newGame(level: 1);
      expect(g.useItem(ItemType.charm), isFalse);
      expect(g.usedItems, isEmpty);
      g.pick(0);
      g.pick(differentFrom(g, 0));
      expect(g.mistakes, 1);
    });

    test('招財貓和算盤都會增加金幣，可以疊加', () {
      final plain = newGame();
      solve(plain);
      expect(plain.coinsEarned(), 240);

      final g = newGame(multiplier: 1.2);
      g.useItem(ItemType.luckyCat);
      solve(g);
      expect(g.coinsEarned(), (240 * 1.2 * 1.5).round());
    });

    test('裝備：帽子加時間', () {
      final g = newGame(level: 2, bonus: 6);
      expect(g.timeLeft, 91);
      expect(g.totalSeconds, 91);
    });

    test('裝備效果換算與費用', () {
      expect(GearEffects.bonusSeconds(3), 6);
      expect(GearEffects.coinMultiplier(3), closeTo(1.3, 0.001));
      expect(GearEffects.comboCap(2), 7);
      expect(GearType.hat.maxLevel, 3);
      expect(GearType.cart.maxLevel, 2);
    });
  });

  group('內容資料', () {
    test('18 攤夜市，難度遞增，小吃種類夠最大的一攤用', () {
      expect(levels.length, 18);
      expect(levels.map((l) => l.name).toSet().length, 18);
      // 牌數由少到多：2 → 4 → 6 → 8 → 10 → 12 → 16 → 20 張，最多 20 張
      expect([for (final l in levels) l.pairs * 2], [2, 4, 4, 6, 6, 6, 8, 8, 8, 10, 10, 12, 12, 16, 16, 20, 20, 20]);
      // 最後一攤的時間最緊（平均每組可用秒數最少）
      double perPair(Level l) => l.seconds / l.pairs;
      expect(levels.map(perPair).reduce(min), perPair(levels.last));
      final maxPairs = levels.map((l) => l.pairs).reduce(max);
      expect(foods.length, greaterThanOrEqualTo(maxPairs));
      expect(foods.map((f) => f.name).toSet().length, foods.length);
      expect(foods.map((f) => f.emoji).toSet().length, foods.length);
      for (var i = 1; i < levels.length; i++) {
        final prev = levels[i - 1], cur = levels[i];
        // 牌更多，或牌一樣多但時間更少
        expect(cur.pairs > prev.pairs || cur.seconds < prev.seconds, isTrue, reason: cur.name);
      }
    });

    test('新卡背：夜市遊戲攤四款可以買，小吃王和火眼金睛只能靠成就', () {
      expect({
        for (final id in ['goldfish', 'balloon', 'ringtoss', 'lantern_fest']) id: skinById(id).price
      }, {
        'goldfish': 3000,
        'balloon': 5000,
        'ringtoss': 7000,
        'lantern_fest': 12000
      });
      for (final id in ['foodking', 'eagle_eye']) {
        expect(skinById(id).id, id);
        expect(skinById(id).achievementOnly, isTrue);
      }
      expect(achievements.firstWhere((a) => a.id == 'foods20').skinId, 'foodking');
      final perfect10 = achievements.firstWhere((a) => a.id == 'perfect10');
      expect(perfect10.skinId, 'eagle_eye');
      expect(perfect10.target, 10);
    });

    test('卡背：紅燈籠維持單色，其他都有花紋；摸麻將、戳戳樂取代青草茶、珍奶控；火眼金睛是貓頭鷹', () {
      expect(skinById(defaultSkinId).pattern, CardPattern.plain);
      expect(cardSkins.where((s) => s.id != defaultSkinId).every((s) => s.pattern != CardPattern.plain), isTrue);
      expect(cardSkins.map((s) => s.id), isNot(contains('jade')));
      expect(cardSkins.map((s) => s.id), isNot(contains('boba')));
      final mahjong = skinById('mahjong');
      expect((mahjong.name, mahjong.price, mahjong.mark, mahjong.pattern), ('摸麻將', 6000, '發', CardPattern.mahjong));
      final poke = skinById('pokepoke');
      expect((poke.name, poke.price, poke.pattern), ('戳戳樂', 9000, CardPattern.poke));
      expect(skinById('eagle_eye').mark, '🦉');
      expect(cardSkins.length, 26);
    });

    test('新卡背：珍奶、煙火、鹹酥雞、霓虹招牌用金幣買；彈珠台、夾娃娃等攤位開張，花紋各不相同', () {
      const ids = ['milk_tea', 'fireworks', 'fried_chicken', 'pinball', 'claw', 'neon'];
      final skins = [for (final id in ids) skinById(id)];
      expect(skins.map((s) => s.id), ids, reason: '找不到會退回預設卡背');
      expect(skins.map((s) => s.name), ['珍珠奶茶', '夜市煙火', '鹹酥雞', '彈珠台', '夾娃娃', '霓虹招牌']);
      expect(skins.map((s) => s.price), [1500, 2500, 8000, 0, 0, 20000]);
      expect(skins.map((s) => s.buyable), [true, true, true, false, false, true]);
      expect(skins.map((s) => s.upcoming), [false, false, false, true, true, false]);
      expect(skins.map((s) => s.perkLabel),
          ['大胃王 +5%', '每日挑戰 +6%', '點餐小費 +12%', '彈珠台攤 +12%', '夾娃娃攤 +15%', '所有金幣 +8%']);
      expect(skins.map((s) => s.art),
          [null, null, MarkArt.friedChicken, MarkArt.pinball, MarkArt.clawMachine, MarkArt.neonHeart],
          reason: '鹹酥雞、彈珠台、娃娃機、霓虹愛心沒有合適的 emoji，用畫的');
      final patterns = skins.map((s) => s.pattern).toSet();
      expect(patterns.length, 6);
      expect(cardSkins.where((s) => !ids.contains(s.id)).any((s) => patterns.contains(s.pattern)), isFalse,
          reason: '新花紋只給新卡背用');
    });

    test('商店排列：道具、裝備、卡背都依價格由便宜到貴，成就卡背、即將開張的卡背排最後', () {
      expect(ShopScreen.sortedItems.map((t) => t.price), [200, 250, 300, 600]);
      expect(ShopScreen.sortedGear.map((t) => t.name),
          ['hat', 'abacus', 'backpack', 'favor', 'glasses', 'cart', 'lunchBag']);
      final paid = ShopScreen.sortedSkins.where((s) => s.buyable).map((s) => s.price).toList();
      expect(paid, [...paid]..sort());
      expect(ShopScreen.sortedSkins.first.id, defaultSkinId);
      expect(
          ShopScreen.sortedSkins
              .skipWhile((s) => !s.achievementOnly)
              .every((s) => s.achievementOnly || s.upcoming),
          isTrue,
          reason: '成就卡背後面只接還沒開張的攤位卡背');
      expect(ShopScreen.sortedSkins.length, cardSkins.length);
    });

    test('裝備：7 件，大胃王限定的有標示', () {
      expect(GearType.values.map((g) => g.name), ['hat', 'abacus', 'cart', 'glasses', 'lunchBag', 'backpack', 'favor']);
      expect(GearType.values.where((g) => g.endlessOnly),
          {GearType.cart, GearType.lunchBag, GearType.backpack, GearType.favor});
    });

    test('卡背 id 不重複，預設卡背免費', () {
      expect(cardSkins.map((s) => s.id).toSet().length, cardSkins.length);
      expect(skinById(defaultSkinId).price, 0);
      expect(skinById('不存在').id, defaultSkinId);
    });

    test('20 種小吃都有專屬圖片，檔案都存在', () {
      for (final food in foods.where((f) => f.image != null)) {
        expect(File(food.image!).existsSync(), isTrue, reason: food.name);
      }
      expect(foods.every((f) => f.image != null), isTrue);
      expect(foods.map((f) => f.image).toSet().length, foods.length);
    });

    test('每日任務：每天 5 個，只能在走透透或只能在大胃王完成的各最多 2 個；一年內每天都抽得滿', () async {
      SharedPreferences.setMockInitialValues({});
      var today = DateTime(2026, 1, 1);
      final store = await ProgressStore.load(clock: () => today);
      final seen = <String>{};
      for (var d = 0; d < 365; d++) {
        today = DateTime(2026, 1, 1 + d);
        final tasks = store.todayTasks;
        expect(tasks.length, 5, reason: '$today');
        for (final mode in [TaskMode.tour, TaskMode.endless]) {
          expect(tasks.where((t) => t.mode == mode).length, lessThanOrEqualTo(maxTasksPerMode), reason: '$today $mode');
        }
        seen.addAll(tasks.map((t) => t.id));
      }
      expect(seen, dailyTaskPool.map((t) => t.id).toSet(), reason: '每個任務都抽得到');
    });

    test('每日任務的進度：大胃王輪數、單輪 10000 分（只記一次）、吃光、大胃王時間、每日挑戰、轉盤、配對 100 組', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await ProgressStore.load(clock: () => DateTime(2026, 11, 20, 12));
      await store.recordEndlessRound();
      await store.recordEndlessScore(12000);
      await store.recordEndlessScore(15000);
      store.recordAllClear();
      store.recordFever();
      await store.startDailyChallenge();
      await store.startDailyChallenge();
      await store.claimWheel(0, byAd: false);
      await store.recordMatch(foods[0], 1);
      expect(
        {
          for (final id in ['endless_round', 'endless_score', 'all_clear', 'fever', 'challenge', 'wheel', 'match100'])
            id: store.dailyProgress(id)
        },
        {'endless_round': 1, 'endless_score': 1, 'all_clear': 1, 'fever': 1, 'challenge': 1, 'wheel': 1, 'match100': 1},
      );
    });

    test('今日任務排序：可領的在上、沒完成的中間、領過的最下面', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await ProgressStore.load(clock: () => DateTime(2026, 11, 20, 12));
      final tasks = store.todayTasks;
      store.dailyProgress(tasks[0].id); // 先換日，免得等一下設的進度被清掉
      // 第 1 個完成並領掉、第 3 個完成沒領
      for (final t in [tasks[0], tasks[2]]) {
        await SharedPreferences.getInstance().then((p) => p.setInt('daily_p_${t.id}', t.target));
      }
      await store.claimDaily(tasks[0]);
      final ordered = DailyScreen.orderedTasks(store).map((t) => t.id).toList();
      expect(ordered.first, tasks[2].id);
      expect(ordered.last, tasks[0].id);
      expect(ordered.sublist(1, 4), [tasks[1].id, tasks[3].id, tasks[4].id]);
    });

    test('20 種小吃都有介紹；成就的卡背獎勵都存在，id 不重複', () {
      expect(foods.every((f) => f.description.isNotEmpty), isTrue);
      expect(achievements.map((a) => a.id).toSet().length, achievements.length);
      expect(dailyTaskPool.map((t) => t.id).toSet().length, dailyTaskPool.length);
      for (final a in achievements.where((a) => a.skinId != null)) {
        expect(cardSkins.any((s) => s.id == a.skinId && s.achievementOnly), isTrue, reason: a.id);
      }
      // 達成條件要對得上目前的關卡和小吃數量
      expect(achievements.firstWhere((a) => a.id == 'tour').target, levels.length);
      expect(achievements.firstWhere((a) => a.id == 'god').target, levels.length * 3);
      expect(achievements.firstWhere((a) => a.id == 'foods20').target, foods.length);
    });
  });

  group('ProgressStore', () {
    test('買卡背：金幣不夠買不了，買了會扣金幣並可換上', () async {
      final starry = skinById('starry');
      final fortune = skinById('fortune');
      final start = fortune.price + 100; // 買得起招財金，買不起夜空藍
      expect(start, lessThan(starry.price));
      SharedPreferences.setMockInitialValues({'coins': start});
      final store = await ProgressStore.load();
      expect(await store.buySkin(starry), isFalse);
      expect(store.coins, start);

      expect(await store.buySkin(fortune), isTrue);
      expect(store.coins, 100);
      expect(store.ownedSkins, {defaultSkinId, 'fortune'});
      expect(await store.buySkin(fortune), isFalse); // 不能重複買

      expect(store.equippedSkin, defaultSkinId);
      await store.equipSkin('fortune');
      expect(store.equippedSkin, 'fortune');
      await store.equipSkin('starry'); // 沒買的不能換
      expect(store.equippedSkin, 'fortune');
    });

    test('最佳星數只會往上更新', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await ProgressStore.load();
      expect(store.bestStars(2), 0);
      expect(await store.recordStars(2, 2), isTrue);
      expect(await store.recordStars(2, 1), isFalse);
      expect(store.bestStars(2), 2);
      expect(await store.recordStars(2, 3), isTrue);
      expect(store.bestStars(2), 3);
    });

    test('道具：買、用、數量不夠不能用', () async {
      SharedPreferences.setMockInitialValues({'coins': ItemType.hourglass.price + 50});
      final store = await ProgressStore.load();
      expect(await store.buyItem(ItemType.hourglass), isTrue);
      expect(store.coins, 50);
      expect(await store.buyItem(ItemType.hourglass), isFalse);
      expect(store.itemCount(ItemType.hourglass), 1);
      expect(await store.consumeItem(ItemType.hourglass), isTrue);
      expect(await store.consumeItem(ItemType.hourglass), isFalse);
      expect(store.itemCount(ItemType.hourglass), 0);
    });

    test('裝備升級：扣金幣、滿級後不能再升', () async {
      final costs = GearType.cart.costs;
      SharedPreferences.setMockInitialValues({'coins': costs[0] + costs[1] + 300});
      final store = await ProgressStore.load();
      expect(store.upgradeCost(GearType.cart), costs[0]);
      expect(await store.upgradeGear(GearType.cart), isTrue);
      expect(store.upgradeCost(GearType.cart), costs[1]);
      expect(await store.upgradeGear(GearType.cart), isTrue);
      expect(store.upgradeCost(GearType.cart), isNull);
      expect(await store.upgradeGear(GearType.cart), isFalse);
      expect(store.gearLevel(GearType.cart), 2);
      expect(store.coins, 300);
    });

    test('成就：要達成才能領，只能領一次，卡背獎勵不能用金幣買', () async {
      SharedPreferences.setMockInitialValues({'coins': 9999});
      final store = await ProgressStore.load();
      final god = achievements.firstWhere((a) => a.id == 'god');
      final combo = achievements.firstWhere((a) => a.id == 'combo5');
      expect(await store.buySkin(skinById('god')), isFalse);
      expect(await store.claimAchievement(combo), isFalse);

      await store.recordMatch(foods[0], 5);
      expect(store.isAchieved(combo), isTrue);
      expect(store.hasClaimableAchievement, isTrue);
      expect(await store.claimAchievement(combo), isTrue);
      expect(await store.claimAchievement(combo), isFalse);
      expect(store.coins, 10099);

      for (var i = 0; i < levels.length; i++) {
        await store.recordStars(i, 3);
      }
      expect(await store.claimAchievement(god), isTrue);
      expect(store.ownedSkins, contains('god'));
    });

    test('夜市大胃王紀錄：最高分、最多組數、輪數都計入成就，重置會清掉', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await ProgressStore.load();
      Achievement byId(String id) => achievements.firstWhere((a) => a.id == id);

      expect(await store.recordEndlessScore(24000, matches: 20), isTrue);
      expect(await store.recordEndlessScore(18000, matches: 85), isFalse, reason: '分數沒破紀錄');
      expect(store.endlessBest, 24000);
      expect(store.endlessBestMatches, 85, reason: '組數各自比較，沒破分數紀錄也會更新');
      await store.recordEndlessRound();
      await store.recordEndlessRound();
      expect(store.endlessRounds, 2);

      expect(store.isAchieved(byId('endless_first')), isTrue);
      expect(store.isAchieved(byId('endless_50000')), isFalse, reason: '24000 分還不到 50000');
      expect(store.isAchieved(byId('endless_100000')), isFalse);
      expect(store.isAchieved(byId('endless_pairs200')), isFalse, reason: '85 組還不到 200 組');
      await store.recordEndlessScore(0, matches: 200);
      expect(store.isAchieved(byId('endless_pairs200')), isTrue);
      expect(store.isAchieved(byId('endless_rounds20')), isFalse);

      expect(await store.claimAchievement(byId('endless_200000')), isFalse, reason: '還不到 200000 分');
      await store.recordEndlessScore(150000);
      expect(store.isAchieved(byId('endless_50000')), isTrue);
      expect(store.isAchieved(byId('endless_100000')), isTrue);
      expect(await store.claimAchievement(byId('endless_200000')), isFalse, reason: '150000 分還不夠');
      await store.recordEndlessScore(200000);
      expect(await store.claimAchievement(byId('endless_200000')), isTrue);
      expect(store.ownedSkins, contains('gourmet'));
      expect(await store.buySkin(skinById('gourmet')), isFalse, reason: '成就限定卡背不能用金幣買');

      await store.resetProgress();
      expect(store.endlessBest, 0);
      expect(store.endlessBestMatches, 0);
      expect(store.endlessRounds, 0);
    });

    test('圖鑑：同一種小吃只收錄一次', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await ProgressStore.load();
      expect(await store.recordMatch(foods[0], 1), isTrue);
      expect(await store.recordMatch(foods[0], 1), isFalse);
      expect(store.discoveredFoods, {foods[0].id});
    });

    test('圖鑑：1.0.2 以前存的中文名稱換成代號，收錄進度不會不見', () async {
      SharedPreferences.setMockInitialValues({
        'foods': ['雞排', '珍珠奶茶', '飯糰'],
      });
      final store = await ProgressStore.load();
      expect(store.discoveredFoods, {'chicken_cutlet', 'bubble_tea', 'rice_roll'});
      expect(await store.recordMatch(foodById('chicken_cutlet'), 1), isFalse, reason: '舊存檔收錄過的不算新的');
      expect(await store.recordMatch(foodById('tea_egg'), 1), isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('foods')!.toSet(), {'chicken_cutlet', 'bubble_tea', 'rice_roll', 'tea_egg'},
          reason: '再存一次就全部換成代號');
    });

    test('翻譯檔：每種小吃都有名稱和介紹', () {
      for (final food in foods) {
        expect(food.name, isNotEmpty, reason: food.id);
        expect(food.description, isNotEmpty, reason: food.id);
      }
      expect(foods.map((f) => f.id).toSet().length, foods.length, reason: '代號不能重複');
    });

    test('每日任務：同一天任務固定，換日後進度和領取都重來', () async {
      SharedPreferences.setMockInitialValues({});
      var today = DateTime(2026, 11, 7);
      final store = await ProgressStore.load(clock: () => today);
      final tasks = store.todayTasks;
      expect(tasks.length, dailyTaskCount);
      expect(tasks.map((t) => t.id).toSet().length, dailyTaskCount);
      expect(store.todayTasks.map((t) => t.id), tasks.map((t) => t.id));

      const task = DailyTask(id: 'match', description: '', target: 2, coins: 40);
      await store.recordMatch(foods[0], 1);
      expect(await store.claimDaily(task), isFalse); // 還沒完成
      await store.recordMatch(foods[0], 1);
      expect(await store.claimDaily(task), isTrue);
      expect(await store.claimDaily(task), isFalse); // 不能重複領
      expect(store.coins, 40);

      today = DateTime(2026, 11, 8);
      expect(store.dailyProgress('match'), 0);
      expect(store.isDailyClaimed(task), isFalse);
    });

    test('簽到：連續天數遞增，斷掉重來，滿 7 天循環', () async {
      SharedPreferences.setMockInitialValues({});
      var today = DateTime(2026, 11, 28); // 跨月份也要算連續
      final store = await ProgressStore.load(clock: () => today);
      final got = <int>[];
      for (var i = 0; i < 8; i++) {
        got.add(await store.checkIn());
        expect(await store.checkIn(), 0); // 同一天不能簽兩次
        today = today.add(const Duration(days: 1));
      }
      expect(got, [...checkInRewards, checkInRewards.first]);

      today = today.add(const Duration(days: 3)); // 斷掉
      expect(store.nextCheckInDay, 1);
    });

    test('月卡：買下給立即金幣，含購買當天共 30 天每天領一次，續購接在後面，剩超過 30 天不能買', () async {
      SharedPreferences.setMockInitialValues({});
      var today = DateTime(2026, 12, 20, 23, 50); // 跨年也要算對
      final store = await ProgressStore.load(clock: () => today);
      expect(store.monthCardActive, isFalse);
      expect(await store.claimMonthCard(), 0);
      expect(store.canBuyMonthCard, isTrue);

      await store.activateMonthCard();
      expect(store.coins, monthCardInstantCoins);
      expect(store.monthCardDaysLeft, monthCardDays);
      expect(store.hasClaimableDaily, isTrue);

      // 每天領一次，同一天不能領兩次
      var claimed = 0;
      for (var day = 0; day < monthCardDays; day++) {
        expect(await store.claimMonthCard(), monthCardDailyCoins, reason: '第 ${day + 1} 天');
        expect(await store.claimMonthCard(), 0);
        claimed++;
        today = today.add(const Duration(days: 1));
      }
      expect(claimed, monthCardDays);
      expect(store.coins, monthCardTotalCoins);
      expect(store.monthCardActive, isFalse, reason: '第 31 天到期');
      expect(await store.claimMonthCard(), 0);

      // 到期後再買：從今天重新算
      await store.activateMonthCard();
      expect(store.monthCardDaysLeft, monthCardDays);
      // 續購：接在後面變 60 天，之後剩超過 30 天不能再買
      expect(store.canBuyMonthCard, isTrue);
      await store.activateMonthCard();
      expect(store.monthCardDaysLeft, monthCardDays * 2);
      expect(store.canBuyMonthCard, isFalse);
      today = today.add(const Duration(days: monthCardDays));
      expect(store.monthCardDaysLeft, monthCardDays);
      expect(store.canBuyMonthCard, isTrue);

      // 重置遊戲進度不會清掉月卡（真錢買的）
      await store.resetProgress();
      expect(store.monthCardDaysLeft, monthCardDays);
    });

    test('月卡數值：每 NT\$1 拿到的金幣是一般方案的兩倍左右', () {
      expect(monthCardTotalCoins, 10500);
      final normal = coinPacks.first.coins / coinPacks.first.priceNtd;
      expect(monthCardTotalCoins / monthCardPriceNtd / normal, closeTo(2.1, 0.1));
    });

    test('過關紀錄：零失誤、三星計入成就和每日任務', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await ProgressStore.load();
      await store.recordWin(stars: 3, mistakes: 0);
      await store.recordWin(stars: 2, mistakes: 4);
      expect(store.perfectRuns, 1);
      expect(store.dailyProgress('clear'), 2);
      expect(store.dailyProgress('stars3'), 1);
      expect(store.dailyProgress('perfect'), 1);
    });

    test('重置進度：清掉金幣、解鎖、星數、卡背，保留聲音設定和移除廣告', () async {
      SharedPreferences.setMockInitialValues({
        'coins': 900,
        'unlocked': 4,
        'clears': 7,
        'stars_0': 3,
        'stars_2': 1,
        'owned_skins': ['fortune'],
        'equipped_skin': 'fortune',
        'muted': true,
        'music_on': false,
        'ads_removed': true,
        'item_hourglass': 3,
        'gear_hat': 2,
        'stat_best_combo': 5,
        'foods': ['雞排'],
        'ach_claimed': ['combo5'],
        'checkin_streak': 4,
      });
      final store = await ProgressStore.load();
      await store.resetProgress();
      expect(store.coins, 0);
      expect(store.unlocked, 1);
      expect(store.clears, 0);
      expect(store.bestStars(0), 0);
      expect(store.bestStars(2), 0);
      expect(store.ownedSkins, {defaultSkinId});
      expect(store.equippedSkin, defaultSkinId);
      expect(store.itemCount(ItemType.hourglass), 0);
      expect(store.gearLevel(GearType.hat), 0);
      expect(store.bestCombo, 0);
      expect(store.discoveredFoods, isEmpty);
      expect(store.isClaimed(achievements.firstWhere((a) => a.id == 'combo5')), isFalse);
      expect(store.checkInStreak, 0);
      expect(store.muted, isTrue);
      expect(store.musicOn, isFalse);
      expect(store.adsRemoved, isTrue);
    });
  });

  late FakeAdService ads;
  late FakeSoundService sounds;
  late ProgressStore store;

  /// 下一位點餐的客人要很久以後才來。
  const noStallOrders = <String, Object>{'stall_order_next': '2999-01-01T00:00:00.000'};

  /// 現在這個突發事件時段（當作已經發生過）。
  String todayStamp() => ProgressStore.stallEventSlot(DateTime.now());

  // 小螢幕上的橫幅字要排成一行
  Future<void> smallScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    await tester.pump();
  }

  Future<void> setUpStore(WidgetTester tester, Map<String, Object> saved) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // 新手導覽和夜市街開場白另外測；其他測試當作已經看過。
    // 客人點餐也另外測（saved 給 'stall_order_next': '' 打開）；其他測試不會有客人來點餐
    // 突發事件也另外測（saved 給 'stall_event_day': '' 打開）；其他測試當作今天抽過了
    SharedPreferences.setMockInitialValues({
      'tutorial_done': true,
      'street_intro_seen': true,
      'skin_intro_shown': true, // 卡背加成公告另外測
      'stall_event_day': todayStamp(),
      ...noStallOrders,
      ...saved
    }..removeWhere((_, v) => v == ''));
    store = await ProgressStore.load();
    ads = FakeAdService();
    sounds = FakeSoundService()
      ..muted = store.muted
      ..musicOn = store.musicOn;
  }

  /// 直接打開某一攤的遊戲畫面。
  Future<void> pumpGame(WidgetTester tester, {Map<String, Object> saved = const {}, int level = 0}) async {
    await setUpStore(tester, saved);
    await tester.pumpWidget(MaterialApp(
      home: GameScreen(
          levelIndex: level,
          store: store,
          ads: ads,
          sounds: sounds,
          random: Random(1),
          previewSeconds: 0,
          levelList: testLevels),
    ));
  }

  /// 從首頁開始。
  Future<void> pumpHome(WidgetTester tester,
      {Map<String, Object> saved = const {},
      LeaderboardService leaderboards = const NoLeaderboardService(),
      SeasonBoardService seasonBoard = const NoSeasonBoardService()}) async {
    await setUpStore(tester, saved);
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(
          store: store,
          ads: ads,
          sounds: sounds,
          random: Random(1),
          previewSeconds: 0,
          leaderboards: leaderboards,
          seasonBoard: seasonBoard),
    ));
  }

  /// 夜市街上看得到的客人和路人：圖 → 位置（坐著的不算）。
  Map<String, Rect> streetPeople(WidgetTester tester) {
    final names = {for (final g in StallCustomers.groups) ...g.map((c) => c.image)};
    return {
      for (final e in find.byType(Image).evaluate())
        if ((e.widget as Image).image case AssetImage(:final assetName) when names.contains(assetName))
          assetName: tester.getRect(find.byWidget(e.widget)),
    };
  }

  /// 正在說這句話的路人，腳踩的位置比主角高多少。
  double speakerAbove(WidgetTester tester, String text) {
    final who = find.ancestor(of: find.text(text).first, matching: find.byType(Column)).first;
    final feet = tester.getRect(find.descendant(of: who, matching: find.byType(Image)).last).bottom;
    return tester.getRect(find.byKey(const ValueKey('street_player'))).bottom - feet;
  }

  /// 等換頁動畫跑完。畫面上有燈籠動畫，所以不能用 pumpAndSettle。
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  /// 攤位頁：往下滑到升級攤車的按鈕（多了店名招牌，一開始在畫面外）。
  Future<void> showUpgrade(WidgetTester tester) async {
    // 列表只建看得到的部分，先一段一段往下捲到它出現
    final list = find.descendant(of: find.byType(StallScreen), matching: find.byType(ListView));
    for (var i = 0; i < 10 && find.byKey(const ValueKey('stall_upgrade')).evaluate().isEmpty; i++) {
      await tester.drag(list, const Offset(0, -150));
      await tester.pump();
    }
    await tester.ensureVisible(find.byKey(const ValueKey('stall_upgrade')));
    await tester.pump();
  }

  /// 取名視窗：按「好」，再按確認視窗的「就叫這個」。
  Future<void> saveStallName(WidgetTester tester) async {
    await tapAndSettle(tester, find.byKey(const ValueKey('stall_name_save')));
    await tapAndSettle(tester, find.byKey(const ValueKey('stall_name_confirm_yes')));
  }

  /// 按我的攤位的開張按鈕；第一次開張會在夜市街演 3 秒動畫才進攤位，所以多等一下。
  Future<void> tapOpenStall(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('open_stall')));
    for (var i = 0; i < 32; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await settle(tester);
  }

  /// 首頁按「開始遊戲」進夜市街（一進來站在自己的攤位前），走到翻牌攤再點裡面的玩法。
  Future<void> openMode(WidgetTester tester, String key) async {
    await tapAndSettle(tester, find.byKey(const ValueKey('play')));
    await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
    await tapAndSettle(tester, find.byKey(ValueKey(key)));
  }

  /// 用同樣的種子重建遊戲，得知牌的排列。從首頁進入的畫面用的是正式關卡，要傳 [levels]。
  MatchingGame mirror(int level, [List<Level> levelSet = testLevels]) =>
      MatchingGame(level: levelSet[level], random: Random(1));

  Future<void> solveOnScreen(WidgetTester tester, int level, {List<Level> levelSet = testLevels}) async {
    final g = mirror(level, levelSet);
    for (var i = 0; i < g.cards.length; i++) {
      if (g.isMatched[i]) continue;
      final j = pairOf(g, i);
      g.pick(i);
      g.pick(j);
      await tester.tap(find.byKey(ValueKey('card_$i')));
      await tester.tap(find.byKey(ValueKey('card_$j')));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 1550)); // 最後一組定格、特效放完才跳過關視窗
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('GameScreen', () {
    testWidgets('開了雞排店：翻到雞排就補食材、跳出 +2；滿了不跳', (tester) async {
      final cutlet = foodById('chicken_cutlet');
      final level = [for (var i = 0; i < testLevels.length; i++) i].firstWhere((i) => mirror(i).cards.contains(cutlet));
      for (final (stock, added) in [(0, 2), (40, 0)]) {
        await pumpGame(tester, level: level, saved: {
          'stall_last': DateTime.now().toIso8601String(),
          'stall_flavors': ['original'],
          'stall_stock': stock,
        });
        await tester.pump();
        final cutlets = [
          for (final e in tableOnScreen(tester).entries)
            if (e.value.id == 'chicken_cutlet') e.key
        ];
        expect(cutlets, hasLength(2));
        for (final i in cutlets) {
          await tester.tap(find.byKey(ValueKey('card_$i')));
        }
        await tester.pump();
        await tester.pump();
        expect(store.stallStock, stock + added);
        expect(find.byType(RestockFloat), added > 0 ? findsOneWidget : findsNothing);
        expect(find.textContaining(RegExp(r'雞排食材 \+2$')), added > 0 ? findsOneWidget : findsNothing);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(find.byType(RestockFloat), findsNothing);
        await tester.pumpWidget(const SizedBox());
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('開局：南機場夜市 12 張蓋著的牌', (tester) async {
      await pumpGame(tester);
      expect(find.text('南機場夜市'), findsOneWidget);
      expect(find.text('第 1 攤・台北'), findsOneWidget);
      expect(find.text('夜'), findsNWidgets(12));
    });

    testWidgets('翻錯 1.5 秒後蓋回，時間每秒倒數', (tester) async {
      await pumpGame(tester);
      final g = mirror(0);
      await tester.tap(find.byKey(const ValueKey('card_0')));
      await tester.tap(find.byKey(ValueKey('card_${differentFrom(g, 0)}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('不一樣，記住位置再試試'), findsOneWidget);
      expect(find.text('夜'), findsNWidgets(10));
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('夜'), findsNWidgets(10), reason: '1.4 秒時還開著');

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(cardFlipDuration);
      expect(find.text('夜'), findsNWidgets(12));
      expect(find.text('58'), findsOneWidget);
    });

    testWidgets('翻錯時點第三張不用等：錯的兩張馬上蓋回，第三張翻開當新的第一張', (tester) async {
      await pumpGame(tester);
      final g = mirror(0);
      final b = differentFrom(g, 0);
      final c = [
        for (var i = 1; i < 12; i++)
          if (i != b) i
      ].first;
      await tester.tap(find.byKey(const ValueKey('card_0')));
      await tester.tap(find.byKey(ValueKey('card_$b')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(ValueKey('card_$c')));
      await tester.pump();
      await tester.pump(cardFlipDuration);
      expect(find.text('夜'), findsNWidgets(11), reason: '只剩第三張開著');
      await tester.pump(mismatchHideDelay);
      expect(find.text('夜'), findsNWidgets(11), reason: '原本的計時取消了，第三張不會被蓋回');
    });

    testWidgets('過關視窗：撈金魚攤開幕倒數，過到第 4 攤說開幕了；重玩、老玩家都不提', (tester) async {
      for (final (level, saved, text) in [
        (2, <String, Object>{'stars_0': 1, 'stars_1': 1}, '再過 1 攤，撈金魚攤就開幕！'),
        (3, <String, Object>{'stars_0': 1, 'stars_1': 1, 'stars_2': 1}, '🎉 撈金魚攤開幕了！回夜市街看看'),
      ]) {
        await tester.pumpWidget(const SizedBox()); // 上一局的過關視窗收掉，重新開一局
        await pumpGame(tester, level: level, saved: saved);
        await solveOnScreen(tester, level);
        expect(find.text(text), findsOneWidget, reason: '第 ${level + 1} 攤');
      }
      // 過過的攤位再玩一次、更新前就撈過金魚：都不提
      for (final saved in [
        <String, Object>{'stars_0': 1, 'stars_1': 1, 'stars_2': 1},
        <String, Object>{'stars_0': 1, 'stars_1': 1, 'fish_rounds': 2},
      ]) {
        await tester.pumpWidget(const SizedBox());
        await pumpGame(tester, level: 1, saved: saved);
        await solveOnScreen(tester, 1);
        expect(find.textContaining('撈金魚攤'), findsNothing, reason: '$saved');
      }
    });

    testWidgets('過關視窗：看廣告金幣 ×2 是唯一的大按鈕，不看廣告用下面的小字前往下一攤，X 回到夜市列表', (tester) async {
      await pumpGame(tester);
      await solveOnScreen(tester, 0);
      final ad = find.byKey(const ValueKey('dialog_ad'));
      expect(find.descendant(of: ad, matching: find.byType(FilledButton)), findsOneWidget, reason: '看廣告是主要按鈕');
      expect(find.descendant(of: ad, matching: find.text('廣告')), findsOneWidget, reason: '保留廣告標籤');
      final link = find.byKey(const ValueKey('dialog_primary'));
      expect(link, findsOneWidget);
      expect(tester.widget(link), isA<TextButton>(), reason: '前往下一攤是小字連結');
      expect(find.descendant(of: link, matching: findCoinText('領 🪙 240，前往下一攤')), findsOneWidget);
      expect(tester.getTopLeft(ad).dy, lessThan(tester.getTopLeft(link).dy), reason: '小字在廣告下面');
      expect(find.text('前往下一攤：城隍廟夜市'), findsNothing);
      expect(find.byKey(const ValueKey('dialog_leave')), findsNothing, reason: '回到夜市列表改用右上角 X');
      expect(find.byKey(const ValueKey('dialog_close')), findsOneWidget);

      await tester.tap(link);
      await settle(tester);
      expect(find.text('城隍廟夜市'), findsOneWidget, reason: '不看廣告也能前往下一攤');
      expect(store.coins, 240);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('已經滿星的攤位重玩：不給金幣，也沒有看廣告金幣 ×2，招財貓不能用', (tester) async {
      await pumpGame(tester, saved: {'stars_0': 3, 'item_luckyCat': 1});
      expect(find.text('已滿星'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('item_luckyCat')));
      await tester.pump();
      expect(store.itemCount(ItemType.luckyCat), 1, reason: '沒有金幣可以加成，不浪費');
      await solveOnScreen(tester, 0);
      expect(findCoinText('這一攤已經拿滿 3 顆星，重玩沒有金幣'), findsOneWidget);
      expect(find.byKey(const ValueKey('dialog_ad')), findsNothing, reason: '沒有金幣就不用看廣告加倍');
      expect(find.ancestor(of: find.text('前往下一攤：城隍廟夜市'), matching: find.byType(FilledButton)), findsOneWidget,
          reason: '沒有廣告時前往下一攤是黃色實心');
      await tester.tap(find.byKey(const ValueKey('dialog_primary')));
      await tester.pump();
      expect(store.coins, 0);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('重玩星數進步：只補差額', (tester) async {
      await pumpGame(tester, saved: {'stars_0': 1});
      await solveOnScreen(tester, 0);
      expect(findCoinText('剩餘 60 秒，用了 6 步'), findsOneWidget);
      expect(findCoinText('星數進步了！獲得 🪙 120'), findsOneWidget, reason: '6 組 ×（40 − 20）');
      expect(find.byKey(const ValueKey('dialog_ad')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('dialog_primary')));
      await tester.pump();
      expect((store.coins, store.bestStars(0)), (120, 3));
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('過關：金幣、解鎖、星數寫進存檔，可以直接前往下一攤', (tester) async {
      await pumpGame(tester);
      await solveOnScreen(tester, 0);
      expect(find.text('收攤！南機場夜市完成'), findsOneWidget);
      expect(find.text('★★★'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('dialog_primary')));
      await settle(tester);
      expect(find.text('城隍廟夜市'), findsOneWidget);
      expect(findCoinText('🪙 240'), findsOneWidget); // 6 組 × 40（3 星）
      expect(find.text('夜'), findsNWidgets(16));
      expect(store.coins, 240);
      expect(store.unlocked, 2);
      expect(store.clears, 1);
      expect(store.bestStars(0), 3);
      expect(ads.rewardedShown, 0);
    });

    for (final (watchAd, expected) in [(false, 1), (true, 0)]) {
      testWidgets('評分提示：第一次拿三顆星跳；看廣告領雙倍那次不跳（${watchAd ? '看廣告' : '沒看廣告'}）', (tester) async {
        await setUpStore(tester, reviewReady);
        final review = FakeReviewService();
        await tester.pumpWidget(MaterialApp(
          home: GameScreen(
              levelIndex: 0,
              store: store,
              ads: ads,
              sounds: sounds,
              random: Random(1),
              previewSeconds: 0,
              levelList: testLevels,
              reviews: ReviewPrompter(store: store, service: review, appVersion: () async => 'test')),
        ));
        await solveOnScreen(tester, 0);
        expect(find.text('★★★'), findsOneWidget);
        await tester.tap(find.byKey(ValueKey(watchAd ? 'dialog_ad' : 'dialog_close')));
        await settle(tester);
        expect(review.requested, expected);
      });
    }

    testWidgets('過關看廣告，金幣 ×2', (tester) async {
      await pumpGame(tester);
      await solveOnScreen(tester, 0);
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await settle(tester);
      expect(ads.rewardedShown, 1);
      expect(store.coins, 480);
      expect(findCoinText('🪙 480'), findsOneWidget);
    });

    testWidgets('第 3 局過關播插頁式廣告；看過獎勵型廣告的那次不播', (tester) async {
      await pumpGame(tester, saved: {'stat_level_games': 2});
      await solveOnScreen(tester, 0);
      await tester.tap(find.byKey(const ValueKey('dialog_primary')));
      await tester.pump();
      expect(ads.interstitialShown, 1);

      await tester.pumpWidget(const SizedBox()); // 清掉畫面，重新開一局
      await pumpGame(tester, saved: {'stat_level_games': 2});
      await solveOnScreen(tester, 0);
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      expect(ads.interstitialShown, 0);
    });

    testWidgets('看廣告偷看全部 2 秒，每局只能一次；播廣告時暫停音樂', (tester) async {
      await pumpGame(tester);
      await tester.tap(find.byKey(const ValueKey('peek')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(ads.rewardedShown, 1);
      expect(sounds.musicEvents, ['pause', 'resume']);
      expect(find.text('夜'), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('夜'), findsNWidgets(12));

      await tester.tap(find.byKey(const ValueKey('peek')));
      await tester.pump();
      expect(ads.rewardedShown, 1);
    });

    testWidgets('時間到也算一局：第 3 局時間到重新開始或離開都播插頁式廣告', (tester) async {
      for (final leave in [false, true]) {
        ads.interstitialShown = 0;
        await tester.pumpWidget(const SizedBox());
        await pumpGame(tester, saved: {'stat_level_games': 2});
        await tester.pump(const Duration(seconds: 60));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('時間到了'), findsOneWidget);
        expect(ads.interstitialShown, 0, reason: '還在時間到視窗，還沒播');
        await tester.tap(find.byKey(ValueKey(leave ? 'dialog_close' : 'dialog_primary')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(ads.interstitialShown, 1, reason: leave ? '離開' : '重新開始');
        expect(store.levelGames, 3);
      }
    });

    testWidgets('時間到看廣告續命不算一局，也不播插頁式廣告', (tester) async {
      await pumpGame(tester, saved: {'stat_level_games': 2});
      await tester.pump(const Duration(seconds: 60));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('時間到了'), findsNothing);
      expect(ads.interstitialShown, 0);
      expect(store.levelGames, 2);
    });

    testWidgets('時間到看廣告 +15 秒繼續；廣告失敗會回到時間到視窗', (tester) async {
      await pumpGame(tester);
      await tester.pump(const Duration(seconds: 60));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('時間到了'), findsOneWidget);
      // 廣告維持原本的深黃字外框樣式、排第一個，其他兩個是黃色外框
      final adSide = tester
          .widget<OutlinedButton>(
              find.descendant(of: find.byKey(const ValueKey('dialog_ad')), matching: find.byType(OutlinedButton)))
          .style!
          .side!
          .resolve({})!;
      expect(adSide.color, const Color(0xFFA2580A), reason: '廣告按鈕是原本的深黃色');
      final adFill = tester
          .widget<OutlinedButton>(
              find.descendant(of: find.byKey(const ValueKey('dialog_ad')), matching: find.byType(OutlinedButton)))
          .style!
          .backgroundColor!
          .resolve({});
      expect(adFill, ResultDialog.adFill, reason: '廣告按鈕黃色底');
      // 看廣告續命是唯一的大按鈕；重新開始是下面的小字，回到夜市列表改用右上角 X
      expect(tester.widget(find.byKey(const ValueKey('dialog_primary'))), isA<TextButton>(), reason: '重新開始是小字');
      expect(find.text('重新開始這一攤'), findsOneWidget);
      expect(find.text('回到夜市列表'), findsNothing);
      expect(find.byKey(const ValueKey('dialog_close')), findsOneWidget);
      expect(find.byKey(const ValueKey('dialog_upgrade')), findsNothing, reason: '不再有強化裝備');
      final adTop = tester.getTopLeft(find.byKey(const ValueKey('dialog_ad'))).dy;
      expect(adTop, lessThan(tester.getTopLeft(find.text('重新開始這一攤')).dy), reason: '廣告排第一個');

      ads.rewardSucceeds = false;
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('廣告目前無法播放，請稍後再試'), findsOneWidget);
      expect(find.text('時間到了'), findsOneWidget);

      ads.rewardSucceeds = true;
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('時間到了'), findsNothing);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('多 15 秒，加油！'), findsOneWidget);

      await tester.pump(const Duration(seconds: 15));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('時間到了'), findsOneWidget);
      expect(find.byKey(const ValueKey('dialog_ad')), findsNothing); // 每局只能一次
      expect(find.ancestor(of: find.text('重新開始這一攤'), matching: find.byType(FilledButton)), findsOneWidget,
          reason: '沒有廣告選項時，重新開始恢復成黃色實心');
      await tester.tap(find.text('重新開始這一攤'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3)); // 讓提示訊息計時結束
    });

    testWidgets('音效：翻牌、翻錯、配對、過關、金幣各自播放', (tester) async {
      await pumpGame(tester);
      final g = mirror(0);
      await tester.tap(find.byKey(const ValueKey('card_0')));
      await tester.tap(find.byKey(ValueKey('card_${differentFrom(g, 0)}')));
      await tester.pump(const Duration(seconds: 1));
      expect(sounds.played, [Sfx.flip, Sfx.miss]);
      await tester.pump(const Duration(seconds: 1)); // 等翻錯的牌蓋回去

      sounds.played.clear();
      await solveOnScreen(tester, 0);
      expect(sounds.played.first, Sfx.flip);
      expect(sounds.played, contains(Sfx.match));
      expect(sounds.played, isNot(contains(Sfx.combo)), reason: '走透透沒有連擊');
      expect(sounds.played.last, Sfx.win);

      await tester.tap(find.byKey(const ValueKey('dialog_primary')));
      await tester.pump();
      expect(sounds.played.last, Sfx.coin);
    });

    testWidgets('最難的大東夜市 24 張牌也能完整顯示', (tester) async {
      await pumpGame(tester, level: 5);
      expect(find.text('大東夜市'), findsOneWidget);
      expect(find.text('夜'), findsNWidgets(24));
      for (var i = 0; i < 24; i++) {
        expect(tester.getRect(find.byKey(ValueKey('card_$i'))).bottom, lessThan(2556 / 3));
      }
    });

    testWidgets('道具列：使用沙漏加時間、扣數量，每局只能用一次', (tester) async {
      await pumpGame(tester, saved: {'item_hourglass': 2});
      await tester.tap(find.byKey(const ValueKey('item_hourglass')));
      await tester.pump();
      expect(find.text('70'), findsOneWidget);
      expect(store.itemCount(ItemType.hourglass), 1);
      expect(find.text('已用'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('item_hourglass')));
      await tester.pump();
      expect(store.itemCount(ItemType.hourglass), 1);
    });

    testWidgets('道具用完：可以看廣告領一個，倒數暫停', (tester) async {
      await pumpGame(tester);
      await tester.tap(find.byKey(const ValueKey('item_magnifier')));
      await settle(tester);
      expect(find.text('🔍 放大鏡用完了'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tapAndSettle(tester, find.byKey(const ValueKey('free_item')));
      expect(ads.rewardedShown, 1);
      expect(store.itemCount(ItemType.magnifier), 1);
      final time = int.parse(tester.widget<Text>(find.byKey(const ValueKey('time'))).data!);
      expect(time, greaterThanOrEqualTo(58));
      await tester.pump(const Duration(seconds: 3)); // 讓提示訊息計時結束
    });

    testWidgets('放大鏡配對一組，並收錄進圖鑑', (tester) async {
      await pumpGame(tester, saved: {'item_magnifier': 1});
      await tester.tap(find.byKey(const ValueKey('item_magnifier')));
      await settle(tester);
      expect(find.text('夜'), findsNWidgets(10));
      expect(store.discoveredFoods.length, 1);
      expect(find.textContaining('收錄圖鑑'), findsOneWidget);
    });

    testWidgets('裝備生效：帽子增加時間、算盤增加金幣', (tester) async {
      await pumpGame(tester, saved: {'gear_hat': 1, 'gear_abacus': 1});
      expect(find.text('62'), findsOneWidget);
      await solveOnScreen(tester, 0);
      expect(findCoinText('獲得 🪙 264'), findsOneWidget, reason: '6 組 × 40 × 1.1');
    });

    testWidgets('卡背加成：裝備招財金過關，結算多一行卡背加成，領的金幣也算進去', (tester) async {
      await pumpGame(tester, saved: {
        'owned_skins': ['fortune'],
        'equipped_skin': 'fortune',
      });
      await solveOnScreen(tester, 0);
      expect(findCoinText('獲得 🪙 240'), findsOneWidget);
      expect(findCoinText('🎴 卡背加成 +🪙 14'), findsOneWidget, reason: '240 ×（走透透 5% + 收藏 1%）');
      expect(findCoinText('領 🪙 254，前往下一攤'), findsOneWidget);
      expect(store.coins, 254);
    });

    testWidgets('沒有卡背加成時結算不顯示加成那一行', (tester) async {
      await pumpGame(tester);
      await solveOnScreen(tester, 0);
      expect(find.textContaining('卡背加成'), findsNothing);
      expect(store.coins, 240);
    });

    Future<void> pumpGameWithShop(WidgetTester tester, Map<String, Object> saved) async {
      await setUpStore(tester, saved);
      await tester.pumpWidget(MaterialApp(
        home: GameScreen(
            levelIndex: 0,
            store: store,
            ads: ads,
            sounds: sounds,
            random: Random(1),
            previewSeconds: 0,
            purchases: DevPurchaseService(),
            levelList: testLevels),
      ));
    }

    testWidgets('還沒有卡背、金幣夠買：結算提示可以買卡背，點了打開卡背商店', (tester) async {
      await pumpGameWithShop(tester, {'coins': 1300});
      await solveOnScreen(tester, 0);
      expect(store.coins, 1540);
      expect(findCoinText('🎴 金幣夠買卡背了！裝備卡背能多拿金幣'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('dialog_tip')));
      await tester.pumpAndSettle();
      expect(find.byType(ShopScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('skin_collection')), findsOneWidget, reason: '直接在卡背分頁');
    });

    testWidgets('金幣不夠或已經有卡背：結算不提示買卡背', (tester) async {
      await pumpGameWithShop(tester, {'coins': 100});
      await solveOnScreen(tester, 0);
      expect(find.byKey(const ValueKey('dialog_tip')), findsNothing, reason: '340 枚買不起最便宜的卡背');

      await pumpGameWithShop(tester, {
        'coins': 5000,
        'owned_skins': ['fortune'],
      });
      await solveOnScreen(tester, 0);
      expect(find.byKey(const ValueKey('dialog_tip')), findsNothing, reason: '已經有卡背加成');
    });

    testWidgets('過關時顯示新達成的成就，零失誤和圖鑑都有紀錄', (tester) async {
      await pumpGame(tester);
      await solveOnScreen(tester, 0);
      expect(find.text('🏆 成就達成：初逛夜市'), findsOneWidget);
      expect(find.text('🏆 成就達成：零失誤'), findsOneWidget);
      expect(find.text('🏆 成就達成：連擊高手'), findsNothing, reason: '連擊只在大胃王累積');
      expect(store.bestCombo, lessThan(5));
      expect(store.perfectRuns, 1);
      expect(store.discoveredFoods.length, 6);
    });

    testWidgets('配對特效：放完就消失，不飄分數，不擋住點牌', (tester) async {
      await pumpGame(tester);
      final g = mirror(0);
      final second = pairOf(g, 0);
      await tester.tap(find.byKey(const ValueKey('card_0')));
      await tester.tap(find.byKey(ValueKey('card_$second')));
      await tester.pump();
      expect(find.byType(MatchBurst), findsNothing, reason: '先翻開、定格一下');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(MatchBurst), findsNothing, reason: '定格中');
      await tester.pump(const Duration(milliseconds: 100)); // 0.5 秒：開始爆開
      expect(find.byType(MatchBurst), findsNWidgets(2));

      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('+100'), findsNothing);

      // 第二組：特效進行中也能繼續點牌
      g.pick(0);
      g.pick(second);
      final next = List.generate(g.cards.length, (j) => j).firstWhere((j) => !g.isMatched[j]);
      await tester.tap(find.byKey(ValueKey('card_$next')));
      await tester.tap(find.byKey(ValueKey('card_${pairOf(g, next)}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MatchBurst), findsNWidgets(4));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pump();
      expect(find.byType(MatchBurst), findsNothing);
    });

    testWidgets('卡背：emoji 圖案放大，各種大小都不會超出卡背', (tester) async {
      for (final id in ['pokepoke', 'goldfish', 'tour']) {
        expect(skinById(id).markScale, greaterThan(1), reason: '$id 的圖案要放大');
      }
      expect(skinById('fortune').markScale, 1, reason: '文字卡背維持原本大小');
      for (final width in [36.0, 60.0, 110.0]) {
        for (final skin in cardSkins) {
          await tester.pumpWidget(MaterialApp(
            home:
                Center(child: SizedBox(width: width, height: width * 4 / 3, child: CardBack(skin: skin, width: width))),
          ));
          expect(tester.takeException(), isNull, reason: '${skin.id} 寬 $width');
          // 自己畫的圖案（鹹酥雞、娃娃機…）檢查畫圖的範圍，其他檢查中間的字
          final mark = tester.getRect(skin.art == null
              ? find.text(skin.mark)
              : find.byWidgetPredicate((w) => w is CustomPaint && w.painter is MarkArtPainter));
          final card = tester.getRect(find.byType(CardBack));
          expect(card.contains(mark.topLeft) && card.contains(mark.bottomRight - const Offset(0.01, 0.01)), isTrue,
              reason: '${skin.id} 寬 $width 的圖案在卡背裡面');
        }
      }
      // emoji 卡背的字級比文字卡背大
      await tester.pumpWidget(MaterialApp(home: CardBack(skin: skinById('pokepoke'), width: 100)));
      final boba = tester.widget<Text>(find.text('🎁')).style!.fontSize!;
      await tester.pumpWidget(MaterialApp(home: CardBack(skin: skinById('fortune'), width: 100)));
      final fortune = tester.widget<Text>(find.text('福')).style!.fontSize!;
      expect(boba, greaterThan(fortune));
    });

    testWidgets('重新開始：先確認，取消就繼續；確認後從頭開始', (tester) async {
      await pumpGame(tester);
      final g = mirror(0);
      final i = 0;
      final j = pairOf(g, i);
      await tester.tap(find.byKey(ValueKey('card_$i')));
      await tester.tap(find.byKey(ValueKey('card_$j')));
      await tester.pump(const Duration(milliseconds: 1100));
      String text(String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;
      expect(text('steps'), '1');
      expect(find.byKey(const ValueKey('score')), findsNothing, reason: '走透透沒有分數');
      expect(find.byKey(const ValueKey('combo')), findsNothing);

      await tapAndSettle(tester, find.byKey(const ValueKey('restart')));
      expect(find.text('重新開始這一攤？'), findsOneWidget);
      final time = text('time');
      await tester.pump(const Duration(seconds: 3));
      await tapAndSettle(tester, find.text('繼續玩'));
      expect(text('steps'), '1', reason: '取消就繼續這一局');
      // 視窗開了 3 秒；關掉視窗的 0.6 秒內恢復倒數可能剛好扣 1 秒，沒暫停的話會少 3 秒以上
      expect(int.parse(text('time')), greaterThanOrEqualTo(int.parse(time) - 1), reason: '確認視窗開著時不倒數');

      await tapAndSettle(tester, find.byKey(const ValueKey('restart')));
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_restart')));
      expect(text('steps'), '0');
      expect(text('time'), '60');
      expect(tester.widget<CardWidget>(find.byKey(ValueKey('card_$i'))).isMatched, isFalse);
      expect(find.text('南機場夜市'), findsOneWidget, reason: '還是同一攤');
    });

    testWidgets('小螢幕：招牌上的夜市名稱和副標維持一行（多了重新開始按鈕也不會擠成直排）', (tester) async {
      await setUpStore(tester, const {'coins': 99999, 'unlocked': 18});
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      for (var i = 0; i < levels.length; i++) {
        await tester.pumpWidget(MaterialApp(
          // 每一攤給不同的 key，才會重新建立畫面（不然會沿用上一攤的狀態）
          home: GameScreen(
              key: ValueKey(i),
              levelIndex: i,
              store: store,
              ads: ads,
              sounds: sounds,
              random: Random(1),
              previewSeconds: 0),
        ));
        expect(tester.takeException(), isNull, reason: levels[i].name);
        expect(tester.getRect(find.text(levels[i].name)).height, lessThan(40), reason: '${levels[i].name} 一行');
        expect(tester.getRect(find.text('第 ${i + 1} 攤・${levels[i].city}')).height, lessThan(24));
      }
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
      ));
      expect(tester.takeException(), isNull, reason: '大胃王上方不跑版');
      expect(tester.getRect(find.byKey(const ValueKey('endless_progress'))).height, lessThan(30));
      expect(tester.getRect(find.byKey(const ValueKey('score'))).right, lessThanOrEqualTo(320), reason: '大分數不超出畫面');
      expect(find.byKey(const ValueKey('restart')), findsOneWidget);
    });

    testWidgets('正式關卡排版：牌少時固定欄數並置中，最多 20 張在小螢幕也放得下', (tester) async {
      await setUpStore(tester, const {'unlocked': 18});
      Future<void> open(int index) async {
        await tester.pumpWidget(MaterialApp(
          home: GameScreen(
              key: ValueKey(index), levelIndex: index, store: store, ads: ads, sounds: sounds, previewSeconds: 0),
        ));
        await tester.pump();
      }

      int columnsOnScreen() {
        final top = tester.getRect(find.byKey(const ValueKey('card_0'))).top;
        var n = 0;
        while (find.byKey(ValueKey('card_$n')).evaluate().isNotEmpty &&
            (tester.getRect(find.byKey(ValueKey('card_$n'))).top - top).abs() < 1) {
          n++;
        }
        return n;
      }

      final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
      // 第 1 關 2 張、第 2 關 4 張、第 4 關 6 張、第 7 關 8 張、第 10 關 10 張
      for (final (index, cards, columns) in [(0, 2, 2), (1, 4, 2), (3, 6, 3), (6, 8, 4), (9, 10, 5)]) {
        await open(index);
        expect(find.byKey(ValueKey('card_${cards - 1}')), findsOneWidget, reason: '第 ${index + 1} 關');
        expect(find.byKey(ValueKey('card_$cards')), findsNothing);
        expect(columnsOnScreen(), columns, reason: '第 ${index + 1} 關欄數');
        final first = tester.getRect(find.byKey(const ValueKey('card_0')));
        final last = tester.getRect(find.byKey(ValueKey('card_${columns - 1}')));
        expect(first.width, lessThanOrEqualTo(110.5), reason: '牌少時卡片不要太大');
        expect(((first.left + last.right) / 2 - screenWidth / 2).abs(), lessThan(1), reason: '第 ${index + 1} 關置中');
      }

      // 最多 20 張的關卡在最小的螢幕上不跑版
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      await open(17);
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 20; i++) {
        expect(tester.getRect(find.byKey(ValueKey('card_$i'))).bottom, lessThan(568), reason: '第 $i 張超出畫面');
      }
    });

    testWidgets('連續配對時，每組特效都會按時放完，不會因為前面的放完而重播', (tester) async {
      await pumpGame(tester);
      final g = mirror(0);
      for (var n = 0; n < 3; n++) {
        final i = List.generate(g.cards.length, (k) => k).firstWhere((k) => !g.isMatched[k]);
        final j = pairOf(g, i);
        g.pick(i);
        g.pick(j);
        await tester.tap(find.byKey(ValueKey('card_$i')));
        await tester.tap(find.byKey(ValueKey('card_$j')));
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(MatchBurst), findsWidgets);
      // 每 0.1 秒畫一次，最後一組定格 0.45 秒＋特效 1 秒後就該放完
      for (var t = 0; t < 16; t++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(MatchBurst), findsNothing);
    });

    testWidgets('手機開了減少動態效果就不放特效', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true, size: Size(393, 852)),
          child: GameScreen(
              levelIndex: 0,
              store: store,
              ads: ads,
              sounds: sounds,
              random: Random(1),
              previewSeconds: 0,
              levelList: testLevels),
        ),
      ));
      final g = mirror(0);
      await tester.tap(find.byKey(const ValueKey('card_0')));
      await tester.tap(find.byKey(ValueKey('card_${pairOf(g, 0)}')));
      await tester.pump();
      expect(find.text('夜'), findsNWidgets(10));
      expect(find.byType(MatchBurst), findsNothing);
    });

    testWidgets('小吃翻開時顯示專屬圖片而不是 emoji', (tester) async {
      await pumpGame(tester);
      final g = mirror(0);
      await tester.tap(find.byKey(const ValueKey('card_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(ValueKey(g.cards[0].image!)), findsWidgets);
      expect(find.text(g.cards[0].emoji), findsNothing);
    });

    testWidgets('買了卡背後，牌桌用新卡背', (tester) async {
      await pumpGame(tester, saved: {
        'owned_skins': ['fortune'],
        'equipped_skin': 'fortune',
      });
      expect(find.text('福'), findsNWidgets(12));
      expect(find.text('夜'), findsNothing);
    });
  });

  group('畫面流程', () {
    group('拉霸數字', () {
      const style = TextStyle(fontSize: 40);
      Future<void> pumpNumber(WidgetTester tester, int value) =>
          tester.pumpWidget(MaterialApp(home: Center(child: RollingNumber(value: value, style: style))));
      List<(String, double)> glyphs(WidgetTester tester) => [
            for (final e in find.descendant(of: find.byType(RollingNumber), matching: find.byType(Text)).evaluate())
              ((e.widget as Text).data!, tester.getTopLeft(find.byWidget(e.widget)).dy),
          ];

      testWidgets('停下來時每一位剛好在新數字上', (tester) async {
        await pumpNumber(tester, 12800);
        await pumpNumber(tester, 13500);
        await tester.pump(const Duration(milliseconds: 300));
        expect(glyphs(tester).map((g) => g.$1).join(), isNot('13500'), reason: '還在滾');
        await tester.pump(const Duration(seconds: 2));
        expect(glyphs(tester).map((g) => g.$1).join(), '13500');
        final tops = glyphs(tester).map((g) => g.$2).toSet();
        expect(tops.length, 1, reason: '每一位都對齊停好');
      });

      testWidgets('滾到一半又加分：從當下的位置接著滾，不會跳格', (tester) async {
        await pumpNumber(tester, 12800);
        await pumpNumber(tester, 13500);
        await tester.pump(const Duration(milliseconds: 350));
        final before = glyphs(tester);
        await pumpNumber(tester, 14000);
        final after = glyphs(tester);
        expect(after.length, before.length);
        for (var i = 0; i < before.length; i++) {
          expect(after[i].$1, before[i].$1, reason: '同一格顯示的數字不變');
          expect(after[i].$2, closeTo(before[i].$2, 0.5), reason: '位置不會跳');
        }
        await tester.pump(const Duration(seconds: 2));
        expect(glyphs(tester).map((g) => g.$1).join(), '14000');
      });
    });

    testWidgets('成就：可以領取的置頂，還沒達成的在中間，已領取的放最下面；領完會移到下面', (tester) async {
      // 過關 1 次（初逛夜市，已經領過）、最高 5 連擊（連擊高手，可以領）、零失誤 1 次（零失誤，可以領）
      await setUpStore(tester, {
        'clears': 1,
        'stat_best_combo': 5,
        'stat_perfect_runs': 1,
        'ach_claimed': ['first_clear'],
      });
      List<String> ids() => AchievementsScreen.ordered(store).map((a) => a.id).toList();
      expect(ids().take(2), ['combo5', 'perfect'], reason: '可以領的在最上面，照原本順序');
      expect(ids().last, 'first_clear', reason: '已領取的在最下面');
      expect(ids().length, achievements.length);

      await tester.pumpWidget(MaterialApp(home: AchievementsScreen(store: store, sounds: sounds)));
      final first = tester.getTopLeft(find.byKey(const ValueKey('claim_combo5'))).dy;
      final second = tester.getTopLeft(find.byKey(const ValueKey('claim_perfect'))).dy;
      expect(first, lessThan(second));
      await tester.tap(find.byKey(const ValueKey('claim_combo5')));
      await tester.pump();
      expect(ids().first, 'perfect', reason: '領完的連擊高手移到下面');
      expect(ids().sublist(ids().length - 2), ['first_clear', 'combo5'], reason: '已領取的照原本順序排在最後');
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('首頁：夜市走透透先進選擇夜市再開始，並顯示總星數和金幣', (tester) async {
      await pumpHome(tester, saved: {'unlocked': 2, 'coins': 123, 'stars_0': 3});
      expect(find.bySemanticsLabel('夜市翻牌'), findsOneWidget, reason: '圓章招牌整塊報讀成「夜市翻牌」');
      expect(find.text('3 / 54'), findsOneWidget);
      expect(findCoinText('🪙 123'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('coins')), matching: find.byType(CoinIcon)), findsOneWidget,
          reason: '金幣數用畫出來的金幣圖示');
      final rich = tester
          .widget<RichText>(find.descendant(of: find.byKey(const ValueKey('coins')), matching: find.byType(RichText)));
      expect(rich.text.toPlainText(), isNot(contains('🪙')), reason: '不再顯示 🪙 表情符號');

      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      expect(find.text('第 2 攤'), findsOneWidget, reason: '夜市街的翻牌攤寫出走透透目前到哪一攤');
      await tapAndSettle(tester, find.byKey(const ValueKey('start')));
      expect(find.text('選擇夜市'), findsOneWidget, reason: '先進選擇夜市，不會直接開始');
      expect(find.text('夜'), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('level_1')));
      expect(find.text('城隍廟夜市'), findsOneWidget);
      expect(find.text('夜'), findsNWidgets(levels[1].pairs * 2));
    });

    testWidgets('首頁在小螢幕上不跑版，招牌卡片也放得下', (tester) async {
      for (final size in const [Size(640, 1136), Size(750, 1334), Size(1170, 2532)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = size.width > 1000 ? 3 : 2;
        await pumpHome(tester);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '$size');
        expect(find.text('珍珠奶茶'), findsOneWidget, reason: '$size 招牌卡片要顯示');
      }
      tester.view.reset();
    });

    testWidgets('首頁金幣旁的排行榜按鈕：有排行榜才顯示，點了打開全部排行榜', (tester) async {
      await pumpHome(tester);
      expect(find.byKey(const ValueKey('home_leaderboard')), findsNothing, reason: 'Android 沒有排行榜，不留空位');

      final board = FakeLeaderboardService();
      await pumpHome(tester, leaderboards: board);
      await tester.tap(find.byKey(const ValueKey('home_leaderboard')));
      await tester.pump();
      expect(board.shownAll, 1);
      final coins = tester.getRect(find.byKey(const ValueKey('top_up')));
      final button = tester.getRect(find.byKey(const ValueKey('home_leaderboard')));
      expect(button.right, lessThanOrEqualTo(coins.left), reason: '放在金幣左邊');
      expect(button.center.dy, closeTo(coins.center.dy, 2), reason: '和金幣同一列');
    });

    testWidgets('首頁有排行榜按鈕時，最小螢幕、金幣很多也不跑版', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      await pumpHome(tester,
          saved: {'coins': 9999999, 'unlocked': 18, for (var i = 0; i < 18; i++) 'stars_$i': 3},
          leaderboards: FakeLeaderboardService());
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('home_leaderboard')), findsOneWidget);
      tester.view.reset();
    });

    testWidgets('首頁沒有選擇夜市的格子，6 格排成兩列三格', (tester) async {
      await pumpHome(tester);
      expect(find.byKey(const ValueKey('levels')), findsNothing);
      const keys = ['shop', 'daily', 'achievements', 'guide', 'howto', 'settings'];
      final rects = [for (final k in keys) tester.getRect(find.byKey(ValueKey(k)))];
      for (var i = 0; i < 3; i++) {
        expect(rects[i].top, rects[0].top, reason: '第一列：${keys[i]}');
        expect(rects[i + 3].top, rects[3].top, reason: '第二列：${keys[i + 3]}');
        expect(rects[i + 3].width, closeTo(rects[i].width, 0.5), reason: '兩列格子一樣寬');
      }
      expect(rects[3].top, greaterThan(rects[0].bottom));
    });

    testWidgets('玩法說明：先看圖，點「看詳細規則」才展開文字，數值跟遊戲規則一致', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('howto')));
      expect(find.text('玩法說明'), findsOneWidget);
      for (final key in ['howto_basic', 'howto_tour', 'howto_endless']) {
        expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
      }
      // 預設只有圖解和短短一行字
      expect(find.text('一樣就配對'), findsOneWidget);
      expect(find.byType(StarTimeBar), findsOneWidget, reason: '走透透用時間條說明星星');
      expect(find.textContaining('金幣是分數 ÷ 200'), findsNothing, reason: '詳細規則預設收起來');

      Future<void> more(String key) async {
        final button = find.byKey(ValueKey('${key}_more'));
        await tester.scrollUntilVisible(button, 200);
        await tester.ensureVisible(button);
        await settle(tester);
        await tapAndSettle(tester, button);
      }

      await more('howto_basic');
      expect(find.text('每一局開始時，所有卡牌會先翻開 $previewMemorizeSeconds 秒讓你記住位置，倒數結束蓋回去後才開始計時。'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('howto_basic_more')));
      expect(find.textContaining('每一局開始時'), findsNothing, reason: '再點一次收起來');

      await more('howto_endless');
      expect(find.textContaining('每組得分 100 × 連擊（最高 ×5）'), findsOneWidget);
      expect(find.textContaining('金幣是分數 ÷ 200'), findsOneWidget);
      expect(find.textContaining('連續翻錯 2 次，老闆會偷偷亮出一組對子'), findsOneWidget);

      await more('howto_items');
      for (final type in ItemType.values) {
        await tester.scrollUntilVisible(find.text('${type.emoji} ${type.label}：${type.description}'), 100);
      }
      await more('howto_gear');
      await tester.scrollUntilVisible(find.textContaining('每升一級，每局時間 +2 秒'), 100);
      for (final gear in GearType.values) {
        await tester.scrollUntilVisible(find.textContaining('${gear.emoji} ${gear.label}'), 100);
      }
      await tester.scrollUntilVisible(find.byKey(const ValueKey('howto_more')), 300);
      expect(tester.takeException(), isNull);
    });

    testWidgets('玩法說明在小螢幕上不會跑版', (tester) async {
      await pumpHome(tester);
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      await tapAndSettle(tester, find.byKey(const ValueKey('howto')));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('howto_more')), 300);
      expect(tester.takeException(), isNull);
    });

    testWidgets('遊戲中按返回會先確認；選繼續玩就留下，選離開就回選擇夜市', (tester) async {
      await pumpHome(tester);
      await openMode(tester, 'start');
      await tapAndSettle(tester, find.byKey(const ValueKey('level_0')));

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(find.text('離開這一攤？'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3)); // 確認視窗開著時不倒數
      await tapAndSettle(tester, find.text('繼續玩'));
      expect(find.text('南機場夜市'), findsOneWidget);
      final time = int.parse(tester.widget<Text>(find.byKey(const ValueKey('time'))).data!);
      expect(time, greaterThanOrEqualTo(levels[0].seconds - 2), reason: '確認視窗開著時不倒數');

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_leave')));
      expect(find.text('選擇夜市'), findsOneWidget);
    });

    testWidgets('選擇夜市：上鎖的會提示，過關後回列表星數和解鎖會更新', (tester) async {
      await pumpHome(tester);
      await openMode(tester, 'start');
      expect(find.text('選擇夜市'), findsOneWidget);
      expect(find.text('南機場夜市・台北'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('level_1')));
      await tester.pump();
      expect(find.text('先通過「南機場夜市」才能解鎖'), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const ValueKey('level_0')));
      await solveOnScreen(tester, 0, levelSet: levels); // 從首頁進來的是正式關卡
      await tapAndSettle(tester, find.byKey(const ValueKey('dialog_close')));
      expect(find.text('選擇夜市'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('level_stars_0'))).data, '★★★');

      await tapAndSettle(tester, find.byKey(const ValueKey('level_1')));
      expect(find.text('城隍廟夜市'), findsOneWidget);
    });

    testWidgets('商店：卡背金幣不夠會提示，買了就換上，成就卡背不能買', (tester) async {
      final start = skinById('fortune').price + 100; // 買得起招財金，買不起夜空藍
      // 新手禮包推薦另外測，這裡先當作跳過了
      await pumpHome(tester, saved: {'coins': start, 'starter_offer_shown': true});
      await tapAndSettle(tester, find.byKey(const ValueKey('shop')));
      expect(find.text('夜市商店'), findsOneWidget);
      expect(find.text('卡背'), findsNothing, reason: '卡背在記憶翻牌攤裡');
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_cards_stall')));
      await tapAndSettle(tester, find.text('卡背'));

      // 卡背越來越多，夜空藍可能要往下捲才看得到
      await tester.scrollUntilVisible(find.byKey(const ValueKey('skin_starry')), 200,
          scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(find.byKey(const ValueKey('skin_starry')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('skin_starry'))); // 不夠
      await tester.pump();
      expect(findCoinText('金幣不夠，還差 🪙 ${skinById('starry').price - start}'), findsOneWidget);
      expect(store.coins, start);

      await tester.scrollUntilVisible(find.byKey(const ValueKey('skin_fortune')), -200,
          scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(find.byKey(const ValueKey('skin_fortune')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('skin_fortune')));
      await tester.pump();
      expect(store.coins, 100);
      expect(store.equippedSkin, 'fortune');
      expect(sounds.played.last, Sfx.coin);

      await tester.pageBack();
      await settle(tester);
      expect(find.text('夜市商店'), findsOneWidget);
      expect(findCoinText('🪙 100'), findsOneWidget, reason: '回到商店金幣有更新');
      await tester.pageBack();
      await settle(tester);
      expect(findCoinText('🪙 100'), findsOneWidget);
    });

    testWidgets('商店卡背頁：上面寫收藏加成，每張卡背寫裝備效果；買了新卡背收藏加成跟著加', (tester) async {
      await pumpHome(tester, saved: {'coins': skinById('fortune').price, 'starter_offer_shown': true});
      await tapAndSettle(tester, find.byKey(const ValueKey('shop')));
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_cards_stall')));
      await tapAndSettle(tester, find.text('卡背'));
      expect(find.text('收藏加成：擁有 1 款卡背，玩出來的金幣 +0%'), findsOneWidget);
      expect(find.text('每多 1 款 +1%，最多 +20%；裝備中的卡背效果另外加'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('skin_perk_fortune'))).data, '走透透 +5%');
      expect(find.byKey(const ValueKey('skin_perk_lantern')), findsNothing, reason: '預設卡背沒有加成');

      await tester.tap(find.byKey(const ValueKey('skin_fortune')));
      await tester.pump();
      expect(store.equippedSkin, 'fortune');
      expect(find.text('收藏加成：擁有 2 款卡背，玩出來的金幣 +1%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('商店：買道具、升級裝備', (tester) async {
      final hat = GearType.hat.costs;
      final start = ItemType.hourglass.price + hat[0] + 100;
      // 新手禮包推薦另外測，這裡先當作跳過了
      await pumpHome(tester, saved: {'coins': start, 'starter_offer_shown': true});
      await tapAndSettle(tester, find.byKey(const ValueKey('shop')));
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_cards_stall')));

      await tester.tap(find.byKey(const ValueKey('buy_hourglass')));
      await tester.pump();
      expect(store.itemCount(ItemType.hourglass), 1);
      expect(store.coins, start - ItemType.hourglass.price);
      expect(find.text('沙漏（持有 1）'), findsOneWidget);

      await tapAndSettle(tester, find.text('裝備'));
      await tester.tap(find.byKey(const ValueKey('upgrade_hat')));
      await tester.pump();
      expect(store.gearLevel(GearType.hat), 1);
      expect(store.coins, 100);

      await tester.tap(find.byKey(const ValueKey('upgrade_hat'))); // 第二級不夠
      await tester.pump();
      expect(findCoinText('金幣不夠，還差 🪙 ${hat[1] - 100}'), findsOneWidget);
    });

    testWidgets('有排行榜（iPhone）：成就木板叫排行榜，點進去先看排行榜，成就在分頁裡', (tester) async {
      final board = FakeLeaderboardService();
      await pumpHome(tester,
          saved: {'clears': 1, 'endless_best_score': 24000, 'fish_best_score': 76, 'stall_income_total': 3200},
          leaderboards: board);
      expect(find.text('成就'), findsNothing);
      expect(find.byKey(const ValueKey('achievements_dot')), findsOneWidget, reason: '紅點照樣在木板上');
      await tapAndSettle(tester, find.byKey(const ValueKey('achievements')));
      expect(find.text('排行榜'), findsWidgets);
      expect(findCoinText('我的最佳：24000'), findsOneWidget);
      expect(findCoinText('我的最佳：76'), findsOneWidget);
      expect(findCoinText('我的累計：🪙 3200'), findsOneWidget);
      expect(findCoinText('還沒有紀錄'), findsOneWidget, reason: '今天的每日挑戰還沒玩');
      expect(find.byKey(const ValueKey('claim_first_clear')), findsNothing, reason: '預設不是成就分頁');

      await tapAndSettle(tester, find.byKey(const ValueKey('board_goldfish')));
      await tapAndSettle(tester, find.byKey(const ValueKey('board_stallIncome')));
      expect(board.shown, [Leaderboard.goldfish, Leaderboard.stallIncome]);
      await tapAndSettle(tester, find.byKey(const ValueKey('board_all')));
      expect(board.shownAll, 1);

      expect(find.byKey(const ValueKey('tab_achievements_dot')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('tab_achievements')));
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('claim_first_clear')));
      expect(store.coins, 50);
      expect(find.byKey(const ValueKey('tab_achievements_dot')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('沒有排行榜（Android）：木板維持「成就」，點進去直接是成就', (tester) async {
      await pumpHome(tester, saved: {'clears': 1});
      expect(find.text('成就'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('achievements')));
      expect(find.byKey(const ValueKey('tab_leaderboards')), findsNothing);
      expect(find.byKey(const ValueKey('claim_first_clear')), findsOneWidget);
    });

    testWidgets('成就：達成會顯示紅點，領取後拿到金幣', (tester) async {
      await pumpHome(tester, saved: {'clears': 1});
      expect(find.byKey(const ValueKey('achievements_dot')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('achievements')));
      await tapAndSettle(tester, find.byKey(const ValueKey('claim_first_clear')));
      expect(store.coins, 50);
      expect(find.byKey(const ValueKey('claim_first_clear')), findsNothing);
      // 領完移到最下面
      await tester.scrollUntilVisible(find.text('已領取'), 300);
      expect(find.text('已領取'), findsOneWidget);
      await tester.pageBack();
      await settle(tester);
      expect(find.byKey(const ValueKey('achievements_dot')), findsNothing);
    });

    testWidgets('每日任務：簽到領金幣，今天不能再簽', (tester) async {
      await pumpHome(tester);
      expect(find.byKey(const ValueKey('daily_dot')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('daily')));
      await tapAndSettle(tester, find.byKey(const ValueKey('check_in')));
      expect(store.coins, 20);
      expect(find.text('今天已經簽到了'), findsOneWidget);
    });

    testWidgets('首頁點星星：用圖說明星星怎麼拿、集滿有什麼獎勵', (tester) async {
      await pumpHome(tester, saved: {'stars_0': 3, 'stars_1': 2});
      await tapAndSettle(tester, find.byKey(const ValueKey('stars_chip')));
      expect(find.byKey(const ValueKey('stars_info')), findsOneWidget);
      expect(find.text('⭐ 星星 5 / 54'), findsOneWidget);
      expect(find.byType(StarTimeBar), findsOneWidget, reason: '用時間條說明怎麼拿星星');
      expect(find.text('時間剩越多，星星越多'), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('stars_info_three'))).data, '1 / 18', reason: '三星的攤位');
      expect(find.descendant(of: find.byKey(const ValueKey('stars_reward_10')), matching: find.byType(CoinText)), findsOneWidget,
          reason: '5 顆還沒到 10 顆：節點是金幣');
      expect(find.descendant(of: find.byKey(const ValueKey('stars_reward_all')), matching: find.byType(CardBack)), findsOneWidget,
          reason: '全部集滿送卡背');
      await tapAndSettle(tester, find.byKey(const ValueKey('stars_info_ok')));
      expect(find.byKey(const ValueKey('stars_info')), findsNothing);
      // 拿到 10 顆：金幣節點變成打勾
      await store.recordStars(2, 3);
      await store.recordStars(3, 3);
      await tapAndSettle(tester, find.byKey(const ValueKey('stars_chip')));
      expect(find.descendant(of: find.byKey(const ValueKey('stars_reward_10')), matching: find.byIcon(Icons.check_rounded)),
          findsOneWidget);
    });

    testWidgets('小吃圖鑑：未收錄顯示問號，收錄的可以看介紹', (tester) async {
      await pumpHome(tester, saved: {
        'foods': ['雞排'],
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('guide')));
      expect(find.text('小吃圖鑑 1 / 30'), findsOneWidget);
      expect(find.text('尚未收錄'), findsWidgets);

      await tapAndSettle(tester, find.byKey(const ValueKey('food_0')));
      expect(find.textContaining('撒上胡椒鹽'), findsOneWidget);
      final art = find.byKey(const ValueKey('entry_art'));
      expect(tester.getSize(find.descendant(of: art, matching: find.byType(Image))).width, greaterThanOrEqualTo(160),
          reason: '介紹視窗裡是大圖');

      // 點大圖：全螢幕看，可以兩指放大，點一下關掉
      await tapAndSettle(tester, art);
      final full = find.byKey(const ValueKey('entry_art_full'));
      expect(find.descendant(of: full, matching: find.byType(InteractiveViewer)), findsOneWidget);
      expect(tester.getSize(find.descendant(of: full, matching: find.byType(Image))).width, greaterThan(300));
      await tapAndSettle(tester, full);
      expect(full, findsNothing);
      expect(find.textContaining('撒上胡椒鹽'), findsOneWidget, reason: '回到介紹視窗');
    });

    testWidgets('小吃圖鑑：稀有、季節限定有標籤；每收集 5 種可以領獎勵，首頁有紅點', (tester) async {
      await pumpHome(tester, saved: {
        'foods': [for (final f in allFoods.take(10)) f.id],
      });
      expect(store.hasClaimableFoodMilestone, isTrue);
      final guide = find.byKey(const ValueKey('guide'));
      expect(find.byKey(const ValueKey('guide_dot')), findsOneWidget, reason: '首頁圖鑑有紅點');
      await tapAndSettle(tester, guide);
      expect(find.text('收集獎勵 10/30'), findsOneWidget);
      expect(find.byKey(const ValueKey('food_milestone_dot_5')), findsOneWidget);
      expect(find.byKey(const ValueKey('food_milestone_dot_10')), findsOneWidget);
      expect(find.byKey(const ValueKey('food_milestone_dot_15')), findsNothing);

      final coins = store.coins;
      await tapAndSettle(tester, find.byKey(const ValueKey('food_milestone_5')));
      expect(store.coins, coins + 50);
      expect(find.byKey(const ValueKey('food_milestone_dot_5')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('food_milestone_10')));
      expect(store.itemCount(ItemType.magnifier), 1, reason: '10 種送放大鏡');
      expect(store.hasClaimableFoodMilestone, isFalse);
      await tapAndSettle(tester, find.byKey(const ValueKey('food_milestone_10')));
      expect(store.itemCount(ItemType.magnifier), 1, reason: '領過不能再領');

      // 稀有和季節限定的小吃還沒收錄：顯示標籤和出現期間
      await tester.scrollUntilVisible(find.byKey(const ValueKey('food_29')), 200,
          scrollable: find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first);
      expect(find.text('稀有'), findsWidgets);
      expect(find.text('季節'), findsWidgets);
      expect(find.text('9/1～10/15'), findsOneWidget, reason: '月餅：中秋前後');
    });

    testWidgets('圖鑑分頁：金魚撈到過的收錄、金幣依累計賺過的金幣（不含儲值）解鎖收藏', (tester) async {
      await pumpHome(tester, saved: {
        'foods': ['雞排'],
        'coins': 6000,
        'fish_caught_red': 3,
        'fish_caught_gold': 1,
      });
      expect(store.coinsEarned, 6000, reason: '舊存檔沒有累計：從持有的金幣算起');
      await store.addCoins(1000, source: CoinSource.coinPack);
      expect(store.coinsEarned, 6000, reason: '儲值買的不算');
      await store.addCoins(500, source: CoinSource.goldfish);
      expect(store.coinsEarned, 6500);

      expect(find.descendant(of: find.byKey(const ValueKey('guide')), matching: find.text('圖鑑收集')), findsOneWidget,
          reason: '首頁入口叫圖鑑收集');
      await tapAndSettle(tester, find.byKey(const ValueKey('guide')));
      expect(find.text('小吃圖鑑 1 / 30'), findsOneWidget, reason: '預設是小吃分頁');

      await tapAndSettle(tester, find.byKey(const ValueKey('guide_tab_fish')));
      expect(find.text('金魚圖鑑 2 / 11'), findsOneWidget);
      expect(find.text('撈到 3 隻'), findsOneWidget);
      expect(find.text('尚未撈到'), findsNWidgets(3), reason: '花金魚、黑金魚、小銀魚還沒撈到');
      expect(find.text('攤位 Lv.2 出現'), findsOneWidget, reason: '大肚魚要撈金魚攤 Lv.2 才會出現');
      await tapAndSettle(tester, find.byKey(const ValueKey('guide_fish_black')));
      expect(find.byType(AlertDialog), findsNothing, reason: '沒撈到的點不開');
      await tapAndSettle(tester, find.byKey(const ValueKey('guide_fish_red')));
      expect(find.textContaining('新手最好撈'), findsOneWidget);
      expect(findCoinText('撈到 3 隻・每隻 🪙 4'), findsOneWidget);
      await tapAndSettle(tester, find.text('關閉'));

      await tapAndSettle(tester, find.byKey(const ValueKey('guide_tab_coins')));
      expect(find.text('金幣收藏 2 / 6'), findsOneWidget, reason: '6,500 解鎖 1,000 和 5,000 兩樣');
      expect(findCoinText('累計賺過 🪙 6,500'), findsOneWidget);
      expect(findCoinText('累計 🪙 20,000'), findsOneWidget, reason: '還沒解鎖的顯示門檻');
      await tapAndSettle(tester, find.byKey(const ValueKey('guide_coin_silver')));
      expect(find.text('銀幣塔'), findsWidgets);
      expect(findCoinText('累計賺到 🪙 5,000 解鎖'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('設定：音樂和音效開關會存檔', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('settings')));

      await tester.tap(find.byKey(const ValueKey('music_switch')));
      await tester.pump();
      expect(store.musicOn, isFalse);
      expect(sounds.musicOn, isFalse);

      await tester.tap(find.byKey(const ValueKey('sfx_switch')));
      await tester.pump();
      expect(store.muted, isTrue);
      expect(sounds.muted, isTrue);
    });

    /// 記錄觸發過的震動。
    List<Object?> recordHaptics(WidgetTester tester) {
      final log = <Object?>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') log.add(call.arguments);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
      return log;
    }

    const medium = 'HapticFeedbackType.mediumImpact';
    const heavy = 'HapticFeedbackType.heavyImpact';

    testWidgets('震動：走透透每配對一組震一下，過關那組比較強；翻錯不震', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpGame(tester);
      await solveOnScreen(tester, 0);
      expect(haptics.length, testLevels[0].pairs);
      expect(haptics.first, testLevels[0].pairs == 1 ? heavy : medium);
      expect(haptics.last, heavy);
    });

    testWidgets('震動：大胃王配對成功會震，翻錯不震', (tester) async {
      final haptics = recordHaptics(tester);
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
      ));
      await eatEndlessPair(tester);
      expect(haptics, [medium]);
      final before = sounds.played.where((s) => s == Sfx.match || s == Sfx.combo).length;
      await missEndlessPair(tester);
      final after = sounds.played.where((s) => s == Sfx.match || s == Sfx.combo).length;
      expect(sounds.played, contains(Sfx.miss));
      expect(haptics.length, 1 + after - before, reason: '只有配對成功才震');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('震動：設定可以關掉，會存檔，重置進度也保留', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('settings')));
      final toggle = find.byKey(const ValueKey('haptics_switch'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pump();
      expect(store.hapticsOn, isFalse);
      expect(haptics, isEmpty);
      await tester.tap(toggle);
      await tester.pump();
      expect(store.hapticsOn, isTrue);
      expect(haptics, [medium], reason: '打開時震一下');
      await store.setHapticsOn(false);
      await store.resetProgress();
      expect(store.hapticsOn, isFalse);
    });

    testWidgets('震動：設定關掉後，配對不震', (tester) async {
      final haptics = recordHaptics(tester);
      await pumpGame(tester, saved: {'haptics_on': false});
      await solveOnScreen(tester, 0);
      expect(haptics, isEmpty);
    });

    testWidgets('設定：重置進度要先確認，取消就不會清掉', (tester) async {
      await pumpHome(tester, saved: {'coins': 500, 'unlocked': 3});
      await tapAndSettle(tester, find.byKey(const ValueKey('settings')));

      await tester.scrollUntilVisible(find.byKey(const ValueKey('reset')), 100);
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('reset')));
      await tapAndSettle(tester, find.text('取消'));
      expect(store.coins, 500);

      await tapAndSettle(tester, find.byKey(const ValueKey('reset')));
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_reset')));
      expect(store.coins, 0);
      expect(store.unlocked, 1);
      expect(find.text('已重置遊戲進度'), findsOneWidget);

      await tester.pageBack();
      await settle(tester);
      expect(find.text('0 / 54'), findsOneWidget);
      expect(findCoinText('🪙 0'), findsOneWidget);
    });

    testWidgets('選擇夜市：打開時在最上面，18 攤可以捲動', (tester) async {
      await pumpHome(tester, saved: {'unlocked': 15});
      await openMode(tester, 'start');
      expect(find.text('南機場夜市・台北'), findsOneWidget, reason: '從第 1 攤開始，不會跳到中間');
      expect(find.text('六合夜市・高雄'), findsNothing);
      await tester.scrollUntilVisible(find.text('六合夜市・高雄'), 300);
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('level_14')));
      expect(find.text('六合夜市'), findsOneWidget);
    });

    testWidgets('最後一攤士林夜市過關，顯示逛完所有夜市', (tester) async {
      await pumpGame(tester, saved: {'unlocked': 18}, level: 17);
      expect(find.text('士林夜市'), findsOneWidget);
      await solveOnScreen(tester, 17);
      expect(find.text('恭喜逛完所有夜市！'), findsOneWidget);
      // 有金幣：小字是領金幣回到夜市列表（沒有下一攤）
      expect(find.byWidgetPredicate((w) => w is CoinText && w.text.startsWith('領 🪙') && w.text.endsWith('回到夜市列表')),
          findsOneWidget);
      expect(find.text('再玩一次'), findsNothing);
    });

    testWidgets('小螢幕（iPhone SE）：首頁和 24 張牌的關卡都不會跑版', (tester) async {
      await pumpHome(tester);
      tester.view.physicalSize = const Size(750, 1334);
      tester.view.devicePixelRatio = 2;
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await pumpGame(tester, level: 5);
      tester.view.physicalSize = const Size(750, 1334);
      tester.view.devicePixelRatio = 2;
      await tester.pump();
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 24; i++) {
        final rect = tester.getRect(find.byKey(ValueKey('card_$i')));
        expect(rect.bottom, lessThan(667));
        expect(rect.width, greaterThan(36), reason: '卡片太小不好點');
      }
    });
  });

  group('開場動畫', () {
    /// 開場動畫，播完後進首頁。images 給空的，測試環境不讀圖片檔。
    Future<void> pumpSplash(WidgetTester tester, {Future<void>? loading}) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: SplashScreen(
          loading: loading,
          images: const [],
          next: (_) => HomeScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
        ),
      ));
    }

    /// 載入完成後還有「開市囉！」停留一秒和淡入，等這段跑完。
    Future<void> finishTransition(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 1050));
      await tester.pump(const Duration(milliseconds: 700));
    }

    testWidgets('載入很快時，動畫播完才進首頁', (tester) async {
      await pumpSplash(tester, loading: Future.value());
      expect(find.bySemanticsLabel('夜市翻牌'), findsOneWidget, reason: '圓章招牌整塊報讀成「夜市翻牌」');
      await tester.pump(const Duration(milliseconds: 2000));
      expect(find.byKey(const ValueKey('play')), findsNothing, reason: '動畫還沒播完');
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('開市囉！'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('開市囉！'), findsOneWidget, reason: '要停留約一秒');
      expect(find.byKey(const ValueKey('play')), findsNothing);
      await finishTransition(tester);
      expect(find.byKey(const ValueKey('play')), findsOneWidget);
      expect(find.byKey(const ValueKey('splash')), findsNothing);
    });

    testWidgets('載入比動畫慢時，停在準備中直到載入完成', (tester) async {
      final loading = Completer<void>();
      await pumpSplash(tester, loading: loading.future);
      await tester.pump(const Duration(milliseconds: 4000));
      expect(find.textContaining('攤位準備中'), findsOneWidget);
      expect(find.byKey(const ValueKey('play')), findsNothing);
      loading.complete();
      await tester.pump();
      await finishTransition(tester);
      expect(find.byKey(const ValueKey('play')), findsOneWidget);
    });

    testWidgets('載入卡住時，最多等 6 秒就進首頁', (tester) async {
      await pumpSplash(tester, loading: Completer<void>().future);
      await tester.pump(const Duration(milliseconds: 5900));
      expect(find.byKey(const ValueKey('play')), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      await finishTransition(tester);
      expect(find.byKey(const ValueKey('play')), findsOneWidget);
    });

    testWidgets('載入失敗也照樣進首頁', (tester) async {
      final loading = Completer<void>();
      await pumpSplash(tester, loading: loading.future);
      loading.completeError(Exception('音效壞了'));
      await tester.pump(const Duration(milliseconds: 2500));
      await finishTransition(tester);
      expect(find.byKey(const ValueKey('play')), findsOneWidget);
    });

    testWidgets('開啟減少動態效果時直接顯示完整畫面', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: SplashScreen(images: const [], next: (_) => const SizedBox()),
        ),
      ));
      await tester.pump();
      expect(find.bySemanticsLabel('夜市翻牌'), findsOneWidget, reason: '圓章招牌整塊報讀成「夜市翻牌」');
      expect(find.textContaining('攤位準備中'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('小螢幕也不會超出畫面', (tester) async {
      await pumpSplash(tester, loading: Future.value());
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      for (var ms = 0; ms < 2400; ms += 300) {
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: '第 $ms 毫秒');
      }
      await finishTransition(tester);
    });
  });

  group('夜市大胃王', () {
    /// 直接打開夜市大胃王（不翻牌，方便測試）。
    Future<void> pumpEndless(WidgetTester tester, {Map<String, Object> saved = const {}}) async {
      await setUpStore(tester, saved);
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
      ));
    }

    String textOf(WidgetTester tester, String key) => endlessText(tester, key);
    Finder spots() => find
        .byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('spot_'));

    testWidgets('首頁可以進入夜市大胃王：沒有時間那一格，開局只上 2 張，桌子 20 格', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      expect(find.text('還沒挑戰過'), findsOneWidget, reason: '翻牌攤的大胃王還沒有最高分');
      await tapAndSettle(tester, find.byKey(const ValueKey('endless')));
      expect(textOf(tester, 'score'), '0', reason: '大大的分數');
      expect(textOf(tester, 'combo'), '×1 連擊');
      expect(tableOnScreen(tester).length, 2);
      expect(spots(), findsNWidgets(18), reason: '其他 18 格是空位');
      expect(find.byKey(const ValueKey('time')), findsNothing, reason: '沒有時間限制');
      expect(textOf(tester, 'table_count'), '2/20');
      expect(textOf(tester, 'next_serve'), '再翻 5 次上菜');
      expect(textOf(tester, 'endless_progress'), '0', reason: '最上面 👑 最高分');
    });

    testWidgets('開了雞排店：大胃王第一組隨機，配對到雞排才補食材', (tester) async {
      await pumpEndless(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_flavors': ['original'],
        'stall_stock': 0,
      });
      final cutlet = tableOnScreen(tester).values.first.id == 'chicken_cutlet';
      await tapEndlessPair(tester);
      await tester.pump();
      expect(store.stallStock, cutlet ? 2 : 0);
      expect(find.byType(RestockFloat), cutlet ? findsOneWidget : findsNothing);
      await settleEndlessEat(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('牌桌上下有空間時牌拉長填滿（最多 3:2），小螢幕不會因此變小', (tester) async {
      for (final size in const [Size(1179, 2556), Size(750, 1334)]) {
        await pumpEndless(tester);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = size.width > 1000 ? 3 : 2;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final card = tester.getSize(find.byKey(ValueKey('card_${tableOnScreen(tester).keys.first}')));
        expect(card.height / card.width, inInclusiveRange(4 / 3 - 0.01, EndlessScreenState.maxCardAspect + 0.01),
            reason: '$size 比例');
        if (size.width > 1000) expect(card.height / card.width, greaterThan(4 / 3 + 0.05), reason: '大螢幕上下有空間，牌拉長');
        final board = tester.getRect(find.byKey(const ValueKey('board')));
        final message = tester.getRect(find.byKey(const ValueKey('message')));
        if (card.height / card.width < EndlessScreenState.maxCardAspect - 0.01) {
          expect(message.top - board.bottom, lessThan(20), reason: '$size 還沒拉到最長，代表上下已經填滿');
        }
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('全部吃光：+500、煙火，沒有過場，相撞完新的一波 2 組直接上桌', (tester) async {
      await pumpEndless(tester);
      await tapEndlessPair(tester);
      expect(textOf(tester, 'score'), '0', reason: '加分數字還沒飛到，總分還沒變');
      await tester.pump(const Duration(milliseconds: 1550));
      expect(sounds.played.last, Sfx.win);
      expect(tableOnScreen(tester).length, 4, reason: '相撞完就上第 2 波 2 組');
      expect(textOf(tester, 'table_count'), '4/20');
      expect(find.text('全部吃光 +500！繼續吃'), findsOneWidget);
      expect(find.byKey(const ValueKey('preview_hint')), findsNothing, reason: '不顯示提示框');
      // 煙火一發一發在牌桌各處炸開
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(MatchBurst).evaluate().length, greaterThanOrEqualTo(6));
      expect(find.byWidgetPredicate((w) => w is CardWidget && w.key != null && w.isShow).evaluate(), isEmpty,
          reason: '沒有翻牌記憶時直接蓋著');
      await tester.pump(const Duration(seconds: 1));
      expect(textOf(tester, 'score'), '600', reason: '+100 和吃光的 +500 都飛到了');
    });

    testWidgets('加分數字從相撞的地方飛向總分，撞上去才加分，總分像拉霸一樣從個位數開始滾', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester);
      expect(textOf(tester, 'score'), '600');
      final scoreCenter = tester.getCenter(find.byKey(const ValueKey('score')));
      final combo = int.parse(RegExp(r'×(\d+)').firstMatch(textOf(tester, 'combo'))![1]!);
      await tapEndlessPair(tester);
      await tester.pump(const Duration(milliseconds: 1200)); // 相撞，數字冒出來
      final label = find.text('+${100 * combo}');
      expect(label, findsOneWidget);
      final y0 = tester.getCenter(label).dy;
      await tester.pump(const Duration(milliseconds: 400));
      final y1 = tester.getCenter(label).dy;
      expect(y1, lessThan(y0), reason: '往上飛');
      expect((tester.getCenter(label) - scoreCenter).distance,
          lessThan((Offset(0, y0) - scoreCenter).distance.abs() + 400));
      expect(textOf(tester, 'score'), '600', reason: '還沒撞到');
      await tester.pump(const Duration(milliseconds: 300));
      expect(label, findsNothing, reason: '撞到總分就消失');
      expect(textOf(tester, 'score'), '${600 + 100 * combo}');

      // 拉霸：個位數先滾、高位數晚一點才開始滾
      final rolling = find.descendant(of: find.byKey(const ValueKey('score')), matching: find.byType(ClipRect));
      expect(rolling, findsNWidgets('${600 + 100 * combo}'.length), reason: '每一位一格');
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('配對：兩張牌浮起來往中間飛、相撞後才放特效，原本的位置變回空位', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester); // 吃光第 1 波，桌上有 2 組
      final (a, b) = pairOnScreen(tester);
      final startA = tester.getCenter(find.byKey(ValueKey('card_$a')));
      final startB = tester.getCenter(find.byKey(ValueKey('card_$b')));
      final mid = (startA + startB) / 2;
      final points = '+${100 * int.parse(RegExp(r'×(\d+)').firstMatch(textOf(tester, 'combo'))![1]!)}';
      await tester.tap(find.byKey(ValueKey('card_$a')));
      await tester.tap(find.byKey(ValueKey('card_$b')));
      await tester.pump();

      final fly = find.byKey(const ValueKey('merge_fly'));
      final flying = find.descendant(
          of: fly,
          matching: find.byWidgetPredicate(
              (w) => w.key == const ValueKey('merge_card_0') || w.key == const ValueKey('merge_card_1')));
      double gap() => (tester.getCenter(flying.at(0)) - tester.getCenter(flying.at(1))).distance;

      expect(fly, findsOneWidget);
      expect(flying, findsNWidgets(2));
      expect(find.byKey(ValueKey('spot_$a')), findsOneWidget, reason: '原本的格子變空位，不會同時畫兩張');
      final startGap = gap();

      await tester.pump(const Duration(milliseconds: 50));
      expect(find.descendant(of: fly, matching: find.byType(CardBack)), findsOneWidget, reason: '剛翻的那張正在翻開');

      await tester.pump(const Duration(milliseconds: 450)); // 500ms：定格中
      expect(find.descendant(of: fly, matching: find.byType(CardBack)), findsNothing, reason: '已經翻開');
      expect(tester.getCenter(flying.at(0)).dy, lessThan(startA.dy), reason: '浮起來');
      expect(gap(), closeTo(startGap, 1), reason: '定格：還沒吸過去');
      expect(find.text(points), findsNothing);

      await tester.pump(const Duration(milliseconds: 500)); // 1000ms
      expect(gap(), lessThan(startGap * 0.5));
      expect(
          find.descendant(of: fly, matching: find.byType(Transform)).evaluate().every((e) {
            final m = (e.widget as Transform).transform;
            return m.entry(0, 1).abs() < 1e-9 && m.entry(1, 0).abs() < 1e-9;
          }),
          isTrue,
          reason: '飛行中沒有旋轉');

      await tester.pump(const Duration(milliseconds: 80)); // 1080ms：相撞
      expect(gap(), lessThan(1), reason: '兩張重疊');
      expect((tester.getCenter(flying.at(0)) - mid).distance, lessThan(14));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(points), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 130));
      await tester.pump();
      expect(fly, findsNothing);
      expect(find.byKey(ValueKey('spot_$a')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1200));
    });

    testWidgets('減少動態效果時不飛不撞，配對的牌直接消失；吃光照樣上下一波', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
        ),
      ));
      final (a, _) = pairOnScreen(tester);
      await tapEndlessPair(tester);
      expect(find.byKey(const ValueKey('merge_fly')), findsNothing);
      expect(find.byKey(ValueKey('spot_$a')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(tableOnScreen(tester).length, 4);
      expect(find.byKey(const ValueKey('merge_fly')), findsNothing);
    });

    testWidgets('翻錯：提示再錯幾次老闆就加菜，第 3 次加一組蓋著的菜', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester);
      await missEndlessPair(tester);
      expect(find.textContaining('翻錯了！再錯 2 次老闆就加菜'), findsOneWidget);
      expect(tableOnScreen(tester).length, 4, reason: '還沒加菜');
      expect(textOf(tester, 'combo'), '×1 連擊');
      await missEndlessPair(tester); // 連錯 2 次，訊息會換成老闆提示
      expect(tableOnScreen(tester).length, 4, reason: '翻錯 2 次還不加菜');
      await missEndlessPair(tester);
      expect(find.textContaining('翻錯 3 次，老闆加菜！'), findsOneWidget);
      final count = tableOnScreen(tester).length;
      expect(count, greaterThanOrEqualTo(6), reason: '4 張 + 老闆加的一組');
      expect(textOf(tester, 'table_count'), '$count/20');
      expect(find.byWidgetPredicate((w) => w is CardWidget && w.key != null && w.isShow).evaluate(), isEmpty,
          reason: '新菜是蓋著的，翻錯的牌也蓋回去了');
    });

    testWidgets('翻錯時點第三張不用等：錯的兩張馬上蓋回、照算翻錯，第三張翻開', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester);
      final (a, b) = mismatchOnScreen(tester)!;
      final c = tableOnScreen(tester).keys.firstWhere((i) => i != a && i != b);
      await tester.tap(find.byKey(ValueKey('card_$a')));
      await tester.tap(find.byKey(ValueKey('card_$b')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(ValueKey('card_$c')));
      await tester.pump();
      await tester.pump(cardFlipDuration);
      expect(find.textContaining('翻錯了！再錯 2 次老闆就加菜'), findsOneWidget);
      final open = [
        for (final e in tester.widgetList<CardWidget>(find.byType(CardWidget)))
          if (e.key is ValueKey<String> && (e.key as ValueKey<String>).value.startsWith('card_') && e.isShow)
            (e.key as ValueKey<String>).value
      ];
      expect(open, ['card_$c']);
    });

    testWidgets('上菜：每翻幾次老闆就上一組，「再翻 N 次上菜」和桌面張數跟著變', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester);
      final serves = <String>[textOf(tester, 'next_serve')];
      for (var i = 0; i < 6; i++) {
        await eatEndlessPair(tester);
        serves.add(textOf(tester, 'next_serve'));
        expect(textOf(tester, 'table_count'), '${tableOnScreen(tester).length}/20');
      }
      expect(serves.toSet().length, greaterThan(1), reason: '倒數會變');
      expect(serves.every((s) => RegExp(r'^再翻 [1-5] 次上菜$').hasMatch(s)), isTrue, reason: '$serves');
    });

    testWidgets('連錯兩次：老闆亮出一組對子，過一下再蓋回去', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester);
      await missEndlessPair(tester);
      final (a, b) = mismatchOnScreen(tester)!;
      await tester.tap(find.byKey(ValueKey('card_$a')));
      await tester.tap(find.byKey(ValueKey('card_$b')));
      await tester.pump();
      await tester.pump(mismatchHideDelay + const Duration(milliseconds: 50));
      expect(find.text('老闆偷偷告訴你：這兩張是一對！'), findsOneWidget);
      final shown = [
        for (final e in find.byWidgetPredicate((w) => w is CardWidget && w.key != null && w.isShow).evaluate())
          e.widget as CardWidget
      ];
      expect(shown.length, 2);
      expect(shown[0].food, shown[1].food, reason: '亮出來的是一對');
      await tester.pump(EndlessScreenState.bossHintDuration + const Duration(milliseconds: 100));
      expect(find.byWidgetPredicate((w) => w is CardWidget && w.key != null && w.isShow).evaluate(), isEmpty,
          reason: '提示結束蓋回去');
    });

    testWidgets('大胃王時間：連續配對 5 組開始，接下來分數 ×2，連擊格發光', (tester) async {
      await pumpEndless(tester);
      for (var i = 0; i < 4; i++) {
        await eatEndlessPair(tester);
      }
      await tapEndlessPair(tester); // 第 5 組
      expect(find.text('大胃王時間！接下來 5 組分數 ×2'), findsOneWidget);
      await settleEndlessEat(tester);
      expect(textOf(tester, 'combo'), contains('大胃王時間 ×2'));
      expect(textOf(tester, 'combo'), contains('剩 5 組'));
      final combo = int.parse(RegExp(r'(\d+) 連擊').firstMatch(textOf(tester, 'combo'))![1]!);
      final before = int.parse(textOf(tester, 'score'));
      await tapEndlessPair(tester); // 第 6 組：分數加倍
      expect(find.textContaining('大胃王時間 $combo 連擊 +${100 * combo * 2}'), findsOneWidget);
      await settleEndlessEat(tester);
      final gained = int.parse(textOf(tester, 'score')) - before;
      expect(gained == 100 * combo * 2 || gained > 100 * combo * 2, isTrue, reason: '加倍（吃光的話再加獎勵）');
      expect(textOf(tester, 'combo'), contains('剩 4 組'));
    });

    testWidgets('桌子塞滿：先停一下看滿桌，再跳出結算；最高分和金幣馬上存好，按 X 確認離開不會再發一次', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester); // 600 分
      await fillEndlessTable(tester, showDialog: false);
      expect(textOf(tester, 'table_count'), '20/20');
      expect(find.text('新紀錄！吃飽收攤'), findsNothing, reason: '先停一下讓玩家看到滿桌');
      await tester.pump(EndlessScreenState.fullPause);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('新紀錄！吃飽收攤'), findsOneWidget);
      expect(find.text('吃了 1 組，最高 1 連擊'), findsOneWidget);
      expect(find.text('全部吃光 1 次'), findsOneWidget);
      expect(find.text('總分 600'), findsOneWidget);
      expect(find.text('刷新最高分！（原本 0）'), findsOneWidget);
      expect(findCoinText('獲得 🪙 3'), findsOneWidget, reason: '600 分 ÷ 200');
      expect(store.endlessBest, 600, reason: '塞滿就先存最高分');
      expect(store.coins, 3, reason: '塞滿就先發金幣，之後 App 被關掉也不會白玩');
      expect(sounds.played, contains(Sfx.lose));
      for (final label in ['再吃一輪', '回到首頁', '強化裝備再挑戰']) {
        expect(find.text(label), findsNothing, reason: '收攤只留看廣告，沒有$label');
      }
      expect(find.byKey(const ValueKey('dialog_ad')), findsOneWidget);

      // 還能喝酸梅湯：按 X 先確認，寫出金幣數並提醒酸梅湯；按再看看回到結算視窗
      await tapAndSettle(tester, find.byKey(const ValueKey('dialog_close')));
      expect(find.text('要收攤了嗎？'), findsOneWidget);
      expect(findCoinText('這輪的 🪙 3 會直接發給你。'), findsOneWidget);
      expect(find.text('還可以喝酸梅湯，收掉 10 張繼續吃'), findsOneWidget);
      expect(find.text('收攤回首頁'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('close_cancel')));
      expect(find.text('要收攤了嗎？'), findsNothing);
      expect(find.text('新紀錄！吃飽收攤'), findsOneWidget, reason: '按再看看回到結算視窗');
      expect(store.coins, 3);

      await closeEndlessResult(tester);
      expect(find.text('新紀錄！吃飽收攤'), findsNothing);
      expect(store.coins, 3, reason: '離開時不會再發一次');
    });

    testWidgets('沒破紀錄時顯示原本的最高分', (tester) async {
      await pumpEndless(tester, saved: {'endless_best_score': 5000});
      await fillEndlessTable(tester);
      expect(find.text('吃飽收攤'), findsOneWidget);
      expect(find.descendant(of: find.byType(ResultDialog), matching: find.text('最高分 5000')), findsOneWidget);
      expect(store.endlessBest, 5000);
    });

    testWidgets('看廣告喝酸梅湯：收掉 10 張繼續；廣告失敗回到結算；最後才發一次金幣', (tester) async {
      await pumpHome(tester);
      await openMode(tester, 'endless');
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);

      expect(find.text('看廣告喝酸梅湯，收掉 10 張'), findsOneWidget);
      // 只留看廣告一顆按鈕，離開改用右上角 X
      expect(find.text('再吃一輪'), findsNothing);
      expect(find.text('回到首頁'), findsNothing);
      expect(find.byKey(const ValueKey('dialog_close')), findsOneWidget);

      ads.rewardSucceeds = false;
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('廣告目前無法播放，請稍後再試'), findsOneWidget);
      expect(find.text('新紀錄！吃飽收攤'), findsOneWidget);

      ads.rewardSucceeds = true;
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('新紀錄！吃飽收攤'), findsNothing);
      expect(textOf(tester, 'table_count'), '10/20');
      expect(tableOnScreen(tester).length, 10);
      expect(find.text('喝了酸梅湯，桌上收掉 10 張，繼續吃！'), findsOneWidget);
      expect(store.coins, 3, reason: '塞滿時先發的');

      await fillEndlessTable(tester);
      expect(find.text('看廣告喝酸梅湯，收掉 10 張'), findsNothing, reason: '酸梅湯每輪一次');
      expect(find.text('看廣告再來一輪，開局就是大胃王時間'), findsOneWidget, reason: '喝過了改成再來一輪');
      // 喝過酸梅湯了：按 X 不再確認，直接收攤
      await tapAndSettle(tester, find.byKey(const ValueKey('dialog_close')));
      expect(find.text('要收攤了嗎？'), findsNothing, reason: '沒有酸梅湯可以喝就不問');
      expect(store.coins, 3, reason: '600 分 ÷ 200，只發一次');
      expect(find.text('最高 600'), findsOneWidget, reason: '回到夜市街，翻牌攤的大胃王顯示最高分');
    });

    testWidgets('喝過酸梅湯再收攤：看廣告再來一輪，先發金幣，開局就是大胃王時間，不播插頁廣告', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      await tester.tap(find.byKey(const ValueKey('dialog_ad'))); // 喝酸梅湯
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await fillEndlessTable(tester);
      expect(find.text('看廣告再來一輪，開局就是大胃王時間'), findsOneWidget);
      final paid = store.coins;
      expect(paid, greaterThan(0), reason: '這一輪的金幣塞滿時就發了');

      // 廣告失敗：回到結算視窗，不會重複發金幣
      ads.rewardSucceeds = false;
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('看廣告再來一輪，開局就是大胃王時間'), findsOneWidget);
      expect(store.coins, paid);

      ads.rewardSucceeds = true;
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('看廣告再來一輪，開局就是大胃王時間'), findsNothing);
      expect(store.coins, paid, reason: '上一輪的金幣只發一次');
      expect(textOf(tester, 'table_count'), isNot('20/20'), reason: '新的一輪');
      expect(find.text('開局大胃王時間！前 5 組分數 ×2'), findsOneWidget);
      expect(textOf(tester, 'combo'), contains('大胃王時間 ×2'));
      expect(textOf(tester, 'combo'), contains('剩 5 組'));
      expect(ads.interstitialShown, 0);
      expect(store.endlessRounds, 1, reason: '新的一輪還沒結束');

      // 第一組分數就加倍
      await eatEndlessPair(tester);
      expect(int.parse(textOf(tester, 'score')), greaterThanOrEqualTo(EndlessGame.pointsPerMatch * 2));
      expect(textOf(tester, 'combo'), contains('剩 4 組'));
    });

    testWidgets('結算視窗顯示新達成的成就；喝酸梅湯和廣告失敗都只算一輪', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      expect(find.text('🏆 成就達成：開吃！'), findsOneWidget);
      expect(find.text('🏆 成就達成：吃飽飽'), findsNothing, reason: '還不到 50000 分');
      expect(store.endlessRounds, 1);
      expect(store.endlessBestMatches, 1);

      ads.rewardSucceeds = false;
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(store.endlessRounds, 1, reason: '廣告失敗重開結算視窗不能多算一輪');

      ads.rewardSucceeds = true;
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      expect(store.endlessRounds, 1, reason: '喝酸梅湯後再結算還是同一輪');
      expect(store.endlessBestMatches, 2);
      expect(find.textContaining('🏆 成就達成'), findsOneWidget, reason: '開吃！還是這一輪新達成的');

      await replayEndless(
          tester, () => EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0));
      await fillEndlessTable(tester);
      expect(store.endlessRounds, 2);
      expect(find.textContaining('🏆 成就達成'), findsNothing, reason: '已經達成過的不再顯示');
    });

    testWidgets('重新開始：確認後回到開局，上一輪的分數和金幣存好', (tester) async {
      await pumpEndless(tester);
      await eatEndlessPair(tester);
      expect(textOf(tester, 'endless_progress'), '600');
      await tapAndSettle(tester, find.byKey(const ValueKey('restart')));
      expect(find.text('重新開始這一輪？'), findsOneWidget);
      await tapAndSettle(tester, find.text('繼續吃'));
      expect(textOf(tester, 'score'), '600', reason: '取消就繼續這一輪');

      await tapAndSettle(tester, find.byKey(const ValueKey('restart')));
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_restart')));
      expect(textOf(tester, 'score'), '0');
      expect(textOf(tester, 'table_count'), '2/20');
      expect(textOf(tester, 'endless_progress'), '600', reason: '上一輪的分數存成最高分');
      expect(store.endlessBest, 600);
      expect(store.coins, 3, reason: '600 分換 3 枚');
    });

    testWidgets('還沒有分數時按返回直接離開，不用確認', (tester) async {
      await pumpHome(tester);
      await openMode(tester, 'endless');
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(find.byType(EndlessScreen), findsNothing);
      expect(store.coins, 0);
      expect(store.endlessRounds, 0);
    });

    testWidgets('中途離開要確認，分數和金幣照目前的保存', (tester) async {
      await pumpHome(tester);
      await openMode(tester, 'endless');
      await eatEndlessPair(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(find.text('不吃了嗎？'), findsOneWidget);
      expect(findCoinText('🎉 破紀錄了！600 分、🪙 3 會幫你存好。'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_leave')));
      expect(find.byKey(const ValueKey('endless')), findsOneWidget);
      expect(store.endlessBest, 600);
      expect(store.coins, 3);
      expect(store.endlessRounds, 0, reason: '只吃一組不算玩過一輪，不能一直刷補貨');
    });

    testWidgets('沙漏在大胃王不能用，顯示「走透透用」', (tester) async {
      await pumpEndless(tester, saved: {'item_hourglass': 3});
      expect(tester.widget<ItemTile>(find.byKey(const ValueKey('item_hourglass'))).onTap, isNull);
      expect(find.text('走透透用'), findsOneWidget);
    });

    testWidgets('小螢幕不會跑版：開局 2 張和塞滿 20 張', (tester) async {
      for (final size in const [Size(640, 1136), Size(750, 1334)]) {
        await pumpEndless(tester);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 2;
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400)); // 上桌動畫
        expect(tester.takeException(), isNull, reason: '$size 開局');
        await fillEndlessTable(tester, showDialog: false);
        expect(tester.takeException(), isNull, reason: '$size 塞滿');
        final items = tester.getRect(find.byKey(const ValueKey('peek')));
        for (final i in tableOnScreen(tester).keys) {
          final rect = tester.getRect(find.byKey(ValueKey('card_$i')));
          expect(rect.bottom, lessThan(items.top), reason: '$size 第 $i 張壓到道具列');
          expect(rect.right, lessThanOrEqualTo(size.width / 2), reason: '$size 第 $i 張超出畫面');
        }
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('開局翻牌', () {
    bool allFaceUp(WidgetTester tester, int count) => [
          for (var i = 0; i < count; i++) tester.widget<CardWidget>(find.byKey(ValueKey('card_$i'))).isShow
        ].every((up) => up);
    bool anyFaceUp(WidgetTester tester, int count) => [
          for (var i = 0; i < count; i++) tester.widget<CardWidget>(find.byKey(ValueKey('card_$i'))).isShow
        ].any((up) => up);
    String timeText(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('time'))).data!;
    String countdown(WidgetTester tester) => tester.widget<Text>(find.byKey(const ValueKey('preview_seconds'))).data!;
    final hint = find.byKey(const ValueKey('preview_hint'));
    const seconds = previewMemorizeSeconds;

    Future<void> pumpLevel(WidgetTester tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home:
            GameScreen(levelIndex: 0, store: store, ads: ads, sounds: sounds, random: Random(1), levelList: testLevels),
      ));
    }

    testWidgets('走透透：一開局就全部翻開，提示框倒數 $seconds 秒，蓋回去才開始計時', (tester) async {
      await pumpLevel(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(allFaceUp(tester, 12), isTrue, reason: '一開局就翻開');
      // 等牌翻開、換頁動畫跑完才開始倒數
      await tester.pump(previewStartDelay);
      expect(hint, findsOneWidget);
      expect(find.text('記住所有卡牌！'), findsOneWidget);
      expect(tester.getRect(hint).bottom, lessThanOrEqualTo(tester.getRect(find.byKey(const ValueKey('card_0'))).top),
          reason: '提示條在牌桌上方，不擋牌');
      expect(find.byKey(const ValueKey('time')), findsOneWidget, reason: '時間列照常顯示');
      expect(tester.widget<ItemTile>(find.byKey(const ValueKey('peek'))).onTap, isNull, reason: '翻牌中不能偷看');

      // 點牌沒反應；倒數 5、4、3、2、1，每秒跳一次
      await tester.tap(find.byKey(const ValueKey('card_0')), warnIfMissed: false);
      for (var n = seconds; n >= 1; n--) {
        expect(countdown(tester), '$n');
        expect(allFaceUp(tester, 12), isTrue);
        expect(timeText(tester), '60', reason: '倒數期間不扣時間');
        if (n > 1) await tester.pump(const Duration(seconds: 1));
      }

      // 倒數結束：蓋牌、提示框消失、開始計時，再過 1 秒才扣第一秒
      await tester.pump(const Duration(milliseconds: 600));
      expect(anyFaceUp(tester, 12), isFalse);
      expect(hint, findsNothing);
      expect(find.text('翻兩張一樣的小吃就能配對'), findsOneWidget);
      expect(timeText(tester), '60');
      await tester.pump(const Duration(seconds: 1));
      expect(timeText(tester), '59');
      expect(tester.widget<ItemTile>(find.byKey(const ValueKey('peek'))).onTap, isNotNull, reason: '偷看還能用');
    });

    testWidgets('音效：記牌時每秒「叩」一聲，最後 $hurrySeconds 秒時鐘「滴、答」交替', (tester) async {
      await pumpLevel(tester);
      int count(Sfx sfx) => sounds.played.where((s) => s == sfx).length;
      expect(count(Sfx.countdown), 1, reason: '一開局顯示 5 就叩一聲');
      await tester.pump(previewStartDelay);
      expect(count(Sfx.countdown), 1, reason: '牌翻開後才開始倒數');
      for (var n = 2; n <= seconds; n++) {
        await tester.pump(const Duration(seconds: 1));
        expect(count(Sfx.countdown), n);
      }
      await tester.pump(const Duration(seconds: 1)); // 蓋牌，不再叩
      expect(count(Sfx.countdown), seconds);
      List<Sfx> ticks() => sounds.played.where((s) => s == Sfx.hurry || s == Sfx.hurryTock).toList();
      expect(ticks(), isEmpty);

      // 60 秒倒數到剩 6 秒都不響；剩 5、4、3、2、1 滴答交替，時間到改播結束音效
      await tester.pump(const Duration(seconds: 54));
      expect(timeText(tester), '6');
      expect(ticks(), isEmpty);
      await tester.pump(const Duration(seconds: hurrySeconds));
      expect(ticks(), [Sfx.hurry, Sfx.hurryTock, Sfx.hurry, Sfx.hurryTock, Sfx.hurry]);
      await tester.pump(const Duration(seconds: 1));
      expect(ticks().length, hurrySeconds);
      expect(sounds.played.last, Sfx.lose);
      expect(count(Sfx.countdown), seconds, reason: '倒數音效只在記牌時播');
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('大胃王：提示條在牌桌上方，不蓋到牌，牌不會移位', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1)),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      final board = tester.getRect(find.byKey(const ValueKey('board')));
      expect(tester.getRect(hint).bottom, lessThanOrEqualTo(board.top), reason: '提示條在牌桌上方，不擋牌');
      final before = {
        for (final i in tableOnScreen(tester).keys) i: tester.getRect(find.byKey(ValueKey('card_$i'))),
      };

      await tester.pump(const Duration(seconds: seconds + 1));
      expect(hint, findsNothing);
      for (final MapEntry(key: i, value: rect) in before.entries) {
        expect(tester.getRect(find.byKey(ValueKey('card_$i'))), rect);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('翻牌中按返回，倒數會停住', (tester) async {
      await pumpLevel(tester);
      await tester.pump(previewStartDelay + const Duration(milliseconds: 1100));
      expect(countdown(tester), '${seconds - 1}');
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tester.pump(const Duration(seconds: seconds + 2));
      await tapAndSettle(tester, find.text('繼續玩'));
      // 沒暫停的話早就倒數完了；關視窗的 0.6 秒內可能剛好跳一秒，所以不寫死數字
      expect(hint, findsOneWidget, reason: '確認視窗開著時不倒數');
      expect(allFaceUp(tester, 12), isTrue);
      await tester.pump(const Duration(seconds: seconds));
      await tester.pump(const Duration(milliseconds: 400));
      expect(hint, findsNothing);
      expect(anyFaceUp(tester, 12), isFalse);
    });

    testWidgets('大胃王：開局翻開倒數 $seconds 秒；吃光後新的一波只翻開 1 秒；喝酸梅湯不翻，離開再進來會重來', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1)),
      ));
      bool shown(int i) => tester.widget<CardWidget>(find.byKey(ValueKey('card_$i'))).isShow;
      bool allUp() => tableOnScreen(tester).keys.every(shown);
      bool anyUp() => tableOnScreen(tester).keys.any(shown);

      await tester.pump(const Duration(milliseconds: 400));
      expect(allUp(), isTrue);
      expect(countdown(tester), '$previewMemorizeSeconds');
      expect(tester.widget<ItemTile>(find.byKey(const ValueKey('peek'))).onTap, isNull, reason: '翻牌中不能偷看');
      await tester.pump(previewStartDelay + const Duration(seconds: seconds));
      expect(hint, findsNothing);
      expect(anyUp(), isFalse);

      // 吃光：下一波直接上桌，翻開 1 秒就蓋回去，不顯示提示框
      await eatEndlessPair(tester);
      expect(tableOnScreen(tester).length, 4);
      expect(hint, findsNothing, reason: '吃光後不顯示提示框');
      expect(allUp(), isTrue);
      expect(find.text('全部吃光 +500！記住新的牌'), findsOneWidget);
      expect(tester.widget<ItemTile>(find.byKey(const ValueKey('peek'))).onTap, isNull, reason: '翻開中不能偷看');
      await tester.pump(previewStartDelay + const Duration(seconds: 1)); // 牌翻開後再 1 秒
      expect(anyUp(), isFalse, reason: '1 秒後蓋回去');
      expect(find.text('開吃！'), findsOneWidget);

      // 塞滿後喝酸梅湯：同一輪，不再翻牌
      await fillEndlessTable(tester);
      await tester.tap(find.byKey(const ValueKey('dialog_ad')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(hint, findsNothing);
      expect(anyUp(), isFalse, reason: '喝酸梅湯是同一輪，不再翻牌');

      // 離開再進來：重新翻牌倒數
      await fillEndlessTable(tester);
      await replayEndless(tester, () => EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(hint, findsOneWidget);
      expect(allUp(), isTrue);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('老花眼鏡：開局翻牌記憶的倒數變長', (tester) async {
      await setUpStore(tester, const {'gear_glasses': 2});
      await tester.pumpWidget(MaterialApp(
        home:
            GameScreen(levelIndex: 0, store: store, ads: ads, sounds: sounds, random: Random(1), levelList: testLevels),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      expect(countdown(tester), '${seconds + 2}');
      await tester.pump(const Duration(seconds: seconds + 2));
      await tester.pump(const Duration(milliseconds: 400));
      expect(hint, findsNothing);
    });

    testWidgets('提示框在小螢幕上不會跑版', (tester) async {
      await setUpStore(tester, const {});
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      await tester.pumpWidget(MaterialApp(
        home: GameScreen(levelIndex: 17, store: store, ads: ads, sounds: sounds, random: Random(1)),
      ));
      await tester.pump(const Duration(milliseconds: 400));
      expect(hint, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: seconds + 1));
      expect(tester.takeException(), isNull);
    });
  });

  group('儲值', () {
    // 金幣攤第一個是招牌重置券，金幣包在下面，要先往下捲
    Future<void> scrollToPacks(WidgetTester tester) => tester.scrollUntilVisible(
        find.byKey(const ValueKey('pack_coins_90')), 200,
        scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);

    Future<void> pumpShop(WidgetTester tester,
        {Map<String, Object> saved = const {},
        PurchaseService? purchases,
        int tab = ShopScreen.topUpTab,
        ShopStall? stall}) async {
      await setUpStore(tester, saved);
      await tester.pumpWidget(MaterialApp(
        home: ShopScreen(
          store: store,
          sounds: sounds,
          purchases: purchases ?? DevPurchaseService(enabled: true),
          initialTab: tab,
          stall: stall,
        ),
      ));
      await tester.pump();
    }

    /// 捲到最下面的「恢復購買」。儲值清單在左右滑動的分頁裡，要指定捲上下方向的那一層；
    /// 清單是捲到才建立的，所以不能用 ensureVisible。
    Future<void> scrollToRestore(WidgetTester tester) async {
      final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('restore')), 200, scrollable: vertical.last);
      await tester.pump();
    }

    testWidgets('月卡：商店最上面可以買，買了到每日任務領，商店顯示剩幾天、超過 30 天不能續購', (tester) async {
      await pumpShop(tester);
      expect(find.byKey(const ValueKey('month_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('month_card_days')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('buy_month_card')));
      await tester.pump();
      expect(store.coins, monthCardInstantCoins);
      expect(store.monthCardDaysLeft, monthCardDays);
      expect(sounds.played.last, Sfx.coin);
      expect(find.text('月卡剩 30 天，現在續購會接在後面'), findsOneWidget);

      // 續購一次變 60 天，按鈕關掉
      await tester.tap(find.byKey(const ValueKey('buy_month_card')));
      await tester.pump();
      expect(store.monthCardDaysLeft, monthCardDays * 2);
      expect(tester.widget<StreetButton>(find.byKey(const ValueKey('buy_month_card'))).onTap, isNull);
      await tester.pump(const Duration(seconds: 4));

      // 每日任務最上面可以領，領完顯示今天已領
      await tester.pumpWidget(MaterialApp(home: DailyScreen(store: store, sounds: sounds)));
      expect(find.byKey(const ValueKey('daily_month_card')), findsOneWidget);
      final before = store.coins;
      await tester.tap(find.byKey(const ValueKey('claim_month_card')));
      await tester.pump();
      expect(store.coins, before + monthCardDailyCoins);
      expect(find.text('今天已領'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('月卡：沒有月卡時每日任務不顯示月卡；付款取消不會給金幣', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(home: DailyScreen(store: store, sounds: sounds)));
      expect(find.byKey(const ValueKey('daily_month_card')), findsNothing);

      final result = await buyMonthCard(_CancelPurchases(), store);
      expect(result, PurchaseResult.cancelled);
      expect(store.coins, 0);
      expect(store.monthCardActive, isFalse);
    });

    test('六種方案由小到大，買越多送越多，最多多送約 15%', () {
      expect(coinPacks.length, 6);
      expect(coinPacks.map((p) => p.id).toSet().length, 6);
      expect(coinPacks.map((p) => p.name).toSet().length, 6);
      for (var i = 1; i < coinPacks.length; i++) {
        expect(coinPacks[i].priceNtd, greaterThan(coinPacks[i - 1].priceNtd));
        expect(coinPacks[i].bonus, greaterThanOrEqualTo(coinPacks[i - 1].bonus), reason: coinPacks[i].name);
      }
      expect(coinPacks.first.bonus, 0);
      expect(coinPacks.last.bonus, lessThanOrEqualTo(0.16));
      expect(coinPacks.map((p) => p.priceLabel), ['NT\$30', 'NT\$90', 'NT\$170', 'NT\$330', 'NT\$590', 'NT\$990']);
      expect(removeAdsPriceNtd, 180);
    });

    testWidgets('首頁金幣旁的＋打開商店的儲值分頁', (tester) async {
      await pumpHome(tester);
      expect(find.byKey(const ValueKey('top_up')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('top_up')), matching: find.byKey(const ValueKey('coins'))),
          findsOneWidget,
          reason: '金幣數字在膠囊裡');
      await tapAndSettle(tester, find.byKey(const ValueKey('top_up')));
      expect(find.text('夜市商店'), findsOneWidget);
      expect(find.byKey(const ValueKey('buy_rename_ticket')), findsOneWidget, reason: '招牌重置券排第一個');
      await scrollToPacks(tester);
      expect(find.text('永久移除廣告'), findsOneWidget);
      expect(find.text('一把零錢'), findsOneWidget);
      final firstPack = find.ancestor(of: find.text('一把零錢'), matching: find.byType(Row)).last;
      expect(find.descendant(of: firstPack, matching: find.byType(CoinIcon)), findsWidgets, reason: '一把零錢用黃色金幣圖示');
      expect(find.descendant(of: firstPack, matching: find.text('🪙')), findsNothing, reason: '不再用 🪙 表情符號');
    });

    testWidgets('買金幣：加進存檔並提示獲得多少', (tester) async {
      await pumpShop(tester, saved: const {'coins': 50});
      await scrollToPacks(tester);
      await tester.tap(find.byKey(const ValueKey('pack_coins_90')));
      await tester.pump();
      expect(store.coins, 50 + 3100);
      expect(findCoinText('購買成功，獲得 🪙 3100'), findsOneWidget);
      expect(sounds.played.last, Sfx.coin);
    });

    testWidgets('永久移除廣告：買了顯示已購買，獎勵廣告的說明照樣保留', (tester) async {
      await pumpShop(tester);
      expect(find.byKey(const ValueKey('remove_ads_owned')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('buy_remove_ads')));
      await tester.pump();
      expect(store.adsRemoved, isTrue);
      expect(find.byKey(const ValueKey('remove_ads_owned')), findsOneWidget);
      expect(find.byKey(const ValueKey('buy_remove_ads')), findsNothing, reason: '不能重複購買');
      expect(find.textContaining('仍然可以自己選擇看廣告領獎勵'), findsOneWidget);
    });

    testWidgets('設定：所在地區需要時才有「廣告隱私權設定」，點了打開同意表單', (tester) async {
      await setUpStore(tester, const {});
      final privacy = FakeAdPrivacy();
      Future<void> pump() => tester.pumpWidget(MaterialApp(
          home: SettingsScreen(
              key: UniqueKey(),
              store: store,
              sounds: sounds,
              purchases: DevPurchaseService(enabled: true),
              adPrivacy: privacy)));
      await pump();
      expect(find.byKey(const ValueKey('privacy_options')), findsNothing, reason: '不在歐洲等地區不用顯示');
      privacy.required = true;
      await pump();
      await tester.scrollUntilVisible(find.byKey(const ValueKey('privacy_options')), 200);
      await tester.tap(find.byKey(const ValueKey('privacy_options')));
      await tester.pump();
      expect(privacy.shown, 1);
    });

    testWidgets('設定：聯絡我們開寄信（收件人、主旨、版本都帶好），沒有寄信 App 就跳出信箱；隱私權政策開網頁', (tester) async {
      await setUpStore(tester, const {});
      final opened = <Uri>[];
      var canMail = true;
      await tester.pumpWidget(MaterialApp(
          home: SettingsScreen(
              store: store,
              sounds: sounds,
              purchases: DevPurchaseService(enabled: true),
              openUrl: (url) async {
                opened.add(url);
                return canMail || url.scheme != 'mailto';
              })));
      final contact = find.byKey(const ValueKey('settings_contact'));
      await tester.scrollUntilVisible(find.byKey(const ValueKey('licenses')), 100);
      await tester.ensureVisible(find.byKey(const ValueKey('licenses')));
      await tester.pumpAndSettle();
      await tester.tap(contact);
      await tester.pump();
      final mail = opened.single;
      expect(mail.scheme, 'mailto');
      expect(mail.path, SettingsScreen.contactEmail);
      expect(mail.queryParameters['subject'], '夜市翻牌 意見回饋');
      expect(mail.queryParameters['body'], contains('版本：'));
      expect(find.textContaining(SettingsScreen.contactEmail), findsNothing, reason: '開成功就不用提示');

      canMail = false;
      await tester.tap(contact);
      await tester.pump();
      expect(find.text('這支手機沒有設定寄信 App，請寄信到 ${SettingsScreen.contactEmail}'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('settings_privacy')));
      await tester.pump();
      expect(opened.last, SettingsScreen.privacyUrl);
    });

    testWidgets('設定：背景音樂和音效各有音量滑桿，拖動會存檔，關掉時滑桿變灰', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
          home: SettingsScreen(store: store, sounds: sounds, purchases: DevPurchaseService(enabled: true))));
      final music = find.byKey(const ValueKey('music_volume'));
      final sfx = find.byKey(const ValueKey('sfx_volume'));
      expect(find.text('50%'), findsOneWidget, reason: '背景音樂預設在中間');
      expect(find.text('100%'), findsOneWidget, reason: '音效預設最大');

      // 背景音樂拉到最右邊
      await tester.drag(music, const Offset(400, 0));
      await tester.pump();
      expect(sounds.musicVolume, 1.0);
      expect(store.musicVolume(-1), 1.0, reason: '放開後存檔');

      // 音效拉到最左邊：放開時播一聲試聽（音量 0 的話實際播放器不會出聲）
      sounds.played.clear();
      await tester.drag(sfx, const Offset(-400, 0));
      await tester.pump();
      expect(sounds.sfxVolume, 0.0);
      expect(store.sfxVolume(-1), 0.0);
      expect(sounds.played, [Sfx.coin]);
      expect(find.text('0%'), findsOneWidget);

      // 關掉背景音樂：滑桿不能拖
      await tester.tap(find.byKey(const ValueKey('music_switch')));
      await tester.pump();
      expect(tester.widget<Slider>(music).onChanged, isNull);
      await tester.drag(music, const Offset(-400, 0));
      expect(sounds.musicVolume, 1.0);

      // 重置進度不會清掉音量設定
      await store.resetProgress();
      expect(store.musicVolume(-1), 1.0);
      expect(store.sfxVolume(-1), 0.0);
    });

    testWidgets('設定：開源授權列出套件，點進去看授權全文', (tester) async {
      LicenseRegistry.addLicense(() => Stream.fromIterable([
            const LicenseEntryWithLineBreaks(['audioplayers'], 'MIT License\n\nCopyright (c) 2017 Blue Fire'),
          ]));
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
          home: SettingsScreen(store: store, sounds: sounds, purchases: DevPurchaseService(enabled: true))));
      await tester.scrollUntilVisible(find.byKey(const ValueKey('licenses')), 100);
      await tester.ensureVisible(find.byKey(const ValueKey('licenses')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('licenses')));
      await tester.pumpAndSettle();
      expect(find.text('開源授權'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('license_audioplayers')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Copyright (c) 2017 Blue Fire'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('沒開放儲值：商店只剩看廣告領金幣，看不到任何付費項目', (tester) async {
      await setUpStore(tester, {'coins': 0});
      await tester.pumpWidget(MaterialApp(
        home: ShopScreen(
            store: store,
            sounds: sounds,
            purchases: const ClosedPurchaseService(),
            initialTab: ShopScreen.topUpTab,
            ads: ads),
      ));
      await settle(tester);
      expect(find.text('領金幣'), findsOneWidget);
      expect(find.byKey(const ValueKey('ad_coins')), findsOneWidget);
      for (final key in ['starter_pack', 'month_card', 'remove_ads_card', 'restore', 'buy_remove_ads']) {
        expect(find.byKey(ValueKey(key)), findsNothing, reason: key);
      }
      for (final text in ['金幣攤', '月卡', '新手禮包', '移除廣告', '恢復購買', r'NT$']) {
        expect(find.textContaining(text), findsNothing, reason: text);
      }

      // 看廣告領金幣照常
      await tapAndSettle(tester, find.byKey(const ValueKey('ad_coins')));
      expect(store.coins, shopAdCoins);

      // 記憶翻牌攤的卡背分頁沒有新手禮包限定
      await tapAndSettle(tester, find.text('夜市攤位'));
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_cards_stall')));
      await tapAndSettle(tester, find.text('卡背'));
      for (var i = 0; i < 8; i++) {
        expect(find.byKey(const ValueKey('skin_$starterPackSkinId')), findsNothing);
        expect(find.textContaining('新手禮包'), findsNothing);
        await tester.drag(find.byType(GridView), const Offset(0, -400));
        await tester.pump();
      }

      // 金幣不夠時引導去領金幣，不是去儲值
      await tapAndSettle(tester, find.text('道具'));
      await tapAndSettle(tester, find.byKey(ValueKey('buy_${ShopScreen.sortedItems.last.name}')));
      expect(find.text('去金幣攤'), findsNothing);
      expect(find.byKey(const ValueKey('go_top_up')), findsOneWidget);
      await settle(tester); // 等前一則提示收起、這一則滑進來
      await tapAndSettle(tester, find.byKey(const ValueKey('go_top_up')));
      await settle(tester); // 回到商店、等分頁滑過去
      expect(find.text('記憶翻牌攤'), findsNothing);
      expect(find.byKey(const ValueKey('ad_coins')), findsOneWidget);
    });

    testWidgets('金幣不夠的提示還在時離開翻牌攤，再按「去儲值」不會出錯', (tester) async {
      await setUpStore(tester, {'coins': 0});
      await tester.pumpWidget(MaterialApp(
        home: ShopScreen(
            store: store,
            sounds: sounds,
            purchases: const ClosedPurchaseService(),
            initialTab: ShopScreen.stallsTab,
            ads: ads),
      ));
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_cards_stall')));
      await tapAndSettle(tester, find.text('道具'));
      await tapAndSettle(tester, find.byKey(ValueKey('buy_${ShopScreen.sortedItems.last.name}')));
      expect(find.byKey(const ValueKey('go_top_up')), findsWidgets);
      // 提示條還在，先離開翻牌攤
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1)); // 翻牌攤的畫面關掉
      expect(find.byType(ShopScreen), findsOneWidget, reason: '只剩商店本身');
      expect(find.byKey(const ValueKey('go_top_up')), findsWidgets, reason: '提示條還留在畫面上');
      await tester.tap(find.byKey(const ValueKey('go_top_up')).last, warnIfMissed: false);
      await settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('沒開放儲值：沒有廣告時商店只有夜市攤位一個分頁，翻牌攤裡三個分頁', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: ShopScreen(
            store: store, sounds: sounds, purchases: const ClosedPurchaseService(), initialTab: ShopScreen.topUpTab),
      ));
      await settle(tester);
      expect(find.byType(Tab), findsOneWidget);
      expect(find.text('夜市攤位'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_cards_stall')));
      expect(find.byType(Tab), findsNWidgets(3));
      expect(find.text('道具'), findsOneWidget);
    });

    testWidgets('沒開放儲值：首頁「＋」打開領金幣，設定沒有恢復購買', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(
            store: store,
            ads: ads,
            sounds: sounds,
            random: Random(1),
            previewSeconds: 0,
            purchases: const ClosedPurchaseService()),
      ));
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('top_up')));
      expect(find.byKey(const ValueKey('ad_coins')), findsOneWidget);
      await tester.pageBack();
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('settings')));
      expect(find.text('聲音與震動'), findsOneWidget);
      expect(find.text('恢復購買'), findsNothing);
      expect(find.text('購買'), findsNothing);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pump();
      expect(find.text('恢復購買'), findsNothing);
      expect(find.textContaining('月卡'), findsNothing);
    });

    testWidgets('恢復購買：商店和設定頁都能拿回移除廣告', (tester) async {
      final purchases = DevPurchaseService(enabled: true);
      await purchases.buy(removeAdsProductId); // 之前在別支手機買過
      await pumpShop(tester, purchases: purchases);
      expect(store.adsRemoved, isFalse);
      await scrollToRestore(tester);
      await tester.tap(find.byKey(const ValueKey('restore')));
      await tester.pumpAndSettle();
      expect(find.text('恢復購買？'), findsOneWidget, reason: '先確認');
      await tester.tap(find.byKey(const ValueKey('cancel_restore')));
      await tester.pumpAndSettle();
      expect(store.adsRemoved, isFalse, reason: '取消就不恢復');
      await tester.tap(find.byKey(const ValueKey('restore')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm_restore')));
      await tester.pump();
      await tester.pump();
      expect(store.adsRemoved, isTrue);
      expect(find.text(restoreResultText(true)), findsOneWidget);

      // 設定頁
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(home: SettingsScreen(store: store, sounds: sounds, purchases: purchases)));
      await tester.tap(find.byKey(const ValueKey('restore_purchases')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm_restore')));
      await tester.pump();
      await tester.pump();
      expect(store.adsRemoved, isTrue);

      // 沒買過
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
          home: SettingsScreen(store: store, sounds: sounds, purchases: DevPurchaseService(enabled: true))));
      await tester.tap(find.byKey(const ValueKey('restore_purchases')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm_restore')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(store.adsRemoved, isFalse);
      expect(find.text(restoreResultText(false)), findsOneWidget);
    });

    testWidgets('付款期間顯示「付款處理中」並擋住按鈕，商店回應後收起、發金幣', (tester) async {
      final purchases = _SlowPurchases();
      await pumpShop(tester, purchases: purchases);
      expect(find.byKey(const ValueKey('store_waiting')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('pack_coins_30')));
      await tester.pump();
      expect(find.byKey(const ValueKey('store_waiting')), findsOneWidget);
      expect(find.text('付款處理中…'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pack_coins_30')), warnIfMissed: false);
      await tester.pump();
      expect(purchases.pending!.isCompleted, isFalse, reason: '等待中不會再開一次付款');

      purchases.pending!.complete(PurchaseResult.success);
      await tester.pump();
      expect(find.byKey(const ValueKey('store_waiting')), findsNothing);
      expect(store.coins, coinPacks.first.coins);
      expect(findCoinText('購買成功，獲得 🪙 ${coinPacks.first.coins}'), findsOneWidget);
    });

    testWidgets('正式版還沒串接付款：購買只會顯示連不上商店，不會給金幣', (tester) async {
      await pumpShop(tester, purchases: DevPurchaseService(enabled: false));
      await tester.tap(find.byKey(const ValueKey('pack_coins_30')));
      await tester.pump();
      expect(store.coins, 0);
      expect(find.text('連不上商店，請檢查網路後再試一次'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy_remove_ads')));
      await tester.pump();
      expect(store.adsRemoved, isFalse);
    });

    testWidgets('第一次金幣不夠：跳出新手禮包推薦（只跳一次），按先不用照常提示還差多少', (tester) async {
      await pumpShop(tester, stall: ShopStall.cards, tab: ShopScreen.itemsTab);
      await tester.tap(find.byKey(const ValueKey('buy_hourglass')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('starter_offer')), findsOneWidget);
      expect(store.starterOfferShown, isTrue);

      await tester.tap(find.byKey(const ValueKey('starter_offer_close')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('starter_offer')), findsNothing);
      expect(findCoinText('金幣不夠，還差 🪙 ${ItemType.hourglass.price}'), findsOneWidget);
      expect(store.starterPackBought, isFalse);
      await tester.pump(const Duration(seconds: 4));

      // 第二次不再跳
      await tester.tap(find.byKey(const ValueKey('buy_hourglass')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('starter_offer')), findsNothing);
      expect(findCoinText('金幣不夠，還差 🪙 ${ItemType.hourglass.price}'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('新手禮包推薦：按價格按鈕就買到禮包', (tester) async {
      await pumpShop(tester, stall: ShopStall.cards, tab: ShopScreen.itemsTab);
      await tester.tap(find.byKey(const ValueKey('buy_hourglass')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const ValueKey('starter_offer_buy')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(store.starterPackBought, isTrue);
      expect(store.coins, starterPackCoins);
      expect(store.ownedSkins, contains(starterPackSkinId));
      await tester.pump(const Duration(seconds: 4));
    });

    for (final (name, saved, purchases) in [
      ('沒開放儲值', const <String, Object>{}, const ClosedPurchaseService()),
      ('已經買過禮包', const <String, Object>{'starter_pack': true}, null),
    ]) {
      testWidgets('新手禮包推薦：$name就不跳', (tester) async {
        await pumpShop(tester, stall: ShopStall.cards, tab: ShopScreen.itemsTab, saved: saved, purchases: purchases);
        await tester.tap(find.byKey(const ValueKey('buy_hourglass')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const ValueKey('starter_offer')), findsNothing);
        expect(findCoinText('金幣不夠，還差 🪙 ${ItemType.hourglass.price}'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
      });
    }

    testWidgets('買了移除廣告：每日任務每天可以領 $removeAdsDailyCoins 金幣，商店說明有寫；沒買不顯示', (tester) async {
      await pumpShop(tester);
      expect(
        findCoinText('不再自動跳出插頁廣告，而且每天可以到「每日任務」領 🪙 $removeAdsDailyCoins。想要偷看、續命、金幣 ×2 時，仍然可以自己選擇看廣告領獎勵。'),
        findsOneWidget,
      );

      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: DailyScreen(store: store, sounds: sounds)));
      expect(find.byKey(const ValueKey('daily_ad_free')), findsNothing);
      expect(store.canClaimAdFreeBonus, isFalse);

      await store.setAdsRemoved(true);
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: DailyScreen(store: store, sounds: sounds)));
      expect(find.byKey(const ValueKey('daily_ad_free')), findsOneWidget);
      expect(store.hasClaimableDaily, isTrue);
      final before = store.coins;
      await tester.tap(find.byKey(const ValueKey('claim_ad_free')));
      await tester.pump();
      expect(store.coins, before + removeAdsDailyCoins);
      expect(find.byKey(const ValueKey('claim_ad_free')), findsNothing);
      expect(store.canClaimAdFreeBonus, isFalse);
      expect(await store.claimAdFreeBonus(), 0, reason: '一天只能領一次');
      await tester.pump(const Duration(seconds: 3));

      // 隔天又可以領
      final tomorrow = await ProgressStore.load(clock: () => DateTime.now().add(const Duration(days: 1)));
      expect(tomorrow.canClaimAdFreeBonus, isTrue);
    });

    testWidgets('金幣不夠時，提示旁的「去儲值」回到商店的儲值分頁', (tester) async {
      await pumpShop(tester, tab: ShopScreen.stallsTab, saved: const {'starter_offer_shown': true});
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_cards_stall')));
      expect(find.text('記憶翻牌攤'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy_hourglass')));
      await tester.pump();
      expect(findCoinText('金幣不夠，還差 🪙 ${ItemType.hourglass.price}'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500)); // 等提示滑進畫面再點
      await tester.tap(find.byKey(const ValueKey('go_top_up')));
      await tester.pump();
      await settle(tester);
      await settle(tester);
      expect(find.text('記憶翻牌攤'), findsNothing, reason: '回到商店');
      expect(find.text('一把零錢'), findsOneWidget);
      expect(find.byKey(const ValueKey('remove_ads_card')), findsOneWidget);
    });

    testWidgets('商店的攤位裝潢：還沒開攤位會提示；開放後可以買招牌、燈串、擺飾，買了直接換上', (tester) async {
      await pumpShop(tester, tab: ShopScreen.stallsTab, saved: {'coins': 100000, 'starter_offer_shown': true});
      await tester.ensureVisible(find.byKey(const ValueKey('shop_decor_stall')));
      await tester.tap(find.byKey(const ValueKey('shop_decor_stall')));
      await tester.pump();
      expect(find.text('先到夜市街開攤位，才能裝潢'), findsWidgets);
      await settle(tester);
    });

    testWidgets('商店的攤位裝潢：買了招牌就換上攤位，已經有的可以換回來', (tester) async {
      await pumpShop(tester, tab: ShopScreen.stallsTab, saved: {
        'coins': StallDecor.signWood.price + StallDecor.signLightbox.price,
        'starter_offer_shown': true,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_unlock_legacy': true,
      });
      expect(store.decorDot, isTrue);
      await tester.ensureVisible(find.byKey(const ValueKey('shop_decor_stall')));
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_decor_stall')));
      expect(find.text('攤位裝潢'), findsOneWidget);
      expect(store.decorDot, isFalse, reason: '在商店看過裝潢也算看過');
      expect(find.text('人氣上限 +？'), findsWidgets, reason: '沒買過看不到加多少');

      await tapAndSettle(tester, find.byKey(const ValueKey('buy_decor_signWood')));
      expect(store.ownedDecor, contains(StallDecor.signWood));
      expect(store.decorOn(DecorSlot.sign), StallDecor.signWood);
      expect(find.text('人氣上限 +${StallDecor.signWood.bonus}%'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('buy_decor_signLightbox')));
      expect(store.decorOn(DecorSlot.sign), StallDecor.signLightbox);
      expect(store.coins, 0);

      // 已經有的換回來，不再扣錢
      await tapAndSettle(tester, find.byKey(const ValueKey('buy_decor_signWood')));
      expect(store.decorOn(DecorSlot.sign), StallDecor.signWood);
      // 買不起的跳金幣不夠
      await tapAndSettle(tester, find.byKey(const ValueKey('tab_decor_lights')));
      await tapAndSettle(tester, find.byKey(const ValueKey('buy_decor_lightsFlags')));
      expect(store.ownedDecor, isNot(contains(StallDecor.lightsFlags)));
      expect(tester.takeException(), isNull);
    });

    testWidgets('商店的撈金魚攤：升級裝備、買網框（買了直接裝上、可以換回），網框加成疊在卡背加成上', (tester) async {
      await pumpShop(tester,
          tab: ShopScreen.stallsTab, saved: {...fishOpen, 'coins': 2000 + 1500, 'starter_offer_shown': true});
      final cardPerk = store.skinBonusPercent(CoinSource.goldfish);
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_goldfish_stall')));
      await tapAndSettle(tester, find.byKey(const ValueKey('tab_fish_gear')));
      expect(find.text('輕巧網框  Lv.0 / 3'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('upgrade_fish_calmFrame')));
      await tester.pump();
      expect(store.fishGearLevel(FishGear.calmFrame), 1);
      expect(store.fishGear[FishGear.calmFrame], 1);
      expect(find.text('輕巧網框  Lv.1 / 3'), findsOneWidget);
      expect(store.coins, 1500);

      await tapAndSettle(tester, find.byKey(const ValueKey('tab_net_skins')));
      expect(find.byKey(const ValueKey('net_skin_classic_used')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy_net_bamboo')));
      await tester.pump();
      expect(store.coins, 0);
      expect(store.equippedNetSkin, 'bamboo', reason: '買了直接裝上');
      expect(store.skinBonusPercent(CoinSource.goldfish), cardPerk + 5);
      expect(store.netSkinBonus(100), 5);
      expect(find.byKey(const ValueKey('net_skin_bamboo_used')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy_net_gold')));
      await tester.pump();
      expect(store.ownedNetSkins, isNot(contains('gold')), reason: '金幣不夠');
      await tester.tap(find.byKey(const ValueKey('equip_net_classic')));
      await tester.pump();
      expect(store.equippedNetSkin, 'classic');
      expect(store.skinBonusPercent(CoinSource.goldfish), cardPerk);
    });

    testWidgets('撈金魚攤開幕前：商店的撈金魚道具先鎖著', (tester) async {
      await pumpShop(tester, tab: ShopScreen.stallsTab, saved: {'coins': 500, 'starter_offer_shown': true});
      expect(find.text('🔒 走透透過第 4 攤開放'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_goldfish_stall')));
      expect(find.text('🔒 走透透過第 4 攤開放'), findsNWidgets(2), reason: '跳出說明，沒有打開撈金魚道具攤');
      expect(find.byKey(const ValueKey('shop_goldfish_stall')), findsOneWidget);
    });

    testWidgets('商店的撈金魚攤：買備用紙網、厚紙網；金幣不夠去儲值回到商店', (tester) async {
      await pumpShop(tester, tab: ShopScreen.stallsTab, saved: {
        ...fishOpen,
        'coins': FishItem.spareNet.price + FishItem.thickNet.price - 1,
        'starter_offer_shown': true
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('shop_goldfish_stall')));
      expect(find.text('撈金魚攤'), findsOneWidget);
      expect(find.byType(Tab), findsNWidgets(3), reason: '道具、裝備、網框三個分頁');
      await tester.tap(find.byKey(const ValueKey('buy_fish_spareNet')));
      await tester.pump();
      expect(store.fishItemCount(FishItem.spareNet), 1);
      expect(find.text('備用紙網（持有 1）'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy_fish_thickNet')));
      await tester.pump();
      expect(store.fishItemCount(FishItem.thickNet), 0);
      expect(findCoinText('金幣不夠，還差 🪙 1'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('go_top_up')));
      await settle(tester);
      await settle(tester);
      expect(find.text('撈金魚攤'), findsNothing);
      expect(find.text('一把零錢'), findsOneWidget);
    });

    testWidgets('夜市攤位的順序跟夜市街一樣：攤位裝潢、翻牌攤、撈金魚、射氣球', (tester) async {
      await pumpShop(tester, tab: ShopScreen.stallsTab, saved: {...boothsOpened});
      final list = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;
      final tops = <double>[];
      for (final stall in ['decor', 'cards', 'goldfish', 'balloons']) {
        final card = find.byKey(ValueKey('shop_${stall}_stall'));
        await tester.scrollUntilVisible(card, 100, scrollable: list);
        tops.add(tester.getTopLeft(card).dy + tester.state<ScrollableState>(list).position.pixels);
      }
      expect(tops, orderedEquals([...tops]..sort()));
      expect(find.byKey(const ValueKey('buy_rename_ticket')), findsNothing, reason: '招牌重置券在金幣攤');
    });

    testWidgets('射氣球攤開張前：商店的射氣球攤先鎖著', (tester) async {
      await pumpShop(tester, tab: ShopScreen.stallsTab, saved: {'coins': 500, 'starter_offer_shown': true});
      final card = find.byKey(const ValueKey('shop_balloons_stall'));
      await tester.scrollUntilVisible(card, 200,
          scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
      await tapAndSettle(tester, card);
      expect(find.text('射氣球攤'), findsOneWidget, reason: '沒有打開射氣球攤，還在攤位列表');
      expect(find.byKey(const ValueKey('tab_dart_skins')), findsNothing);
    });

    testWidgets('射氣球攤商店：買道具、升級裝備、買飛鏢造型直接裝上，加成只算射氣球的金幣', (tester) async {
      await pumpShop(tester, stall: ShopStall.balloons, saved: {'coins': 9000, 'starter_offer_shown': true});
      expect(find.text('射氣球攤'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy_balloon_extraDarts')));
      await tester.pump();
      expect(store.balloonItemCount(BalloonItem.extraDarts), 1);
      expect(find.text('加購飛鏢（持有 1）'), findsOneWidget);
      expect(store.coins, 9000 - BalloonItem.extraDarts.price);

      await tapAndSettle(tester, find.text('裝備'));
      await tester.tap(find.byKey(const ValueKey('upgrade_balloon_dartBag')));
      await tester.pump();
      expect(store.balloonGearLevel(BalloonGear.dartBag), 1);
      expect(find.text('鏢袋  Lv.1 / 3'), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const ValueKey('tab_dart_skins')));
      expect(find.byKey(const ValueKey('dart_skin_classic_used')), findsOneWidget);
      expect(store.skinBonusPercent(CoinSource.balloons), 0);
      await tester.tap(find.byKey(const ValueKey('buy_dart_bamboo')));
      await tester.pump();
      expect(store.ownedDartSkins, contains('bamboo'));
      expect(store.equippedDartSkin, 'bamboo', reason: '買了直接裝上');
      expect(store.skinBonusPercent(CoinSource.balloons), 5);
      expect(store.skinBonusPercent(CoinSource.rings), store.skinCollectionPercent, reason: '飛鏢造型只加射氣球');
      expect(find.byKey(const ValueKey('dart_skin_bamboo_used')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('equip_dart_classic')));
      await tester.pump();
      expect(store.equippedDartSkin, 'classic');
      expect(store.skinBonusPercent(CoinSource.balloons), 0);
      // 買不起
      final before = store.coins;
      await tester.tap(find.byKey(const ValueKey('buy_dart_flame')));
      await tester.pump();
      expect(store.ownedDartSkins, isNot(contains('flame')));
      expect(store.coins, before);
      expect(tester.takeException(), isNull);
    });

    testWidgets('套圈圈攤商店：買道具、升級裝備、買圈圈造型直接裝上，加成只算套圈圈的金幣', (tester) async {
      await pumpShop(tester, stall: ShopStall.rings, saved: {'coins': 9000, 'starter_offer_shown': true});
      expect(find.text('套圈圈攤'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy_ring_extraRings')));
      await tester.pump();
      expect(store.ringItemCount(RingItem.extraRings), 1);
      expect(find.text('加購圈圈（持有 1）'), findsOneWidget);
      expect(store.coins, 9000 - RingItem.extraRings.price);

      await tapAndSettle(tester, find.byKey(const ValueKey('tab_rings_gear')));
      await tester.tap(find.byKey(const ValueKey('upgrade_ring_ringBag')));
      await tester.pump();
      expect(store.ringGearLevel(RingGear.ringBag), 1);
      expect(find.text('圈圈袋  Lv.1 / 2'), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const ValueKey('tab_rings_skins')));
      expect(find.byKey(const ValueKey('ring_skin_classic_used')), findsOneWidget);
      expect(store.skinBonusPercent(CoinSource.rings), 0);
      await tester.tap(find.byKey(const ValueKey('buy_ring_bamboo')));
      await tester.pump();
      expect(store.equippedRingSkin, 'bamboo', reason: '買了直接裝上');
      expect(store.skinBonusPercent(CoinSource.rings), 5);
      expect(store.skinBonusPercent(CoinSource.balloons), 0, reason: '圈圈造型只加套圈圈');
      await tester.tap(find.byKey(const ValueKey('equip_ring_classic')));
      await tester.pump();
      expect(store.equippedRingSkin, 'classic');
      // 買不起
      final before = store.coins;
      await tester.tap(find.byKey(const ValueKey('buy_ring_neon')));
      await tester.pump();
      expect(store.ownedRingSkins, isNot(contains('neon')));
      expect(store.coins, before);
      expect(tester.takeException(), isNull);
    });

    testWidgets('彈珠台攤商店：買道具、升級裝備、買彈珠造型，加成跟卡背疊加', (tester) async {
      await pumpShop(tester, stall: ShopStall.pinball, saved: {'coins': 9000, 'starter_offer_shown': true});
      expect(find.text('彈珠台攤'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('buy_pinball_bigPockets')));
      await tester.pump();
      expect(store.pinballItemCount(PinballItem.bigPockets), 1);
      expect(store.coins, 9000 - PinballItem.bigPockets.price);

      await tapAndSettle(tester, find.byKey(const ValueKey('tab_pinball_gear')));
      await tester.tap(find.byKey(const ValueKey('upgrade_pinball_magnetPockets')));
      await tester.pump();
      expect(store.pinballGearLevel(PinballGear.magnetPockets), 1);
      expect(find.text('磁鐵洞口  Lv.1 / 3'), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const ValueKey('tab_pinball_skins')));
      final base = store.skinBonusPercent(CoinSource.pinball);
      await tester.tap(find.byKey(const ValueKey('buy_marble_gold')));
      await tester.pump();
      expect(store.equippedMarbleSkin, 'gold');
      expect(store.skinBonusPercent(CoinSource.pinball), base + 8, reason: '卡背加成再加彈珠造型');
      expect(store.marbleSkinBonus(100), 8);
      expect(find.byKey(const ValueKey('marble_skin_gold_used')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('卡背分頁的價格用黃色金幣圖示，不是 🪙 表情符號', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: ShopScreen(
            store: store,
            sounds: sounds,
            purchases: DevPurchaseService(enabled: true),
            stall: ShopStall.cards,
            initialTab: ShopScreen.skinsTab),
      ));
      await tester.pump();
      expect(findCoinText('🪙 ${skinById('fortune').price}'), findsOneWidget);
      expect(find.text('🪙 ${skinById('fortune').price}'), findsNothing);
    });

    testWidgets('儲值分頁在小螢幕不會跑版', (tester) async {
      await pumpShop(tester);
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      await tester.pump();
      expect(tester.takeException(), isNull);
      await scrollToRestore(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('增加收益', () {
    String today() {
      final d = DateTime.now();
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    Future<void> pumpTopUp(WidgetTester tester, {Map<String, Object> saved = const {}}) async {
      await setUpStore(tester, saved);
      await tester.pumpWidget(MaterialApp(
        home: ShopScreen(
          store: store,
          sounds: sounds,
          purchases: DevPurchaseService(enabled: true),
          initialTab: ShopScreen.topUpTab,
          ads: ads,
        ),
      ));
      await tester.pump();
    }

    Future<void> pumpDaily(WidgetTester tester, {Map<String, Object> saved = const {}}) async {
      await setUpStore(tester, saved);
      await tester
          .pumpWidget(MaterialApp(home: DailyScreen(store: store, sounds: sounds, ads: ads, random: Random(1))));
      await tester.pump();
    }

    testWidgets('新手禮包：金幣、每種道具、限定卡背，只能買一次；重置進度保留卡背，恢復購買拿回卡背', (tester) async {
      await pumpTopUp(tester);
      expect(find.byKey(const ValueKey('starter_pack')), findsOneWidget, reason: '儲值分頁最上面');
      final starterTop = tester.getTopLeft(find.byKey(const ValueKey('starter_pack'))).dy;
      expect(starterTop, lessThan(tester.getTopLeft(find.byKey(const ValueKey('month_card'))).dy));
      await tester.tap(find.byKey(const ValueKey('buy_starter_pack')));
      await tester.pump();
      expect(store.coins, starterPackCoins);
      for (final type in ItemType.values) {
        expect(store.itemCount(type), starterPackItemsEach, reason: type.label);
      }
      expect(store.ownedSkins, contains(starterPackSkinId));
      expect(store.starterPackBought, isTrue);
      expect(find.byKey(const ValueKey('starter_pack')), findsNothing, reason: '買過就不再顯示');
      expect(await buyStarterPack(DevPurchaseService(enabled: true), store), isNull, reason: '只能買一次');
      expect(await store.buySkin(skinById(starterPackSkinId)), isFalse, reason: '限定卡背不能用金幣買');

      await store.resetProgress();
      expect(store.coins, 0);
      expect(store.ownedSkins, contains(starterPackSkinId), reason: '真錢買的卡背保留');
      expect(store.starterPackBought, isTrue);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('新手禮包：恢復購買拿回卡背，但不會重發金幣和道具', (tester) async {
      await setUpStore(tester, const {});
      final purchases = DevPurchaseService(enabled: true);
      await purchases.buy(starterPackProductId);
      expect(await restorePurchases(purchases, store), isTrue);
      expect(store.ownedSkins, contains(starterPackSkinId));
      expect(store.starterPackBought, isTrue);
      expect(store.coins, 0);
    });

    testWidgets('商店看廣告領金幣：每次 100，每天 5 次；廣告沒播成功不給', (tester) async {
      await pumpTopUp(tester);
      ads.rewardSucceeds = false;
      await tester.tap(find.byKey(const ValueKey('ad_coins')));
      await tester.pump();
      expect(store.coins, 0);
      expect(find.text('廣告目前無法播放，請稍後再試'), findsOneWidget);
      ads.rewardSucceeds = true;
      for (var i = 0; i < shopAdCoinsPerDay; i++) {
        await tester.tap(find.byKey(const ValueKey('ad_coins')));
        await tester.pump();
      }
      expect(store.coins, shopAdCoins * shopAdCoinsPerDay);
      expect(tester.widget<StreetButton>(find.byKey(const ValueKey('ad_coins'))).onTap, isNull, reason: '次數用完');
      expect(find.textContaining('今天的次數用完了'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('夜市轉盤：每天免費轉一次，看廣告再轉 3 次，轉完明天再來；首頁每日任務有紅點', (tester) async {
      await pumpDaily(tester);
      expect(store.hasClaimableDaily, isTrue, reason: '還有免費轉盤');
      final expected = spinWheel(Random(1));
      await tester.tap(find.byKey(const ValueKey('wheel_free')));
      await tester.pump();
      expect(tester.widget<StreetButton>(find.byKey(const ValueKey('wheel_free'))).onTap, isNull, reason: '轉的時候不能再按');
      await tester.pump(PrizeWheel.spinDuration + const Duration(milliseconds: 100));
      final prize = wheelPrizes[expected];
      if (prize.coins > 0) {
        expect(store.coins, prize.coins);
      } else {
        expect(store.itemCount(prize.item!), 1);
      }
      expect(store.wheelFreeAvailable, isFalse);
      expect(find.textContaining('今天還剩 $wheelAdSpinsPerDay 次'), findsOneWidget);

      for (var i = 0; i < wheelAdSpinsPerDay; i++) {
        await tester.tap(find.byKey(const ValueKey('wheel_ad')));
        await tester.pump();
        await tester.pump(PrizeWheel.spinDuration + const Duration(milliseconds: 100));
      }
      expect(ads.rewardedShown, wheelAdSpinsPerDay);
      expect(find.byKey(const ValueKey('wheel_done')), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('轉盤指針停在抽中的那一格', (tester) async {
      for (var index = 0; index < wheelPrizes.length; index++) {
        final key = GlobalKey<PrizeWheelState>();
        int? stopped;
        await tester.pumpWidget(MaterialApp(
          home: Center(child: PrizeWheel(key: key, size: 200, onStopped: (i) => stopped = i)),
        ));
        key.currentState!.spinTo(index);
        await tester.pump();
        await tester.pump(PrizeWheel.spinDuration + const Duration(milliseconds: 50));
        expect(stopped, index);
        // 轉盤轉了 angle 之後，正上方（指針）對到的格子
        final angle = tester
            .widget<Transform>(find.descendant(of: find.byType(PrizeWheel), matching: find.byType(Transform)).first)
            .transform;
        final rotation = atan2(angle.entry(1, 0), angle.entry(0, 0));
        final slice = 2 * pi / wheelPrizes.length;
        final under = ((-rotation / slice).round() % wheelPrizes.length + wheelPrizes.length) % wheelPrizes.length;
        expect(under, index, reason: '第 $index 格');
      }
    });

    testWidgets('簽到後可以看廣告再領一次（每天一次）', (tester) async {
      await pumpDaily(tester);
      expect(find.byKey(const ValueKey('check_in_double')), findsNothing, reason: '還沒簽到');
      await tester.scrollUntilVisible(find.byKey(const ValueKey('check_in')), 200);
      await tester.tap(find.byKey(const ValueKey('check_in')));
      await tester.pump();
      expect(store.coins, checkInRewards[0]);
      await tester.tap(find.byKey(const ValueKey('check_in_double')));
      await tester.pump();
      expect(store.coins, checkInRewards[0] * 2);
      expect(find.byKey(const ValueKey('check_in_double')), findsNothing, reason: '每天一次');
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('每日任務可以看廣告領雙倍', (tester) async {
      await pumpDaily(tester, saved: {
        'daily_date': today(),
        for (final t in dailyTaskPool) 'daily_p_${t.id}': t.target, // 每個任務剛好完成（目標最高 100，用 99 的話抽到「配對 100 組」那天會失敗）
      });
      final task = store.todayTasks.first;
      await tester.scrollUntilVisible(find.byKey(ValueKey('daily_double_${task.id}')), 200);
      await tester.tap(find.byKey(ValueKey('daily_double_${task.id}')));
      await tester.pump();
      expect(store.coins, task.coins * 2);
      expect(store.isDailyClaimed(task), isTrue);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('全部完成寶箱：5 個任務都領完才能開，送金幣和招財貓；看廣告金幣 ×2；一天一次', (tester) async {
      await pumpDaily(tester, saved: {
        'daily_date': today(),
        for (final t in dailyTaskPool) 'daily_p_${t.id}': t.target, // 每個任務剛好完成（目標最高 100，用 99 的話抽到「配對 100 組」那天會失敗）
      });
      final tasks = store.todayTasks;
      await tester.scrollUntilVisible(find.byKey(const ValueKey('daily_chest')), 200);
      expect(find.byKey(const ValueKey('daily_chest_open')), findsNothing, reason: '任務還沒領完');
      expect(store.dailyTasksClaimed, 0);
      expect(findCoinText('0 / ${tasks.length} 個任務已領・🪙 $dailyChestCoins ＋ 🐱 招財貓'), findsOneWidget);
      for (final t in tasks.skip(1)) {
        await store.claimDaily(t);
      }
      expect(store.canOpenDailyChest, isFalse, reason: '還差 1 個');
      await tester.tap(find.byKey(ValueKey('daily_${tasks.first.id}')));
      await tester.pump();
      expect(store.canOpenDailyChest, isTrue);
      expect(store.hasClaimableDaily, isTrue, reason: '首頁每日任務亮紅點');
      final coins = store.coins;
      final cats = store.itemCount(ItemType.luckyCat);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('daily_chest_double')), 200);
      await tester.tap(find.byKey(const ValueKey('daily_chest_double')));
      await tester.pump();
      expect(store.coins, coins + dailyChestCoins * 2);
      expect(store.itemCount(ItemType.luckyCat), cats + 1);
      expect(find.text('已開啟'), findsOneWidget);
      expect(await store.openDailyChest(), isFalse, reason: '一天一次');
      await tester.pump(const Duration(seconds: 3));
    });

    test('每日挑戰：同一天的種子固定、換日就換；今天的最高分換日歸零', () async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime(2026, 12, 31, 23, 0);
      final store = await ProgressStore.load(clock: () => now);
      expect(store.dailyChallengeSeed, 20261231);
      expect(await store.recordDailyChallenge(5000), 0);
      expect(await store.recordDailyChallenge(3000), 5000, reason: '沒破紀錄不覆蓋');
      expect(store.dailyChallengeBest, 5000);
      expect(store.endlessBest, 0, reason: '不算進大胃王的最高分');
      now = DateTime(2027, 1, 1, 8, 0);
      expect(store.dailyChallengeSeed, 20270101);
      expect(store.dailyChallengeBest, 0, reason: '新的一天重新比');
    });

    testWidgets('每日挑戰：今天的種子出牌，一開始就算玩過；沒有重新開始，結束只能回首頁', (tester) async {
      await setUpStore(tester, const {});
      // 固定在連擊加倍日，分數才不會跟著當天的規則變（吃光日獎勵 ×3）
      store = await ProgressStore.load(clock: () => DateTime(2026, 11, 22, 12));
      final board = FakeLeaderboardService();
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(
            store: store, ads: ads, sounds: sounds, previewSeconds: 0, dailyChallenge: true, leaderboards: board),
      ));
      final first = tableOnScreen(tester);
      expect(EndlessGame(random: Random(store.dailyChallengeSeed)).slots.whereType<Food>().length, first.length);
      expect(store.dailyChallengePlayed, isTrue, reason: '一開始就用掉今天的機會');
      expect(find.byKey(const ValueKey('restart')), findsNothing, reason: '不能重新開始');
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      expect(find.text('今日挑戰結束'), findsOneWidget);
      expect(find.text('再吃一輪'), findsNothing);
      expect(find.text('強化裝備再挑戰'), findsNothing);
      expect(find.byKey(const ValueKey('dialog_close')), findsNothing, reason: '每日挑戰照舊用回到首頁');
      expect(find.byKey(const ValueKey('dialog_leave')), findsOneWidget);
      expect(store.dailyChallengeBest, 600);
      expect(store.endlessBest, 0, reason: '不算進大胃王的最高分');
      expect(board.submitted, [(Leaderboard.daily, 600)]);
    });

    testWidgets('每日挑戰分享：分享成績是文字方格（翻中🟩翻錯🟥＋下載網站），另一顆按鈕分享圖片', (tester) async {
      await setUpStore(tester, const {});
      final share = FakeShareService();
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(
            store: store, ads: ads, sounds: sounds, previewSeconds: 0, dailyChallenge: true, share: share),
      ));
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      await tester.tap(find.byKey(const ValueKey('dialog_share')));
      await tester.pump();
      expect(share.shared, isEmpty, reason: '主要按鈕只分享文字');
      final lines = share.texts.single.split('\n');
      final now = DateTime.now();
      expect(lines.first, '夜市翻牌 每日挑戰 ${now.month}/${now.day} ${store.dailyRule.title}');
      expect(lines[1], startsWith('🏆 ${store.dailyChallengeBest} 分｜🍢 1 組｜🔥 最高'), reason: '分數照今天規則算');
      expect(lines.last, '你能贏我嗎？👉 https://kilik6.github.io/night-market-match/');
      final grid = lines.sublist(2, lines.length - 1).join();
      expect(grid, startsWith('🟩🟥'), reason: '先吃一組，之後一直翻錯');
      expect(grid.replaceAll('🟩', '').replaceAll('🟥', ''), isEmpty);
      expect(lines.sublist(2, lines.length - 1).every((row) => row.runes.length <= 10), isTrue, reason: '一排最多 10 格');

      await tester.tap(find.byKey(const ValueKey('dialog_share_image')));
      await tester.pump();
      expect(share.shared.single.title, '每日挑戰');
      expect(find.text('今日挑戰結束'), findsOneWidget, reason: '視窗還在');
    });

    testWidgets('大胃王結算只有一顆分享按鈕（分享圖）', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
      ));
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      expect(find.byKey(const ValueKey('dialog_share')), findsOneWidget);
      expect(find.byKey(const ValueKey('dialog_share_image')), findsNothing);
    });

    testWidgets('評分提示：大胃王破紀錄、離開時跳', (tester) async {
      await setUpStore(tester, reviewReady);
      final review = FakeReviewService();
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(
            store: store,
            ads: ads,
            sounds: sounds,
            random: Random(1),
            previewSeconds: 0,
            reviews: ReviewPrompter(store: store, service: review, appVersion: () async => 'test')),
      ));
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      await closeEndlessResult(tester);
      expect(review.requested, 1);
    });

    testWidgets('評分提示：沒破紀錄不跳', (tester) async {
      await setUpStore(tester, {...reviewReady, 'endless_best_score': 999999});
      final review = FakeReviewService();
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(
            store: store,
            ads: ads,
            sounds: sounds,
            random: Random(1),
            previewSeconds: 0,
            reviews: ReviewPrompter(store: store, service: review, appVersion: () async => 'test')),
      ));
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      await closeEndlessResult(tester);
      expect(review.requested, 0);
    });

    testWidgets('評分提示：連續簽到第 7 天跳，第 6 天不跳', (tester) async {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1);
      String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      for (final (streak, expected) in [(5, 0), (6, 1)]) {
        await setUpStore(tester, {
          ...reviewReady,
          'checkin_last': key(yesterday),
          'checkin_streak': streak,
          'reminder_asked': true,
        });
        final review = FakeReviewService();
        await tester.pumpWidget(MaterialApp(
          home: DailyScreen(
              store: store,
              sounds: sounds,
              reviews: ReviewPrompter(store: store, service: review, appVersion: () async => 'test')),
        ));
        await tester.tap(find.byKey(const ValueKey('check_in')));
        await tester.pump();
        await tester.pump();
        expect(store.checkInStreak, streak + 1);
        expect(review.requested, expected, reason: '簽到第 ${streak + 1} 天');
        await tester.pump(const Duration(seconds: 3));
      }
    });

    test('每日挑戰：規則照日期輪流，每天都不一樣，五天一輪', () {
      final days = [for (var d = 0; d < 5; d++) dailyRuleFor(DateTime(2026, 11, 20 + d))];
      expect(days.toSet().length, 5);
      expect(dailyRuleFor(DateTime(2026, 11, 25)), days.first);
      expect(dailyRuleFor(DateTime(2026, 11, 20, 23, 59)), dailyRuleFor(DateTime(2026, 11, 20)));
    });

    test('每日挑戰：連續天數，昨天有玩就 +1，斷一天從 1 開始；最長紀錄不會變少；同一天不重複算', () async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime(2026, 11, 20, 9);
      final store = await ProgressStore.load(clock: () => now);
      expect(store.dailyStreak, 0);
      await store.startDailyChallenge();
      await store.startDailyChallenge();
      expect(store.dailyStreak, 1);
      for (var d = 21; d <= 22; d++) {
        now = DateTime(2026, 11, d, 21);
        expect(store.dailyChallengePlayed, isFalse);
        await store.startDailyChallenge();
      }
      expect(store.dailyStreak, 3);
      expect(store.isAchieved(achievements.firstWhere((a) => a.id == 'daily_streak3')), isTrue);
      now = DateTime(2026, 11, 23, 12);
      expect(store.dailyStreak, 3, reason: '今天還沒玩，昨天有玩，連續還在');
      now = DateTime(2026, 11, 24, 12);
      expect(store.dailyStreak, 0, reason: '斷了一天');
      await store.startDailyChallenge();
      expect(store.dailyStreak, 1);
      expect(store.dailyBestStreak, 3);
    });

    test('每日挑戰：連續 30 天的成就送月光常客卡背', () {
      final a = achievements.firstWhere((a) => a.id == 'daily_streak30');
      expect((a.target, a.skinId), (30, 'moonlight'));
      expect(skinById('moonlight').achievementOnly, isTrue);
    });

    test('每日挑戰的遊戲：翻完 40 翻就結束，不能喝酸梅湯；規則會改連擊上限、大胃王時間、吃光獎勵、老闆提示', () {
      // 每一翻都配對成功：桌子不會塞滿，翻到第 40 翻就結束
      final g = EndlessGame(random: Random(3), turnLimit: dailyTurnLimit);
      while (!g.isEnded) {
        if (g.boardCleared) g.nextWave();
        final a = g.slots.indexWhere((f) => f != null);
        final b = g.slots.lastIndexWhere((f) => f == g.slots[a]);
        g.pick(a);
        g.pick(b);
        expect(g.turnsLeft, dailyTurnLimit - g.turns);
      }
      expect(g.outOfTurns, isTrue);
      expect(g.turns, dailyTurnLimit);
      expect(g.turnsLeft, 0);
      expect(g.matches, dailyTurnLimit);
      expect(g.canRevive, isFalse, reason: '翻完了不能喝酸梅湯');
      expect(g.coinsEarned, greaterThan(0));
      expect(EndlessGame(random: Random(1)).turnsLeft, isNull, reason: '大胃王沒有翻數限制');

      expect(DailyRule.comboRush.comboCap, 10);
      expect(DailyRule.feverDay.feverAt, 3);
      expect(DailyRule.clearFeast.clearBonusMultiplier, 3);
      expect(DailyRule.noBoss.bossHints, isFalse);
      expect(DailyRule.quickEye.previewSeconds, 1);
      final noBoss = EndlessGame(random: Random(1), bossHints: false)..consecutiveMisses = 5;
      expect(noBoss.takeBossHint(), isNull);
    });

    testWidgets('每日挑戰畫面：剩幾翻、今日規則，沒有道具列；結算可以看廣告金幣 ×2', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, previewSeconds: 0, dailyChallenge: true),
      ));
      expect(endlessText(tester, 'turns_left'), '剩 $dailyTurnLimit 翻');
      expect(find.byKey(const ValueKey('next_serve')), findsNothing);
      expect(find.byKey(const ValueKey('daily_rule')), findsOneWidget);
      expect(find.text('今日規則：${store.dailyRule.title}'), findsOneWidget);
      expect(find.byKey(const ValueKey('peek')), findsNothing, reason: '不能偷看、不能用道具');
      await eatEndlessPair(tester);
      await settleEndlessEat(tester);
      expect(endlessText(tester, 'turns_left'), '剩 ${dailyTurnLimit - 1} 翻');
      await fillEndlessTable(tester);
      expect(find.text('今日挑戰結束'), findsOneWidget);
      expect(find.textContaining('連續挑戰 1 天'), findsOneWidget);
      final coins = store.coins;
      await tapAndSettle(tester, find.byKey(const ValueKey('dialog_ad')));
      await tester.pump(const Duration(seconds: 1));
      expect(coins, greaterThan(0), reason: '結算時先發一份');
      expect(store.coins, coins * 2, reason: '看完廣告再補一份');
    });

    testWidgets('排行榜：可以用時上面多一個排行榜按鈕，點了打開大胃王的排行榜；不能用時不顯示', (tester) async {
      await setUpStore(tester, const {});
      final board = FakeLeaderboardService();
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(
            store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0, leaderboards: board),
      ));
      await tester.tap(find.byKey(const ValueKey('leaderboard')));
      await tester.pump();
      expect(board.shown, [Leaderboard.endless]);
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      expect(board.submitted, [(Leaderboard.endless, 600)]);

      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
      ));
      expect(find.byKey(const ValueKey('leaderboard')), findsNothing);
    });

    testWidgets('分享成績：大胃王結算視窗有分享按鈕，按了不會關掉視窗', (tester) async {
      await setUpStore(tester, const {});
      final share = FakeShareService();
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0, share: share),
      ));
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      await tester.tap(find.byKey(const ValueKey('dialog_share')));
      await tester.pump();
      expect(share.shared.length, 1);
      final card = share.shared.single;
      expect((card.title, card.score, card.matches, card.allClears, card.isRecord), ('夜市大胃王', 600, 1, 1, true));
      expect(card.message, contains('夜市大胃王吃了 600 分'));
      expect(find.text('新紀錄！吃飽收攤'), findsOneWidget, reason: '視窗還在');
    });

    testWidgets('分享圖：1080×1350 的 PNG', (tester) async {
      final png = await tester.runAsync(() => renderScoreCard(
          const ScoreCard(title: '每日挑戰', score: 128500, matches: 140, bestCombo: 5, allClears: 3, isRecord: true)));
      expect(png!.take(4), [0x89, 0x50, 0x4E, 0x47], reason: 'PNG 檔頭');
      final size = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(Uint8List.fromList(png));
        final frame = await codec.getNextFrame();
        return Size(frame.image.width.toDouble(), frame.image.height.toDouble());
      });
      expect(size, scoreCardSize);
    });

    test('每日提醒：今天 8 點前還有獎勵沒領就今天提醒，否則明天 8 點；內容寫出沒領的東西', () async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime(2026, 11, 20, 10, 0);
      final store = await ProgressStore.load(clock: () => now);
      var r = planReminders(store, now).first;
      expect(r.at, DateTime(2026, 11, 20, reminderHour));
      expect(r.body, contains('簽到獎勵'));
      expect(r.body, contains('免費轉盤'));

      await store.checkIn();
      await store.claimWheel(0, byAd: false);
      r = planReminders(store, now).first;
      expect(r.at, DateTime(2026, 11, 21, reminderHour), reason: '今天都領完了，明天再提醒');

      now = DateTime(2026, 11, 20, 21, 0);
      expect(planReminders(store, now).first.at, DateTime(2026, 11, 21, reminderHour), reason: '過了 8 點就排明天');
      now = DateTime(2026, 12, 31, 22, 0);
      expect(planReminders(store, now).first.at, DateTime(2027, 1, 1, reminderHour), reason: '跨年也對');
    });

    testWidgets('設定：每日提醒開關，要先允許通知；關掉會取消提醒', (tester) async {
      await setUpStore(tester, const {});
      final reminders = FakeReminderService(allow: false);
      await tester.pumpWidget(MaterialApp(
        home: SettingsScreen(
            store: store, sounds: sounds, purchases: DevPurchaseService(enabled: true), reminders: reminders),
      ));
      await tester.tap(find.byKey(const ValueKey('reminder_switch')));
      await tester.pump();
      expect(store.reminderOn, isFalse, reason: '不允許通知就維持關閉');
      expect(find.textContaining('沒有通知權限'), findsOneWidget);

      reminders.allow = true;
      await tester.tap(find.byKey(const ValueKey('reminder_switch')));
      await tester.pump();
      expect(store.reminderOn, isTrue);
      expect(reminders.scheduled, 1);

      await tester.tap(find.byKey(const ValueKey('reminder_switch')));
      await tester.pump();
      expect(store.reminderOn, isFalse);
      expect(reminders.cancelled, 1);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('第一次簽到後問要不要每日提醒，只問一次', (tester) async {
      await setUpStore(tester, const {});
      final reminders = FakeReminderService();
      await tester.pumpWidget(MaterialApp(home: DailyScreen(store: store, sounds: sounds, reminders: reminders)));
      await tester.scrollUntilVisible(find.byKey(const ValueKey('check_in')), 200);
      await tester.tap(find.byKey(const ValueKey('check_in')));
      await tester.pumpAndSettle();
      expect(find.text('每天提醒你簽到？'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('reminder_yes')));
      await tester.pumpAndSettle();
      expect(store.reminderOn, isTrue);
      expect(reminders.scheduled, 1);
      expect(store.reminderAsked, isTrue);
    });

    test('啟動時：沒設定過的玩家預設開啟（不跳詢問）；自己關過、問過、拿不到權限的不動', () async {
      Future<(ProgressStore, FakeReminderService)> start(Map<String, Object> saved, {bool quietAllowed = true}) async {
        SharedPreferences.setMockInitialValues(saved);
        final s = await ProgressStore.load();
        final r = FakeReminderService()..quietAllowed = quietAllowed;
        await startReminders(s, r);
        return (s, r);
      }

      var (s, r) = await start({});
      expect(s.reminderOn, isTrue, reason: '新玩家預設開啟');
      expect((r.quietTried, r.asked, r.scheduled), (1, 0, 1), reason: '不跳系統詢問');

      (s, r) = await start({'reminder_on': false});
      expect((s.reminderOn, r.quietTried, r.scheduled), (false, 0, 0), reason: '自己關掉的不會被打開');

      (s, r) = await start({'reminder_asked': true});
      expect((s.reminderOn, r.quietTried), (false, 0), reason: '問過說不用的不動');

      (s, r) = await start({}, quietAllowed: false);
      expect((s.reminderOn, s.reminderDecided), (false, false), reason: 'Android 13 以上沒權限：先不開，之後再問');

      (s, r) = await start({'reminder_on': true});
      expect((r.quietTried, r.scheduled), (0, 1), reason: '已開的照常重排');
    });

    testWidgets('iOS 安靜通知：第一次簽到時問要不要升級成一般通知；按不用了就關掉提醒', (tester) async {
      for (final yes in [true, false]) {
        await setUpStore(tester, const {'reminder_on': true});
        final reminders = FakeReminderService()..quiet = true;
        await tester.pumpWidget(
            MaterialApp(key: UniqueKey(), home: DailyScreen(store: store, sounds: sounds, reminders: reminders)));
        await tester.scrollUntilVisible(find.byKey(const ValueKey('check_in')), 200);
        await tester.tap(find.byKey(const ValueKey('check_in')));
        await tester.pumpAndSettle();
        expect(find.text('每天提醒你簽到？'), findsOneWidget, reason: '安靜通知的也要問');
        await tester.tap(find.byKey(ValueKey(yes ? 'reminder_yes' : 'reminder_no')));
        await tester.pumpAndSettle();
        if (yes) {
          expect((store.reminderOn, reminders.quiet, reminders.asked), (true, false, 1), reason: '升級成一般通知');
        } else {
          expect((store.reminderOn, reminders.cancelled, reminders.asked), (false, 1, 0), reason: '說不用就關掉');
        }
      }
    });

    testWidgets('一般通知已開：簽到後不再問', (tester) async {
      await setUpStore(tester, const {'reminder_on': true});
      final reminders = FakeReminderService();
      await tester.pumpWidget(MaterialApp(home: DailyScreen(store: store, sounds: sounds, reminders: reminders)));
      await tester.scrollUntilVisible(find.byKey(const ValueKey('check_in')), 200);
      await tester.tap(find.byKey(const ValueKey('check_in')));
      await tester.pumpAndSettle();
      expect(find.text('每天提醒你簽到？'), findsNothing);
    });

    testWidgets('還沒開提醒（Android 13 以上）：玩過第一局回首頁時問一次', (tester) async {
      final reminders = FakeReminderService();
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(
            store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0, reminders: reminders),
      ));
      await tapAndSettle(tester, find.byKey(const ValueKey('settings')));
      await tester.pageBack();
      await settle(tester);
      expect(find.text('每天提醒你簽到？'), findsNothing, reason: '還沒玩過不問');

      await store.addLevelGame();
      await tapAndSettle(tester, find.byKey(const ValueKey('settings')));
      await tester.pageBack();
      await settle(tester);
      expect(find.text('每天提醒你簽到？'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('reminder_yes')));
      expect((store.reminderOn, reminders.asked, reminders.scheduled), (true, 1, 1));

      await tapAndSettle(tester, find.byKey(const ValueKey('settings')));
      await tester.pageBack();
      await settle(tester);
      expect(find.text('每天提醒你簽到？'), findsNothing, reason: '只問一次');
    });

    testWidgets('結算視窗內容很多時：小螢幕不跑版，上面可以捲動，按鈕都看得到、點得到', (tester) async {
      for (final size in const [Size(640, 1136), Size(750, 1334)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        ResultChoice? choice;
        await tester.pumpWidget(MaterialApp(
          home: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async => choice = await showDialog<ResultChoice>(
                  context: context,
                  builder: (_) => ResultDialog(
                    title: '刷新今日最佳！',
                    lines: const [
                      '吃了 41 組，最高 5 連擊',
                      '全部吃光 5 次',
                      '總分 16500',
                      '今天最佳 16500・明天換一盤',
                      '獲得 🪙 83',
                      '🏆 成就達成：小吃通',
                      '🏆 成就達成：吃飽飽',
                    ],
                    adLabel: '看廣告喝酸梅湯，收掉 10 張',
                    primaryLabel: '再吃一輪',
                    leaveLabel: '回到首頁',
                    emphasizeAd: true,
                    upgradeLabel: '強化裝備再挑戰',
                    upgradeHint: '連擊已經衝到上限 ×5！攤車升到 Lv.1，連擊上限提高到 ×6，分數更高（🪙 3000）',
                    onShare: (_) {},
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$size 不跑版');
        final leave = find.byKey(const ValueKey('dialog_leave'));
        expect(tester.getRect(leave).bottom, lessThanOrEqualTo(size.height / 2), reason: '$size 回到首頁在畫面裡');
        await tester.tap(leave);
        await tester.pumpAndSettle();
        expect(choice, ResultChoice.leave, reason: '$size 點得到');
      }
    });

    testWidgets('首頁每日挑戰一天只能玩一次：中途離開以目前分數記錄，回首頁變暗、點了只提示明天再來', (tester) async {
      await pumpHome(tester);
      expect(find.byKey(const ValueKey('play_dot')), findsOneWidget, reason: '今天還沒玩每日挑戰，開始遊戲亮紅點');
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      expect(find.text(store.dailyRule.title), findsOneWidget, reason: '還沒玩時顯示今日規則');
      expect(find.byKey(const ValueKey('daily_challenge_badge')), findsNothing, reason: '還沒有連續天數');
      expect(find.byKey(const ValueKey('daily_challenge_dot')), findsOneWidget, reason: '今天還沒玩，亮紅點');
      await tapAndSettle(tester, find.byKey(const ValueKey('daily_challenge')));
      await eatEndlessPair(tester);
      await settleEndlessEat(tester);
      final score = int.parse(endlessText(tester, 'score'));
      expect(score, greaterThan(0));
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(find.textContaining('每日挑戰一天只能玩一次'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_leave')));
      expect(store.dailyChallengeBest, score, reason: '中途離開也照目前分數記錄');
      expect(find.byKey(const ValueKey('daily_challenge_dot')), findsNothing);
      expect(find.text('今天 $score 分'), findsOneWidget);
      expect(find.text('連續 1 天 🔥'), findsOneWidget, reason: '連續挑戰 1 天');

      await tester.tap(find.byKey(const ValueKey('daily_challenge')));
      await settle(tester);
      expect(find.text('今天的每日挑戰已經玩過了，明天換一盤再來！'), findsOneWidget);
      expect(find.byType(EndlessScreen), findsNothing, reason: '不能再玩');
    });

    testWidgets('大胃王每玩 3 輪播一次插頁廣告；喝過酸梅湯的那輪、買了移除廣告都不播', (tester) async {
      await setUpStore(tester, const {});
      Widget screen() => EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0);
      await tester.pumpWidget(MaterialApp(home: screen()));
      for (var round = 1; round <= 3; round++) {
        await fillEndlessTable(tester);
        await replayEndless(tester, screen);
        expect(ads.interstitialShown, round == 3 ? 1 : 0, reason: '第 $round 輪');
      }
      // 第 6 輪看過喝酸梅湯的廣告：不播
      for (var round = 4; round <= 6; round++) {
        await fillEndlessTable(tester);
        if (round == 6) {
          await tester.tap(find.byKey(const ValueKey('dialog_ad')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await fillEndlessTable(tester);
        }
        await replayEndless(tester, screen);
      }
      expect(ads.interstitialShown, 1, reason: '喝過酸梅湯的那輪不播');

      await store.setAdsRemoved(true);
      for (var round = 7; round <= 9; round++) {
        await fillEndlessTable(tester);
        await replayEndless(tester, screen);
      }
      expect(ads.interstitialShown, 1, reason: '買了移除廣告不播');
    });
  });

  group('強化裝備', () {
    int none(GearType _) => 0;

    test('建議：走透透只差 1～2 組就建議帽子，寫出差幾組和多幾秒', () {
      final advice = adviseGear(levelOf: none, coins: 0, endless: false, pairsLeft: 2, bestCombo: 2)!;
      expect(advice.type, GearType.hat);
      expect(advice.nextLevel, 1);
      expect(advice.cost, GearType.hat.costs[0]);
      expect(advice.message, startsWith('只差 2 組就收攤了！'));
      expect(advice.message, contains('老闆的帽子升到 Lv.1，每局時間 +2 秒'));
      expect(advice.message, isNot(contains('現在就升得起')));
    });

    test('建議：連擊衝到上限就建議攤車', () {
      final advice = adviseGear(levelOf: none, coins: 0, endless: true, bestCombo: 5, comboCap: 5)!;
      expect(advice.type, GearType.cart);
      expect(advice.message, contains('連擊已經衝到上限 ×5！'));
      expect(advice.message, contains('連擊上限提高到 ×6'));
    });

    test('建議：照模式的預設順序，跳過已經升滿的；全部升滿就不建議', () {
      List<GearType> sequence({required bool endless}) {
        final maxed = <GearType>{};
        final out = <GearType>[];
        while (true) {
          final a = adviseGear(levelOf: (t) => maxed.contains(t) ? t.maxLevel : 0, coins: 0, endless: endless);
          if (a == null) return out;
          out.add(a.type);
          maxed.add(a.type);
        }
      }

      // 大胃王不會建議走透透限定的帽子
      expect(sequence(endless: true), [
        GearType.backpack,
        GearType.cart,
        GearType.glasses,
        GearType.lunchBag,
        GearType.favor,
        GearType.abacus,
      ]);
      // 走透透不會建議大胃王限定的裝備
      expect(sequence(endless: false), [GearType.hat, GearType.glasses, GearType.abacus]);
      final abacus = adviseGear(levelOf: (t) => t == GearType.abacus ? 1 : t.maxLevel, coins: 0, endless: true)!;
      expect(abacus.nextLevel, 2);
      expect(abacus.message, contains('金幣再 +10%'));
    });

    test('建議：翻錯很多次就建議老花眼鏡，眼鏡滿了再建議便當袋', () {
      final glasses = adviseGear(levelOf: (_) => 0, coins: 0, endless: false, mistakes: 4)!;
      expect(glasses.type, GearType.glasses);
      expect(glasses.message, startsWith('這一局翻錯了 4 次！'));
      expect(glasses.message, contains('翻牌記憶多 1 秒'));
      final bag =
          adviseGear(levelOf: (t) => t == GearType.glasses ? t.maxLevel : 0, coins: 0, endless: true, mistakes: 3)!;
      expect(bag.type, GearType.lunchBag);
      expect(bag.message, contains('翻錯時連擊只少 1 段'));
    });

    test('建議：大胃王不建議帽子（走透透限定）；金幣夠的時候提示現在就升得起', () {
      final advice = adviseGear(levelOf: none, coins: GearType.backpack.costs[0], endless: true)!;
      expect(advice.type, GearType.backpack);
      expect(advice.message, contains('全部吃光的獎勵再 +10%'));
      expect(advice.message, contains('現在就升得起'));
      expect(adviseGear(levelOf: none, coins: 0, endless: false)!.type, GearType.hat);
      expect(GearType.hat.modeTag, '（走透透限定）');
      expect(GearType.backpack.modeTag, '（大胃王限定）');
      expect(GearType.cart.modeTag, '（大胃王限定）');
      expect(GearType.glasses.modeTag, '');
    });

    testWidgets('走透透時間到：不顯示強化裝備，只留看廣告續命，重新開始是小字', (tester) async {
      await pumpGame(tester, saved: {'coins': GearType.hat.costs[0]});
      await tester.pump(const Duration(seconds: 60));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('時間到了'), findsOneWidget);
      expect(find.byKey(const ValueKey('upgrade_hint')), findsNothing);
      expect(find.byKey(const ValueKey('dialog_upgrade')), findsNothing);
      expect(find.byKey(const ValueKey('dialog_ad')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('dialog_primary')));
      expect(find.text('時間到了'), findsNothing, reason: '重新開始這一攤');
      expect(tester.widget<Text>(find.byKey(const ValueKey('time'))).data, '60');
    });

    testWidgets('大胃王收攤不顯示強化裝備：只留看廣告，離開用右上角 X', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: EndlessScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
      ));
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      expect(find.byKey(const ValueKey('dialog_upgrade')), findsNothing);
      expect(find.byKey(const ValueKey('upgrade_hint')), findsNothing);
      expect(find.byKey(const ValueKey('dialog_ad')), findsOneWidget);
      expect(find.byKey(const ValueKey('dialog_close')), findsOneWidget);
    });

    testWidgets('裝備全部升滿時，不顯示強化裝備', (tester) async {
      await pumpGame(tester, saved: {for (final t in GearType.values) 'gear_${t.name}': t.maxLevel});
      await tester.pump(const Duration(seconds: 70));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('時間到了'), findsOneWidget);
      expect(find.byKey(const ValueKey('dialog_upgrade')), findsNothing);
      expect(find.byKey(const ValueKey('upgrade_hint')), findsNothing);
    });

    testWidgets('時間到視窗在最小螢幕上也放得下', (tester) async {
      await pumpGame(tester, saved: {'coins': 99999});
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      await tester.pump(const Duration(seconds: 60));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      for (final key in ['dialog_ad', 'dialog_primary', 'dialog_close']) {
        expect(tester.getRect(find.byKey(ValueKey(key))).bottom, lessThan(568), reason: '$key 在畫面內');
      }
    });
  });

  group('夜市街與我的攤位', () {
    Finder tip(String text) =>
        find.descendant(of: find.byKey(const ValueKey('tutorial_tip')), matching: find.text(text));

    testWidgets('新手導覽：開始遊戲 → 大胃王 → 手指指著牌，配對成功就走完', (tester) async {
      final events = <String>[];
      // 導覽步驟記成「tutorial_step:步驟」，看得出走過哪幾步
      Economy.debugSink = (name, params) =>
          events.add(params['step'] is String && name == 'tutorial_step' ? '$name:${params['step']}' : name);
      addTearDown(() => Economy.debugSink = null);
      await pumpHome(tester, saved: {'tutorial_done': false}); // 新玩家
      await tester.pump();
      expect(tip('來逛夜市吧！'), findsOneWidget);
      expect(events, ['tutorial_begin']);

      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tester.pump();
      expect(tip('先從「大胃王」開始！'), findsOneWidget);
      expect(tip('來逛夜市吧！'), findsNothing, reason: '換頁後首頁的提示不會留著');
      final endlessCard = tester.getRect(find.byKey(const ValueKey('endless')));
      Rect handRect() => tester.getRect(find.byKey(const ValueKey('tutorial_hand')));
      expect(handRect().center.dx, closeTo(endlessCard.center.dx, endlessCard.width / 2), reason: '指著大胃王');

      await tapAndSettle(tester, find.byKey(const ValueKey('endless')));
      expect(find.byType(EndlessScreen), findsOneWidget);
      expect(tip('翻開兩張一樣的小吃就能吃掉！'), findsOneWidget);
      // 手指指著哪張牌
      int pointed() {
        final at = Offset(handRect().center.dx, handRect().bottom);
        for (var i = 0; i < EndlessGame.capacity; i++) {
          final card = find.byKey(ValueKey('card_$i'));
          if (card.evaluate().isNotEmpty && tester.getRect(card).inflate(8).contains(at)) return i;
        }
        fail('手指沒有指著任何一張牌');
      }

      final first = pointed();
      final tipRect = tester.getRect(find.byKey(const ValueKey('tutorial_tip')));
      expect(tipRect.left, greaterThanOrEqualTo(0), reason: '提示框不超出螢幕');
      expect(tipRect.right, lessThanOrEqualTo(393));
      await tester.tap(find.byKey(ValueKey('card_$first')));
      await tester.pump();
      final second = pointed();
      expect(second, isNot(first), reason: '翻開一張後指另一張一樣的');
      expect(store.tutorialDone, isFalse);

      await tester.tap(find.byKey(ValueKey('card_$second')));
      await settleEndlessEat(tester);
      expect(store.tutorialDone, isTrue, reason: '配對成功（不是翻錯）就走完');
      expect(find.byKey(const ValueKey('tutorial_tip')), findsNothing);
      expect(events.where((e) => e.startsWith('tutorial')), [
        'tutorial_begin',
        'tutorial_step:home_play',
        'tutorial_step:first_endless',
        'tutorial_complete',
      ]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('新手導覽：選玩法頁也指大胃王；每日挑戰不算在導覽裡', (tester) async {
      await pumpHome(tester, saved: {'tutorial_done': false});
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tester.pump();
      expect(tip('先從「大胃王」開始！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('daily_challenge')));
      expect(find.byType(EndlessScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('tutorial_tip')), findsNothing, reason: '每日挑戰不出現導覽');
      await eatEndlessPair(tester);
      expect(store.tutorialDone, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('新手導覽可以跳過；老玩家（有進度）不顯示', (tester) async {
      final events = <String>[];
      Economy.debugSink = (name, _) => events.add(name);
      addTearDown(() => Economy.debugSink = null);
      await pumpHome(tester, saved: {'tutorial_done': false});
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('tutorial_skip')));
      await tester.pump();
      expect(store.tutorialDone, isTrue);
      expect(find.byKey(const ValueKey('tutorial_tip')), findsNothing);
      expect(events, ['tutorial_begin', 'tutorial_skip']);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tester.pump();
      expect(find.byKey(const ValueKey('tutorial_tip')), findsNothing, reason: '跳過後夜市街也不再提示');
    });

    test('首頁導覽：新手導覽走完才排進來；跳過教學、老玩家不會有', () async {
      SharedPreferences.setMockInitialValues({});
      final fresh = await ProgressStore.load();
      expect(fresh.homeTourStep, isNull, reason: '還在新手導覽時不顯示');
      await fresh.finishTutorial();
      expect(fresh.homeTourStep, 0);
      for (var i = 1; i < ProgressStore.homeTourSteps; i++) {
        await fresh.nextHomeTourStep();
        expect(fresh.homeTourStep, i);
      }
      await fresh.nextHomeTourStep();
      expect(fresh.homeTourStep, isNull, reason: '看完就不再出現');

      SharedPreferences.setMockInitialValues({});
      final skipper = await ProgressStore.load();
      await skipper.finishTutorial(skipped: true);
      expect(skipper.homeTourStep, isNull);

      SharedPreferences.setMockInitialValues({'coins': 500});
      expect((await ProgressStore.load()).homeTourStep, isNull, reason: '更新前就在玩的人');
    });

    testWidgets('首頁導覽：依序指星星、金幣、上排、下排，最後按「知道了」結束', (tester) async {
      await pumpHome(tester, saved: {'tutorial_home_tour': 0}, leaderboards: FakeLeaderboardService());
      await tester.pump();
      Rect hand() => tester.getRect(find.byKey(const ValueKey('tutorial_hand')));

      expect(tip('過關拿星星，每攤最多 3 顆，看你能集滿幾顆！'), findsOneWidget);
      expect(hand().center.dx, lessThan(150), reason: '指著左上的星星');
      expect(tester.getRect(find.byKey(const ValueKey('tutorial_tip'))).left, greaterThanOrEqualTo(0),
          reason: '泡泡不超出螢幕左邊');
      expect(find.text('下一步（1/4）'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('tutorial_next')));
      await tester.pump();

      expect(tip('金幣可以買道具、裝潢攤位，按＋可以買金幣'), findsOneWidget);
      final coins = tester.getRect(find.byKey(const ValueKey('top_up')));
      expect(hand().center.dx, greaterThan(250), reason: '指著右上的金幣');
      expect(hand().top, greaterThan(coins.top), reason: '在金幣下面');
      await tapAndSettle(tester, find.byKey(const ValueKey('tutorial_next')));
      await tester.pump();

      expect(tip('商店買道具和卡背，每日任務領金幣，排行榜跟全世界比高分'), findsOneWidget);
      expect(hand().bottom, lessThanOrEqualTo(tester.getRect(find.byKey(const ValueKey('daily'))).top + 4));
      await tapAndSettle(tester, find.byKey(const ValueKey('tutorial_next')));
      await tester.pump();

      expect(tip('圖鑑收集小吃、金魚和金幣收藏，忘了怎麼玩就看玩法說明'), findsOneWidget);
      expect(find.byKey(const ValueKey('tutorial_skip')), findsNothing, reason: '最後一步不用跳過');
      expect(find.text('知道了'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('tutorial_next')));
      await tester.pump();
      expect(find.byKey(const ValueKey('tutorial_tip')), findsNothing);
      expect(store.homeTourStep, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('首頁導覽可以跳過；Android 第 3 步講成就', (tester) async {
      await pumpHome(tester, saved: {'tutorial_home_tour': 2});
      await tester.pump();
      expect(tip('商店買道具和卡背，每日任務領金幣，達成成就拿獎勵'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('tutorial_skip')));
      await tester.pump();
      expect(find.byKey(const ValueKey('tutorial_tip')), findsNothing);
      expect(store.homeTourStep, isNull);
    });

    test('新手導覽：開 App 時決定；已經玩過的人當作看過，導覽途中拿到金幣也不會中斷', () async {
      SharedPreferences.setMockInitialValues({});
      final fresh = await ProgressStore.load();
      expect(fresh.tutorialDone, isFalse);
      await fresh.addCoins(20); // 導覽途中簽到
      expect((await ProgressStore.load()).tutorialDone, isFalse);

      SharedPreferences.setMockInitialValues({'coins': 500});
      expect((await ProgressStore.load()).tutorialDone, isTrue, reason: '更新前就在玩的人');
      SharedPreferences.setMockInitialValues({'clears': 3});
      expect((await ProgressStore.load()).tutorialDone, isTrue);
    });

    Finder introLine(String text) =>
        find.descendant(of: find.byKey(const ValueKey('street_intro_line')), matching: findCoinText(text));

    /// 一格一格往前跑（開場白是一段接一段的計時器）。
    Future<void> run(WidgetTester tester, int ms) async {
      for (var t = 0; t < ms; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    /// 開場白結束後的取名視窗：打名字、按「好」。
    Future<void> nameStall(WidgetTester tester, [String name = '阿嬤的雞排']) async {
      await run(tester, 400);
      await tester.enterText(find.byKey(const ValueKey('stall_name_field')), name);
      await tester.pump();
      await saveStallName(tester);
      await run(tester, 800);
    }

    testWidgets('進場開場白後一定要幫攤位取名：關不掉、空白不能存；沒取完離開，下次進來再問', (tester) async {
      await pumpHome(tester, saved: {'street_intro_seen': false});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tester.tap(find.byKey(const ValueKey('street_intro_skip')));
      await run(tester, 400);
      final field = find.byKey(const ValueKey('stall_name_field'));
      final save = find.byKey(const ValueKey('stall_name_save'));
      expect(field, findsOneWidget, reason: '跳過開場白也要取名');
      expect(find.byKey(const ValueKey('stall_name_cancel')), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await run(tester, 400);
      expect(field, findsOneWidget, reason: '點旁邊關不掉');
      await tester.binding.handlePopRoute();
      await run(tester, 400);
      expect(field, findsOneWidget, reason: '返回鍵關不掉');
      await tester.enterText(field, '   ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await run(tester, 400);
      expect(field, findsOneWidget, reason: '只有空白不算');
      expect(tester.widget<StallDialogButton>(save).onTap, isNull);
      expect(store.mustNameStall, isTrue);

      // 取名途中關掉 App，再打開
      await tester.pumpWidget(const SizedBox());
      await pumpHome(tester, saved: {'stall_name_pending': true});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byKey(const ValueKey('street_intro_skip')), findsNothing);
      expect(field, findsOneWidget, reason: '下次進夜市街再問');
      await nameStall(tester);
      expect(field, findsNothing);
      expect(store.stallName, '阿嬤的雞排');
      expect(store.mustNameStall, isFalse);
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(field, findsNothing, reason: '取好就不再問');
      expect(tester.takeException(), isNull);
    });

    testWidgets('改店名：取過名字後要用招牌重置券；沒有券帶去商店用 NT\$30 買，確認後才扣券', (tester) async {
      await pumpHome(tester, saved: {'stall_name': '阿嬤的雞排', 'coins': 700});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(await store.renameStall('新店名'), isFalse, reason: '沒有券不能改');
      expect(store.stallName, '阿嬤的雞排');

      await tapAndSettle(tester, find.byKey(const ValueKey('street_rename')));
      expect(find.byKey(const ValueKey('stall_name_field')), findsNothing);
      expect(findCoinText('NT\$30'), findsOneWidget, reason: '票券上寫價格');
      await tapAndSettle(tester, find.byKey(const ValueKey('rename_go_shop')));
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('buy_rename_ticket')));
      expect(store.coins, 700, reason: '用真錢買，不扣金幣');
      expect(find.text('招牌重置券（持有 1）'), findsOneWidget);
      Navigator.of(tester.element(find.byType(ShopScreen))).pop();
      await settle(tester);
      await settle(tester);

      // 取消、沒改都不扣券
      await tapAndSettle(tester, find.byKey(const ValueKey('street_rename')));
      expect(findCoinText('改好會用掉 1 張招牌重置券（持有 1 張）'), findsOneWidget);
      expect(tester.widget<StallDialogButton>(find.byKey(const ValueKey('stall_name_save'))).onTap, isNull);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_name_cancel')));
      expect(store.renameTickets, 1);

      // 確認視窗按「再想想」：回去繼續改，字還在
      await tapAndSettle(tester, find.byKey(const ValueKey('street_rename')));
      await tester.enterText(find.byKey(const ValueKey('stall_name_field')), '夜市第一攤');
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_name_save')));
      expect(find.descendant(of: find.byKey(const ValueKey('stall_name_preview')), matching: find.text('夜市第一攤')),
          findsOneWidget,
          reason: '招牌先寫上新名字給玩家看');
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_name_confirm_no')));
      expect(find.text('夜市第一攤'), findsOneWidget);
      expect(store.stallName, '阿嬤的雞排');
      expect(store.renameTickets, 1);
      await saveStallName(tester);
      expect(store.stallName, '夜市第一攤');
      expect(store.renameTickets, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('沒開放內購的版本（Android）：招牌重置券用 10000 金幣買；重設進度不會清掉券', (tester) async {
      await setUpStore(tester, {'stall_name': '阿嬤的雞排', 'coins': 10500});
      await tester.pumpWidget(MaterialApp(
        home: ShopScreen(
            store: store,
            sounds: sounds,
            purchases: const ClosedPurchaseService(),
            ads: ads,
            initialTab: ShopScreen.stallsTab),
      ));
      await settle(tester);
      expect(find.byKey(const ValueKey('buy_rename_ticket')), findsNothing, reason: '券在金幣攤，不在夜市攤位');
      await tapAndSettle(tester, find.byKey(const ValueKey('tab_top_up')));
      expect(findCoinText('🪙 10000'), findsOneWidget);
      expect(find.textContaining('NT\$'), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('buy_rename_ticket')));
      expect(store.coins, 500);
      expect(store.renameTickets, 1);
      await tapAndSettle(tester, find.byKey(const ValueKey('buy_rename_ticket')));
      expect(store.renameTickets, 1, reason: '金幣不夠');
      expect(store.coins, 500);
      await store.resetProgress();
      expect(store.stallName, isNull);
      expect(store.renameTickets, 1);
    });

    testWidgets('進場開場白：主角從牌樓走進來、到攤位前說話，再走去翻牌攤接新手導覽；只播一次', (tester) async {
      await pumpHome(tester, saved: {'tutorial_done': false, 'street_intro_seen': false});
      await tester.tap(find.byKey(const ValueKey('play')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      double playerX() => tester.getCenter(find.byKey(const ValueKey('street_player'))).dx;
      expect(playerX(), lessThan(0), reason: '一開始在畫面外');
      expect(find.byKey(const ValueKey('street_gate_pillar')), findsOneWidget);
      await run(tester, 2000);
      expect(introLine('哇，夜市好熱鬧！'), findsOneWidget);
      final gateX = playerX();
      expect(gateX, greaterThan(0));
      expect(tester.getRect(find.byKey(const ValueKey('street_intro_line'))).left, greaterThanOrEqualTo(0));

      await run(tester, 3700); // 不點也會自己往下
      expect(introLine('這就是我的攤位，\n今天開始準備開店！'), findsOneWidget);
      expect(playerX(), greaterThan(gateX));

      // 點攤位不會走開、也不會進攤位，只換下一句
      await tester.tap(find.byKey(const ValueKey('street_intro_tap')));
      await run(tester, 100);
      expect(introLine('開張要 🪙 200，\n先去翻牌賺金幣吧！'), findsOneWidget);
      expect(tip('先從「大胃王」開始！'), findsNothing, reason: '開場白說完才接導覽');

      await tester.tap(find.byKey(const ValueKey('open_stall')), warnIfMissed: false); // 點下面的面板也是換下一句
      await run(tester, 400);
      expect(tip('先從「大胃王」開始！'), findsNothing, reason: '取好名字才接導覽');
      await nameStall(tester);
      expect(store.stallName, '阿嬤的雞排');
      expect(find.byKey(const ValueKey('street_intro_line')), findsNothing);
      expect(find.byKey(const ValueKey('street_panel_cards')), findsOneWidget);
      expect(tip('先從「大胃王」開始！'), findsOneWidget);
      expect(store.streetIntroSeen, isTrue);

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byKey(const ValueKey('street_intro_skip')), findsNothing, reason: '第二次不再播');
      expect(tester.takeException(), isNull);
    });

    testWidgets('進場開場白可以跳過，直接到翻牌攤', (tester) async {
      await pumpHome(tester, saved: {'street_intro_seen': false});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tester.tap(find.byKey(const ValueKey('street_intro_skip')));
      await nameStall(tester);
      expect(find.byKey(const ValueKey('street_panel_cards')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_intro_line')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_right')));
      expect(find.byKey(const ValueKey('street_panel_fish')), findsOneWidget, reason: '跳過後可以正常走動');
    });

    testWidgets('進場開場白：金幣已經夠的人留在攤位前，可以直接開張', (tester) async {
      await pumpHome(tester, saved: {'street_intro_seen': false, 'coins': 250});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await run(tester, 5600);
      await tester.tap(find.byKey(const ValueKey('street_intro_tap')));
      await run(tester, 100);
      expect(introLine('金幣存夠了，來開張吧！'), findsOneWidget);
      await run(tester, 3000);
      await nameStall(tester);
      expect(find.byKey(const ValueKey('street_intro_skip')), findsNothing);
      expect(find.byKey(const ValueKey('street_panel_mine')), findsOneWidget);
      await tapOpenStall(tester);
      expect(find.byType(StallScreen), findsOneWidget);
    });

    testWidgets('已經開張的人不播進場開場白', (tester) async {
      await pumpHome(tester, saved: {'street_intro_seen': false, 'stall_last': DateTime.now().toIso8601String()});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byKey(const ValueKey('street_intro_skip')), findsNothing);
      expect(find.byKey(const ValueKey('street_panel_mine')), findsOneWidget);
    });

    testWidgets('進場開場白在小螢幕上不跑版；播到一半離開不會出錯', (tester) async {
      await pumpHome(tester, saved: {'street_intro_seen': false});
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await run(tester, 5600);
      final line = tester.getRect(find.byKey(const ValueKey('street_intro_line')));
      expect(line.left, greaterThanOrEqualTo(0));
      expect(line.right, lessThanOrEqualTo(320));
      expect(line.top, greaterThanOrEqualTo(0));
      expect(tester.takeException(), isNull);
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await run(tester, 3000);
      expect(tester.takeException(), isNull);
    });

    testWidgets('減少動態效果時進場不走路，只說開場白', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpHome(tester, saved: {'street_intro_seen': false});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await run(tester, 200);
      expect(introLine('哇，夜市好熱鬧！'), findsOneWidget);
      await run(tester, 8000);
      await nameStall(tester);
      expect(find.byKey(const ValueKey('street_panel_cards')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('開張費：金幣不夠時按鈕帶去翻牌攤；存夠了牌子變「可以開張了！」，付 200 開張', (tester) async {
      await pumpHome(tester, saved: {'coins': 120});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(find.descendant(of: find.byKey(const ValueKey('street_mine_popularity')), matching: find.text('尚未開張')),
          findsOneWidget);
      expect(findCoinText('存到 🪙 200 就能開張（120/200）'), findsOneWidget);
      await tapOpenStall(tester);
      expect(find.byType(StallScreen), findsNothing);
      expect(find.byKey(const ValueKey('street_panel_cards')), findsOneWidget, reason: '去翻牌攤賺金幣');
      expect(store.stallOpened, isFalse);
      expect(await store.openStall(), isFalse, reason: '金幣不夠');
      expect(store.coins, 120);

      await store.addCoins(100);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(find.descendant(of: find.byKey(const ValueKey('street_mine_popularity')), matching: find.text('可以開張了！')),
          findsOneWidget);
      await tapOpenStall(tester);
      expect(find.byType(StallScreen), findsOneWidget);
      expect(store.stallOpened, isTrue);
      expect(store.coins, 20);
    });

    testWidgets('開張動畫：準備中淡出、燈籠亮、煙火彩帶、開張大吉、兩位客人走來，3 秒後進攤位', (tester) async {
      await pumpHome(tester, saved: {'coins': StallStats.openCost});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      double closed() => tester.widget<Opacity>(find.byKey(const ValueKey('street_mine_closed'))).opacity;
      await tester.tap(find.byKey(const ValueKey('open_stall')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(closed(), inExclusiveRange(0, 1), reason: '準備中正在淡出');
      expect(find.byKey(const ValueKey('street_queue_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_queue_1')), findsOneWidget, reason: '兩位客人準備走過來');
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(closed(), 0);
      expect(find.byType(MatchBurst), findsWidgets, reason: '煙火');
      expect(find.byKey(const ValueKey('street_opening_confetti')), findsOneWidget);
      expect(find.text('開張大吉！'), findsOneWidget);
      expect(find.byType(StallScreen), findsNothing, reason: '動畫演完前還在夜市街');

      await tester.tap(find.byKey(const ValueKey('street_dot_cards')), warnIfMissed: false);
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await settle(tester);
      expect(find.byType(StallScreen), findsOneWidget, reason: '演完自動進攤位，中途點別攤不會走開');
      expect(store.coins, 0);
    });

    testWidgets('小螢幕上「開張大吉！」排成一行，不分兩行', (tester) async {
      void oneLine(String key, String label) {
        final text = find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(label));
        expect(text, findsOneWidget);
        final style = tester.widget<Text>(text).style!;
        expect(tester.getSize(text).height, lessThan(style.fontSize! * 1.6), reason: '「$label」排成一行');
        final box = tester.getRect(find.byKey(ValueKey(key)));
        expect(box.left, greaterThanOrEqualTo(0), reason: '「$label」沒有超出螢幕');
        expect(box.right, lessThanOrEqualTo(320));
      }

      await pumpHome(tester, saved: {'coins': StallStats.openCost});
      await smallScreen(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tester.tap(find.byKey(const ValueKey('open_stall')));
      await tester.pump();
      for (var i = 0; i < 18; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      oneLine('street_opening_banner', '開張大吉！');
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('小螢幕上「遊戲攤解鎖囉！」排成一行，不分兩行', (tester) async {
      void oneLine(String key, String label) {
        final text = find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(label));
        expect(text, findsOneWidget);
        final style = tester.widget<Text>(text).style!;
        expect(tester.getSize(text).height, lessThan(style.fontSize! * 1.6), reason: '「$label」排成一行');
        final box = tester.getRect(find.byKey(ValueKey(key)));
        expect(box.left, greaterThanOrEqualTo(0), reason: '「$label」沒有超出螢幕');
        expect(box.right, lessThanOrEqualTo(320));
      }

      await pumpHome(tester, saved: {
        for (var i = 0; i < 4; i++) 'stars_$i': 1,
        'stall_last': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
      });
      await smallScreen(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      var saw = false;
      for (var i = 0; i < 80 && find.byKey(const ValueKey('booth_free_play')).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (!saw && tester.any(find.byKey(const ValueKey('street_booth_banner')))) {
          final o = tester
              .widgetList<Opacity>(
                  find.ancestor(of: find.byKey(const ValueKey('street_booth_banner')), matching: find.byType(Opacity)))
              .first;
          if (o.opacity > 0.9) {
            saw = true;
            oneLine('street_booth_banner', '遊戲攤解鎖囉！');
          }
        }
      }
      expect(saw, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('減少動態效果時開張不播動畫，直接進攤位', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpHome(tester, saved: {'coins': StallStats.openCost});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      expect(find.byType(StallScreen), findsOneWidget);
      expect(find.text('開張大吉！'), findsNothing);
    });

    testWidgets('存夠開張費時，選擇夜市上方的橫幅帶回夜市街的我的攤位', (tester) async {
      await pumpHome(tester, saved: {'coins': 250});
      expect(find.byKey(const ValueKey('play_dot')), findsOneWidget, reason: '首頁亮紅點');
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      await tapAndSettle(tester, find.byKey(const ValueKey('start')));
      await tapAndSettle(tester, find.byKey(const ValueKey('level_open_stall')));
      await settle(tester);
      expect(find.byType(LevelSelectScreen), findsNothing);
      expect(find.byKey(const ValueKey('street_panel_mine')), findsOneWidget);
      expect(findCoinText('🪙 200 開張'), findsOneWidget);
    });

    testWidgets('還沒存夠開張費時選擇夜市沒有橫幅', (tester) async {
      await pumpHome(tester, saved: {'coins': 199});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      await tapAndSettle(tester, find.byKey(const ValueKey('start')));
      expect(find.byKey(const ValueKey('level_open_stall')), findsNothing);
    });

    String twoHoursAgo() => DateTime.now().subtract(const Duration(hours: 2)).toIso8601String();

    Future<void> openStall(WidgetTester tester) async {
      await store.addCoins(StallStats.openCost); // 開張費
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapOpenStall(tester);
    }

    testWidgets('首頁只有開始遊戲和六格木板；三種玩法在夜市街的記憶翻牌攤', (tester) async {
      await pumpHome(tester, saved: fishOpen);
      for (final key in ['endless', 'daily_challenge', 'start']) {
        expect(find.byKey(ValueKey(key)), findsNothing, reason: '$key 不在首頁');
      }
      expect(find.text('開始遊戲'), findsOneWidget);
      for (final key in ['shop', 'daily', 'achievements', 'guide', 'howto', 'settings']) {
        expect(find.byKey(ValueKey(key)), findsOneWidget, reason: '$key 保留在首頁');
      }

      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byType(StreetScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('street_panel_mine')), findsOneWidget, reason: '一進來站在自己的攤位前');
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      for (final key in ['endless', 'daily_challenge', 'start']) {
        expect(find.byKey(ValueKey(key)), findsOneWidget, reason: '翻牌攤裡有 $key');
      }
      expect(tester.takeException(), isNull);

      // 箭頭在攤位下面的石板路上，不蓋到攤位，也沒有超出街景
      final stall = tester.getRect(find.byKey(const ValueKey('street_stall_fish')));
      final street = tester.getRect(find.byKey(const ValueKey('street_scroll')));
      for (final side in ['street_left', 'street_right']) {
        final arrow = tester.getRect(find.byKey(ValueKey(side)));
        expect(arrow.top, greaterThan(stall.bottom), reason: side);
        expect(arrow.bottom, lessThanOrEqualTo(street.bottom), reason: side);
      }
      await tapAndSettle(tester, find.byKey(const ValueKey('street_right')));
      expect(find.byKey(const ValueKey('street_panel_fish')), findsOneWidget);
      expect(find.byKey(const ValueKey('endless')), findsNothing);
      expect(find.byKey(const ValueKey('start_fish')), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_pinball')));
      expect(find.textContaining('彈珠台準備中！你的攤位升到 Lv3 就開幕'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_soonB')));
      expect(find.textContaining('這攤還沒開張'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_right')), findsNothing, reason: '走到街尾沒有右箭頭');

      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(find.byKey(const ValueKey('street_left')), findsNothing, reason: '街口沒有左箭頭');
      expect(findCoinText('存到 🪙 200 就能開張（0/200）'), findsOneWidget, reason: '還沒開張，金幣不夠');

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('我的攤位：客人點雞排，去做菜（炸到金黃、撒三下胡椒）完美出餐拿小費', (tester) async {
      // 剛開張的新玩家分頁還沒解鎖；這裡要切分頁看紅點，當作老玩家
      await pumpHome(tester, saved: {'stall_order_next': '', 'stall_unlock_legacy': true});
      await openStall(tester);
      expect(store.stallFlavors, [CutletFlavor.original]);
      expect(find.byKey(const ValueKey('stall_order')), findsOneWidget, reason: '開張就有客人點餐');
      expect(find.text('客人點了一份原味雞排！'), findsOneWidget);
      expect(find.text('我要一份原味雞排！'), findsOneWidget, reason: '客人頭上說要點的菜');

      expect(findCoinText('成本 🪙 6＋食材 1 份'), findsOneWidget);

      // 剛付完開張費沒錢：不能做，訂單照樣等
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_cook')));
      expect(find.byType(CookingScreen), findsNothing);
      expect(findCoinText('金幣不夠，做這道菜要 🪙 6'), findsOneWidget);
      expect(store.stallOrder, isNotNull);

      await store.addCoins(100);
      final stock = store.stallStock;
      final queue = find.byWidgetPredicate((w) =>
          w.key is ValueKey<String> &&
          ((w.key! as ValueKey<String>).value.startsWith('stall_customer_') ||
              (w.key! as ValueKey<String>).value == 'stall_passerby'));
      final before = queue.evaluate().length;
      expect(before, greaterThan(0));
      // 在別的分頁時，有客人在等就亮紅點
      expect(find.byKey(const ValueKey('stall_dot_manage')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_decor')));
      expect(find.byKey(const ValueKey('stall_dot_manage')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_manage')));
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_cook')));
      expect(find.byType(CookingScreen), findsOneWidget);
      expect(find.text('第 1/2 步'), findsOneWidget);

      // 畫面每格最多算 0.05 秒，要一格一格推
      Future<void> run(double seconds) async {
        for (var i = 0; i < (seconds / 0.05).round(); i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await tester.tap(find.byKey(const ValueKey('cook_fry')));
      await run(3.8);
      await tester.tap(find.byKey(const ValueKey('cook_lift')));
      await tester.pump();
      expect(find.text('完美！'), findsOneWidget);
      await tester.pump(CookingScreen.judgePause);
      await tester.pump();
      expect(find.text('第 2/2 步'), findsOneWidget);

      // 胡椒罐從中間開始擺，每 1.3 秒回到中間
      for (var i = 0; i < PepperRules.shakes; i++) {
        await tester.tap(find.byKey(const ValueKey('cook_shake_pepper')));
        await tester.pump();
        if (i == 0) {
          expect(find.text('撒中！'), findsOneWidget);
          await run(1);
          expect(find.text('撒中！'), findsNothing, reason: '「撒中！」一會兒就收掉');
          await run(PepperRules.period - 1);
          continue;
        }
        if (i < PepperRules.shakes - 1) await run(PepperRules.period);
      }
      await tester.pump(CookingScreen.judgePause);
      await tester.pumpAndSettle();
      expect(find.text('完美出餐！'), findsOneWidget);
      expect(findCoinText('小費 🪙 30'), findsOneWidget, reason: 'Lv.1 每份 3，完美 10 倍');
      expect(findCoinText('成本 −🪙 6（食材 1 份）'), findsOneWidget);
      expect(findCoinText('收下，淨賺 🪙 24'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('dialog_primary')));
      for (var i = 0; i < 20 && find.byKey(const ValueKey('stall_serving')).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('stall_serving')), findsOneWidget, reason: '回攤位把雞排遞給客人');
      expect(find.byKey(const ValueKey('stall_served_food')), findsOneWidget);
      for (var i = 0; i < 30 && find.text('謝謝老闆！好香～').evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('謝謝老闆！好香～'), findsOneWidget, reason: '客人接到雞排道謝');
      // 攤位頁本來就有一直在跑的動畫，pumpAndSettle 等不完，直接把出餐動畫的時間跑完
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(find.byKey(const ValueKey('stall_serving')), findsNothing, reason: '客人往左走掉');
      expect(queue.evaluate().length, before - 1, reason: '走掉的不回來，只剩後面的客人');
      if (before > 1) expect(find.byKey(const ValueKey('stall_customer_0')), findsOneWidget, reason: '後面的往前補');
      expect(find.byType(StallScreen), findsOneWidget);
      expect(store.coins, 124);
      expect(store.stallStock, stock - 1);
      // 後面的小男生補上來，馬上點他自己的單：喊的和卡片上的是同一張
      await tester.pump();
      final second = store.stallOrder!;
      expect(find.text(second.speech), findsOneWidget);
      expect(find.text('客人點了${second.portions}${second.name}！'), findsOneWidget);

      // 回到夜市街：再演一次把雞排遞給客人，客人道謝後往左走掉，不再回來
      await tester.pageBack();
      for (var i = 0; i < 30 && find.byKey(const ValueKey('street_thanks')).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('street_serving')), findsOneWidget, reason: '回到街上把雞排遞給客人');
      expect(find.byKey(const ValueKey('street_served_food')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_thanks')), findsOneWidget, reason: '客人接到雞排道謝');
      for (var i = 0; i < 45; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('street_serving')), findsNothing, reason: '客人走掉了');
      expect(find.byKey(const ValueKey('street_queue_waiting')), findsOneWidget, reason: '下一位走過來等他的菜');
      expect(store.coins, 124, reason: '只是動畫，不會重複給錢');
    });

    /// 直接打開做菜畫面，炸完進到撒粉那一步。
    Future<void> cookToPowder(WidgetTester tester, List<CutletFlavor> flavors) async {
      await pumpHome(tester, saved: {
        'coins': 100,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_flavors': ['original', 'spicy', 'cheese'],
        'stall_stock': 30,
        'stall_order_food': 'chicken_cutlet',
        'stall_order_flavors': flavors.map((f) => f.name).toList(),
        'stall_order_queue': 1,
        'stall_order_until': DateTime.now().add(const Duration(minutes: 20)).toIso8601String(),
      });
      await openStall(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_cook')));
      await tester.tap(find.byKey(const ValueKey('cook_fry')));
      for (var i = 0; i < 76; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.tap(find.byKey(const ValueKey('cook_lift')));
      await tester.pump();
      await tester.pump(CookingScreen.judgePause);
      await tester.pump();
    }

    testWidgets('做雞排：有好幾種口味時先拿粉罐，拿對了才開始撒', (tester) async {
      await cookToPowder(tester, [CutletFlavor.spicy]);
      expect(find.text('香辣雞排'), findsOneWidget);
      expect(find.text('客人要「香辣雞排」，拿哪一罐？'), findsOneWidget);
      expect(find.byKey(const ValueKey('cook_can_plum')), findsNothing, reason: '沒上架的口味沒有粉罐');
      expect(find.byKey(const ValueKey('cook_shake_pepper')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('cook_can_spicy')));
      await tester.pump();
      for (var i = 0; i < PepperRules.shakes; i++) {
        await tester.tap(find.byKey(const ValueKey('cook_shake_pepper')));
        await tester.pump();
        for (var t = 0; t < 26 && i < PepperRules.shakes - 1; t++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }
      await tester.pump(CookingScreen.judgePause);
      await tester.pumpAndSettle();
      expect(find.text('完美出餐！'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('點兩份就炸兩次、口味各自不同；做完一份離開，回來從第二份接著做', (tester) async {
      await cookToPowder(tester, [CutletFlavor.original, CutletFlavor.spicy]);
      final coins = store.coins;
      Future<void> wrongCan() async {
        // 故意拿錯，最快做完一份
        await tester.tap(find.byKey(const ValueKey('cook_can_cheese')));
        await tester.pump();
        await tester.pump(CookingScreen.judgePause);
        await tester.pump();
      }

      expect(find.text('第 1/2 份・第 2/2 步'), findsOneWidget);
      expect(find.text('原味雞排'), findsOneWidget);
      await wrongCan();
      expect(store.stallOrderGrades, [CookGrade.good]);
      expect(find.text('第 2/2 份・第 1/2 步'), findsOneWidget, reason: '重新下鍋');
      expect(find.text('香辣雞排'), findsOneWidget, reason: '第二份是別的口味');
      expect(store.coins, coins, reason: '全部做完才結算');

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(find.byType(CookingScreen), findsNothing);
      expect(find.text('已炸好 1/2 份'), findsOneWidget);
      expect(find.byKey(const ValueKey('stall_order_flavors')), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const ValueKey('stall_cook')));
      expect(find.text('第 2/2 份・第 1/2 步'), findsOneWidget, reason: '接著做');
      await tester.tap(find.byKey(const ValueKey('cook_fry')));
      for (var i = 0; i < 76; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.tap(find.byKey(const ValueKey('cook_lift')));
      await tester.pump();
      await tester.pump(CookingScreen.judgePause);
      await tester.pump();
      await wrongCan();
      await tester.pumpAndSettle();
      expect(find.text('完美 0 份・不錯 2 份・失手 0 份'), findsOneWidget);
      expect(findCoinText('小費 🪙 36'), findsOneWidget, reason: '每份 18');
      expect(findCoinText('成本 −🪙 12（食材 2 份）'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('做雞排：拿錯粉罐這一步就失手', (tester) async {
      await cookToPowder(tester, [CutletFlavor.cheese]);
      await tester.tap(find.byKey(const ValueKey('cook_can_original')));
      await tester.pump();
      expect(find.text('拿錯了！客人要的是起司'), findsOneWidget);
      await tester.pump(CookingScreen.judgePause);
      await tester.pumpAndSettle();
      expect(find.text('出餐囉！'), findsOneWidget, reason: '炸得完美＋拿錯粉＝不錯');
      expect(tester.takeException(), isNull);
    });

    testWidgets('我的攤位：第一次進來就開張，先免費上架原味雞排；還沒有收入不能領', (tester) async {
      await pumpHome(tester, saved: {
        'foods': ['grilled_squid']
      });
      await openStall(tester);
      expect(find.byType(StallScreen), findsOneWidget);
      expect(store.stallOpened, isTrue);
      expect(store.stallFlavors, [CutletFlavor.original]);
      expect(find.byKey(const ValueKey('stall_normal')), findsOneWidget, reason: '剛開張普普通通');
      expect(find.text('普普通通'), findsOneWidget);
      expect(tester.widget<CoinText>(find.byKey(const ValueKey('coins'))).text, '🪙 0', reason: '右上角金幣是 0');
      expect(tester.widget<CoinText>(find.byKey(const ValueKey('stall_pending'))).text, '🪙 0', reason: '攤位收入是 0');

      await tapAndSettle(tester, find.byKey(const ValueKey('stall_collect')));
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_collect_ad')));
      expect(ads.rewardedShown, 0, reason: '沒有收入時按鈕不能按');
      expect(store.coins, 0);
      expect(tester.takeException(), isNull);
    });

    /// 已經開張的攤位：從夜市街走進去。
    Future<void> enterOpenedStall(WidgetTester tester) async {
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
    }

    String dateKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    final flagTops = <int, double>{};
    for (final level in [10, 13, 30]) {
      testWidgets('多層樓外觀：擂台小旗子跟著屋頂往上（Lv.$level）', (tester) async {
        await pumpHome(tester, saved: {
          ...boothsOpened,
          'stall_last': DateTime.now().toIso8601String(),
          'stall_menu': ['chicken_cutlet'],
          'stall_stock': 0,
          'stall_level': level,
        });
        await tapAndSettle(tester, find.byKey(const ValueKey('play')));
        await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
        flagTops[level] = tester.getTopLeft(find.byKey(const ValueKey('street_rival_on'))).dy;
        if (level == 13) expect(flagTops[13], flagTops[10], reason: '老字號店舖的屋頂比旗子低，不用移');
        if (level == 30) expect(flagTops[30], lessThan(flagTops[10]! - 30), reason: '雞排總部的旗子跟著屋頂往上');
        await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('隔壁攤擂台：攤位頁有本週擂台卡片，夜市街攤位旁插小旗子', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_stock': 0,
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(find.byKey(const ValueKey('street_rival_on')), findsOneWidget, reason: '還沒有收入，擂台中');
      expect(find.text('⚔️ 擂台中'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));

      final week = store.rivalWeek!;
      expect(find.byKey(const ValueKey('rival_card')), findsNothing, reason: '擂台收在自己的分頁');
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_rival')));
      expect(find.byKey(const ValueKey('rival_card')), findsOneWidget);
      expect(find.text('本週擂台：${['雞排阿伯', '冰店阿嬤', '魷魚哥', '珍奶妹'][week.index % 4]}'), findsOneWidget);
      expect(findCoinText('再賣 ${week.portionsToNext()} 份雞排就能拿🥉 雖敗猶榮（🪙 100）'), findsOneWidget);
      expect(find.byKey(const ValueKey('rival_champion')), findsNothing);
      for (final t in ['bronze', 'silver', 'gold']) {
        expect(find.byKey(ValueKey('rival_medal_$t')), findsOneWidget);
      }
      expect(find.byKey(const ValueKey('rival_owner_me')), findsOneWidget, reason: '左邊是我的攤位');
      expect(find.byKey(const ValueKey('rival_owner_rival')), findsOneWidget, reason: '右邊是對手的攤位');
      expect(find.byKey(const ValueKey('rival_crowd_me_0')), findsNothing, reason: '還沒有收入，攤前沒有客人');
      expect(find.byKey(const ValueKey('rival_result')), findsNothing, reason: '沒有上週結果不跳結算');
      expect(tester.takeException(), isNull);
    });

    testWidgets('隔壁攤擂台：上週的結果一進攤位就跳出來，領獎拿金幣，大勝這週掛稱號', (tester) async {
      final now = DateTime.now();
      final lastMonday = RivalWeek.mondayOf(now).subtract(const Duration(days: 7));
      final last = DateTime(lastMonday.year, lastMonday.month, lastMonday.day);
      await pumpHome(tester, saved: {
        'coins': 10,
        'stall_last': now.toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_stock': 0,
        'stall_rival_week': dateKey(RivalWeek.mondayOf(now)),
        'stall_rival_start': RivalWeek.mondayOf(now).toIso8601String(),
        'stall_rival_base': 0,
        'stall_rival_price': 3,
        'stall_rival_done_week': dateKey(last),
        'stall_rival_done_start': last.toIso8601String(),
        'stall_rival_done_price': 3,
        'stall_rival_done_earned': 2000,
      });
      await enterOpenedStall(tester);
      expect(find.byKey(const ValueKey('rival_result')), findsOneWidget);
      expect(find.text('上週擂台結果'), findsOneWidget);
      expect(find.text('🥇 大勝'), findsOneWidget);
      expect(findCoinText('🪙 2000'), findsOneWidget);
      final rival = RivalWeek(weekStart: last, start: last, price: 3, earned: 0).rival;
      expect(findCoinText('🪙 ${rival.portions * 3}'), findsOneWidget, reason: '對手停在小贏的目標，每份 3');

      await tapAndSettle(tester, find.byKey(const ValueKey('rival_claim')));
      expect(find.byKey(const ValueKey('rival_result')), findsNothing);
      expect(store.coins, 510);
      expect(findCoinText('領到擂台獎勵 🪙 500！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_rival')));
      expect(find.byKey(const ValueKey('rival_champion')), findsOneWidget);
      expect(store.rivalResult, isNull);

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      expect(find.byKey(const ValueKey('rival_result')), findsNothing, reason: '領過就不再跳');
      expect(tester.takeException(), isNull);
    });

    testWidgets('隔壁攤擂台：沒達標也會告訴你，按「好，下週再來」不給金幣', (tester) async {
      final now = DateTime.now();
      final lastMonday = RivalWeek.mondayOf(now).subtract(const Duration(days: 7));
      final last = DateTime(lastMonday.year, lastMonday.month, lastMonday.day);
      await pumpHome(tester, saved: {
        'coins': 10,
        'stall_last': now.toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_stock': 0,
        'stall_rival_done_week': dateKey(last),
        'stall_rival_done_start': last.toIso8601String(),
        'stall_rival_done_price': 3,
        'stall_rival_done_earned': 30,
      });
      await enterOpenedStall(tester);
      expect(find.text('這次沒達標，下週再拚！'), findsOneWidget);
      final rival = RivalWeek(weekStart: last, start: last, price: 3, earned: 0).rival;
      expect(findCoinText('差 🪙 ${rival.portions * 3 - 30} 就追上${rivalName(rival)}了！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('rival_claim')));
      expect(store.coins, 10);
      expect(store.rivalResult, isNull);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_rival')));
      expect(find.byKey(const ValueKey('rival_card')), findsOneWidget);
    });

    testWidgets('隔壁攤擂台：卡片在小螢幕上不跑版', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_stock': 0,
        'stall_income_total': 99999,
        'stall_rival_week': dateKey(RivalWeek.mondayOf(DateTime.now())),
        'stall_rival_start': RivalWeek.mondayOf(DateTime.now()).toIso8601String(),
        'stall_rival_base': 0,
        'stall_rival_price': 8,
      });
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      await tester.pump();
      await enterOpenedStall(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_rival')));
      final card = tester.getRect(find.byKey(const ValueKey('rival_card')));
      expect(card.right, lessThanOrEqualTo(320));
      expect(findCoinText('大勝！下週一來領 🪙 500'), findsOneWidget);
      // 另外兩個分頁在小螢幕上也不跑版
      for (final tab in ['decor', 'manage']) {
        await tapAndSettle(tester, find.byKey(ValueKey('stall_tab_$tab')));
        expect(find.byKey(ValueKey('stall_page_$tab')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    /// 開一個按鈕，按了跳出警察小遊戲；回傳小遊戲的結果和兩個 callback 有沒有被叫到。
    Future<Future<({bool? result, int escaped, int caught})> Function()> pumpPoliceGame(WidgetTester tester,
        {Future<bool> Function()? onReopen}) async {
      bool? result;
      var escaped = 0;
      var caught = 0;
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            key: const ValueKey('go'),
            onPressed: () async => result = await showPoliceGame(
              context,
              flavors: const [CutletFlavor.spicy, CutletFlavor.plum],
              seconds: StallEventRules.policeSeconds,
              onEscaped: () async => escaped++,
              onCaught: () async {
                caught++;
                return 40;
              },
              onReopen: onReopen,
            ),
            child: const Text('go'),
          ),
        ),
      ));
      return () async => (result: result, escaped: escaped, caught: caught);
    }

    testWidgets('突發事件：警察來了，限時內把 6 樣東西都點掉就躲過，拿機靈獎', (tester) async {
      await setUpStore(tester, const {});
      final state = await pumpPoliceGame(tester);
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('go')));
      expect(find.byKey(const ValueKey('police_game')), findsOneWidget);
      expect(find.text('快把 6 樣東西收進推車！'), findsOneWidget);
      // 收的是擺攤的東西：油鍋、紙袋雞排、兩種口味的雞排和粉罐
      final cutlets = tester.widgetList<FlavorCutlet>(
          find.descendant(of: find.byKey(const ValueKey('police_game')), matching: find.byType(FlavorCutlet)));
      expect(cutlets.map((c) => c.flavor).toSet(), {CutletFlavor.spicy, CutletFlavor.plum});
      for (final art in ['wok', 'cutlet_bag', 'powder_spicy', 'powder_plum']) {
        expect(find.image(AssetImage('assets/street/$art.png')), findsOneWidget, reason: art);
      }
      double scaleOf(int i) => tester
          .widget<AnimatedScale>(
              find.ancestor(of: find.byKey(ValueKey('police_item_$i')), matching: find.byType(AnimatedScale)))
          .scale;
      await tester.tap(find.byKey(const ValueKey('police_item_2')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(scaleOf(2), 0, reason: '點到的收走');
      expect(scaleOf(0), 1);
      expect(find.byKey(const ValueKey('police_flying_2')), findsOneWidget, reason: '飛進推車');
      expect(find.text('1/6'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 320));
      await tester.pump();
      expect(find.byKey(const ValueKey('police_flying_2')), findsNothing, reason: '落進推車了');
      for (var i = 0; i < StallEventRules.policeItems; i++) {
        if (i == 2) continue; // 已經收走了
        await tester.tap(find.byKey(ValueKey('police_item_$i')));
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect((await state()).escaped, 1, reason: '點完當下就算躲過，不用等動畫');
      // 推走攤車 → 警察追進來撲空 → 掉頭走掉
      var lost = false;
      for (var i = 0; i < 52; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (i == 8) expect(find.byKey(const ValueKey('police_chase')), findsOneWidget);
        lost = lost || find.byKey(const ValueKey('police_lost')).evaluate().isNotEmpty;
      }
      expect(lost, isTrue, reason: '咦？人呢？');
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('police_escaped')), findsOneWidget);
      expect(find.text('機靈獎'), findsOneWidget);
      expect(findCoinText('+🪙 10'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      final r = await state();
      expect(r.result, isTrue);
      expect((r.escaped, r.caught), (1, 0));
    });

    testWidgets('突發事件：警察小遊戲在小螢幕不用捲動，6 樣都點得到', (tester) async {
      await setUpStore(tester, const {});
      await pumpPoliceGame(tester);
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      tester.view.devicePixelRatio = 3;
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('go')));
      expect(tester.getRect(find.byKey(const ValueKey('police_item_5'))).bottom, lessThanOrEqualTo(550));
      expect(tester.getRect(find.byKey(const ValueKey('police_cart'))).bottom, lessThanOrEqualTo(550),
          reason: '推車也看得到');
      expect(tester.takeException(), isNull);
      for (var i = 0; i < StallEventRules.policeItems; i++) {
        await tester.tap(find.byKey(ValueKey('police_item_$i')));
      }
      await settle(tester);
      await settle(tester);
      final scene = find.byKey(const ValueKey('police_chase_skip'));
      expect(tester.getRect(scene).bottom, lessThanOrEqualTo(550));
      await tapAndSettle(tester, scene);
      expect(find.byKey(const ValueKey('police_escaped')), findsOneWidget, reason: '點一下跳過動畫');
    });

    testWidgets('突發事件：時間到沒收完就被抓，沒收收入、暫停營業', (tester) async {
      await setUpStore(tester, const {});
      final state = await pumpPoliceGame(tester);
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('go')));
      await tester.tap(find.byKey(const ValueKey('police_item_0')));
      await tester.pump(const Duration(seconds: StallEventRules.policeSeconds));
      await settle(tester);
      expect(find.byKey(const ValueKey('police_caught')), findsOneWidget);
      expect(find.text('被沒收'), findsOneWidget);
      expect(findCoinText('-🪙 40'), findsOneWidget);
      expect(find.text('暫停營業 20 分鐘，先休息一下吧'), findsOneWidget);
      expect(find.byKey(const ValueKey('police_reopen_ad')), findsNothing, reason: '沒給 onReopen 就不顯示看廣告');
      expect(find.byKey(const ValueKey('police_item_1')), findsNothing, reason: '結束後換成結果，不能再點');
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      final r = await state();
      expect(r.result, isFalse);
      expect((r.escaped, r.caught), (0, 1));
    });

    testWidgets('突發事件：被抓後可以看廣告馬上復業；廣告沒看完就照樣暫停', (tester) async {
      await setUpStore(tester, const {});
      var earned = false;
      var asked = 0;
      final state = await pumpPoliceGame(tester, onReopen: () async {
        asked++;
        return earned;
      });
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('go')));
      await tester.pump(const Duration(seconds: StallEventRules.policeSeconds));
      await settle(tester);
      expect(find.text('▶ 看廣告，馬上復業'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('police_reopen_ad')));
      expect(asked, 1);
      expect(find.byKey(const ValueKey('police_reopen_ad')), findsOneWidget, reason: '沒看完廣告，按鈕還在');
      earned = true;
      await tapAndSettle(tester, find.byKey(const ValueKey('police_reopen_ad')));
      expect(asked, 2);
      expect(find.byKey(const ValueKey('police_reopen_ad')), findsNothing);
      expect(find.text('復業了！客人又上門囉'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      expect((await state()).caught, 1, reason: '沒收照樣扣');
    });

    testWidgets('突發事件：觀光團、網紅的通知', (tester) async {
      await setUpStore(tester, const {});
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Column(children: [
            TextButton(
                key: const ValueKey('tour'),
                onPressed: () => showStallEventNotice(context, StallEvent.tourGroup, portions: 10, coins: 30),
                child: const Text('tour')),
            TextButton(
                key: const ValueKey('soldout'),
                onPressed: () => showStallEventNotice(context, StallEvent.tourGroup),
                child: const Text('soldout')),
            TextButton(
                key: const ValueKey('star'),
                onPressed: () => showStallEventNotice(context, StallEvent.influencer),
                child: const Text('star')),
          ]),
        ),
      ));
      await tapAndSettle(tester, find.byKey(const ValueKey('tour')));
      expect(find.text('賣出 10 份'), findsOneWidget);
      expect(findCoinText('+🪙 30'), findsOneWidget);
      expect(find.text('收入放進攤位了，記得去領！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      await tapAndSettle(tester, find.byKey(const ValueKey('soldout')));
      expect(find.text('可惜食材賣完了…快去翻牌補貨！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      await tapAndSettle(tester, find.byKey(const ValueKey('star')));
      expect(find.text('客人加倍'), findsOneWidget);
      expect(find.text('2 小時'), findsOneWidget);
      expect(find.byKey(const ValueKey('event_photo')), findsOneWidget, reason: '拍到玩家的攤車');
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      expect(find.byKey(const ValueKey('event_influencer')), findsNothing);

      // 小螢幕：「好」不用捲動就按得到
      tester.view.physicalSize = const Size(320 * 3, 568 * 3);
      tester.view.devicePixelRatio = 3;
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('star')));
      expect(tester.getRect(find.byKey(const ValueKey('event_ok'))).bottom, lessThanOrEqualTo(556));
      expect(tester.takeException(), isNull);
    });

    /// 開張 4 天、還沒領 100 金幣的攤位，進夜市街會發生指定的事件。
    Map<String, Object> raidSave() => {
          'coins': 0,
          'stall_last': DateTime.now().toIso8601String(),
          'stall_opened_at': DateTime.now().subtract(const Duration(days: 4)).toIso8601String(),
          'stall_menu': ['chicken_cutlet', 'bubble_tea'],
          'stall_event_day': '',
          'stall_stock': 0,
          'stall_pending': 100,
        };

    Future<void> runFor(WidgetTester tester, int ms) async {
      for (var t = 0; t < ms; t += 100) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('突發事件：警察在夜市街閃警燈跑過來，躲過了就抓頭走掉', (tester) async {
      StreetScreen.debugForceEvent = StallEvent.police;
      addTearDown(() => StreetScreen.debugForceEvent = null);
      await pumpHome(tester, saved: raidSave());
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await runFor(tester, 600);
      expect(find.byKey(const ValueKey('street_siren')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_police_running')), findsOneWidget);
      expect(sounds.played, contains(Sfx.siren));
      expect(find.byKey(const ValueKey('street_player_panic')), findsOneWidget, reason: '主角嚇到');
      expect(find.byKey(const ValueKey('street_right')), findsNothing, reason: '事件中不能走動');
      await tester.tap(find.byKey(const ValueKey('open_stall')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(StallScreen), findsNothing, reason: '事件中不能進攤位');
      final start = tester.getCenter(find.byKey(const ValueKey('street_police'))).dx;
      await runFor(tester, 1900);
      expect(tester.getCenter(find.byKey(const ValueKey('street_police'))).dx, lessThan(start), reason: '從右邊跑過來');
      expect(find.text('嗶嗶！這裡不能擺攤！'), findsOneWidget);
      expect(sounds.played, contains(Sfx.whistle));
      expect(find.byKey(const ValueKey('street_police_arrived')), findsOneWidget, reason: '停下來站好吹哨');
      expect(find.byKey(const ValueKey('street_passerby_shout')), findsWidgets, reason: '靠近的路人喊一聲');
      expect(find.byKey(const ValueKey('street_dot_mine')), findsOneWidget);
      await runFor(tester, 1300);
      expect(find.byKey(const ValueKey('police_game')), findsOneWidget);

      for (var i = 0; i < StallEventRules.policeItems; i++) {
        await tester.tap(find.byKey(ValueKey('police_item_$i')));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(sounds.played.where((s) => s == Sfx.flip).length, greaterThanOrEqualTo(StallEventRules.policeItems));
      await runFor(tester, 1000);
      await tapAndSettle(tester, find.byKey(const ValueKey('police_chase_skip')));
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      expect(find.byKey(const ValueKey('street_police')), findsNothing, reason: '警察在動畫裡就撲空走掉了');
      expect(find.text('嘿嘿，跑得快！'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_player_smug')), findsOneWidget, reason: '躲過了很得意');
      expect(find.byKey(const ValueKey('street_passerby_shout')), findsNothing, reason: '警察走了，路人回去逛');
      expect(find.byKey(const ValueKey('street_siren')), findsNothing);
      expect(store.coins, 10);
      expect(store.stallPausedUntil, isNull);
      await runFor(tester, 800);
      expect(find.byKey(const ValueKey('street_right')), findsOneWidget, reason: '事件結束可以走動');
      await runFor(tester, 2000);
      expect(find.byKey(const ValueKey('street_player_normal')), findsOneWidget, reason: '過一下子恢復笑臉');
      expect(find.byKey(const ValueKey('street_player_line')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('突發事件：在夜市街被警察抓到，收入被沒收，警察撂話後走掉', (tester) async {
      StreetScreen.debugForceEvent = StallEvent.police;
      addTearDown(() => StreetScreen.debugForceEvent = null);
      await pumpHome(tester, saved: raidSave());
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await runFor(tester, 3800);
      expect(find.byKey(const ValueKey('police_game')), findsOneWidget);
      sounds.played.clear();
      await runFor(tester, StallEventRules.policeSeconds * 1000 + 300);
      expect(sounds.played.where((s) => s == Sfx.hurry || s == Sfx.hurryTock).length, StallEventRules.policeSeconds - 1,
          reason: '每秒滴答一聲');
      expect(findCoinText('-🪙 20'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      expect(store.stallPending, 80);
      expect(store.stallPausedUntil, isNotNull);
      expect(find.text('沒收！20 分鐘後再來擺！'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_player_cry')), findsOneWidget, reason: '被沒收哭了');
      expect(find.byKey(const ValueKey('street_siren')), findsNothing);
      await runFor(tester, 2600);
      expect(find.byKey(const ValueKey('street_police')), findsNothing, reason: '走出畫面');
      expect(find.text('嗚嗚…我的錢…'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_mine_paused')), findsOneWidget);
      await runFor(tester, 2000);
      expect(find.byKey(const ValueKey('street_player_line')), findsNothing, reason: '話講一下就好');
      expect(find.byKey(const ValueKey('street_player_sad')), findsOneWidget, reason: '哭完了，暫停營業期間一直難過');

      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      expect(find.byKey(const ValueKey('police_game')), findsNothing, reason: '進攤位不會再抽');
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(find.byKey(const ValueKey('street_police')), findsNothing, reason: '回來也不會再出現');
      expect(find.byKey(const ValueKey('street_player_sad')), findsOneWidget, reason: '回來還在難過');
      expect(tester.takeException(), isNull);
    });

    testWidgets('突發事件：在夜市街被抓，罰單上看廣告馬上復業，主角不哭', (tester) async {
      StreetScreen.debugForceEvent = StallEvent.police;
      addTearDown(() => StreetScreen.debugForceEvent = null);
      await pumpHome(tester, saved: raidSave());
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await runFor(tester, 3800);
      await runFor(tester, StallEventRules.policeSeconds * 1000 + 300);
      expect(store.stallPausedUntil, isNotNull);
      ads.rewardSucceeds = true;
      await tapAndSettle(tester, find.byKey(const ValueKey('police_reopen_ad')));
      expect(ads.rewardedShown, 1);
      expect(store.stallPausedUntil, isNull);
      expect(store.stallPending, 80, reason: '沒收的錢不會還');
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      expect(find.text('沒收！20 分鐘後再來擺！'), findsNothing);
      await runFor(tester, 1200);
      expect(find.text('復業了！客人又上門囉'), findsOneWidget);
      await runFor(tester, 4000);
      expect(find.byKey(const ValueKey('street_mine_paused')), findsNothing);
      expect(find.byKey(const ValueKey('street_player_sad')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('我的攤位：暫停營業中可以看廣告馬上復業，廣告沒播成功照樣暫停', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['bubble_tea'],
        'stall_pause_until': DateTime.now().add(const Duration(minutes: 15)).toIso8601String(),
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapOpenStall(tester);
      expect(find.byKey(const ValueKey('stall_paused')), findsOneWidget);
      ads.rewardSucceeds = false;
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_reopen_ad')));
      expect(store.stallPausedUntil, isNotNull);
      expect(find.text('廣告還沒準備好，等一下再試試'), findsOneWidget);
      ads.rewardSucceeds = true;
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_reopen_ad')));
      expect(store.stallPausedUntil, isNull);
      expect(find.byKey(const ValueKey('stall_paused')), findsNothing);
      expect(find.byKey(const ValueKey('stall_reopen_ad')), findsNothing);
      expect(find.text('復業了！客人又上門囉'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('突發事件：網紅走到攤位旁拍照，路人圍觀，跳加持通知後揮手走掉', (tester) async {
      StreetScreen.debugForceEvent = StallEvent.influencer;
      addTearDown(() => StreetScreen.debugForceEvent = null);
      await pumpHome(tester, saved: raidSave());
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await runFor(tester, 900);
      expect(find.byKey(const ValueKey('street_influencer_walking')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_fan_0')), findsNothing, reason: '網紅還沒拍，粉絲還沒來');
      expect(find.byKey(const ValueKey('street_police')), findsNothing);
      expect(find.byKey(const ValueKey('street_right')), findsNothing, reason: '事件中不能走動');
      expect(find.text('是網紅耶！'), findsWidgets, reason: '路人圍觀');
      await runFor(tester, 1700);
      expect(find.byKey(const ValueKey('street_influencer_posing')), findsOneWidget);
      expect(find.text('哇～好像很好吃！'), findsOneWidget);
      expect(sounds.played, isNot(contains(Sfx.shutter)));
      await runFor(tester, 1300);
      expect(sounds.played, contains(Sfx.shutter), reason: '喀擦拍照');
      expect(find.byKey(const ValueKey('street_player_smug')), findsOneWidget);
      await runFor(tester, 1000);
      expect(find.byKey(const ValueKey('event_influencer')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      expect(store.stallBoostUntil, isNotNull);
      expect(find.text('等等就上傳，拜拜～'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_influencer_leaving')), findsOneWidget);
      await runFor(tester, 2600);
      expect(find.byKey(const ValueKey('street_influencer')), findsNothing, reason: '走出畫面');
      for (final k in ['street_fan_0', 'street_fan_1', 'street_fan_2', 'street_reporter']) {
        expect(find.byKey(ValueKey(k)), findsOneWidget, reason: '看到貼文的粉絲和記者來了');
      }
      expect(find.byKey(const ValueKey('street_player_normal')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_right')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('突發事件：觀光團舉旗走到攤位前，團員輪流買（金幣聲），跳通知後喊下一站往左走掉', (tester) async {
      StreetScreen.debugForceEvent = StallEvent.tourGroup;
      addTearDown(() => StreetScreen.debugForceEvent = null);
      await pumpHome(tester, saved: {...raidSave(), 'stall_stock': 30});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await runFor(tester, 900);
      expect(find.byKey(const ValueKey('street_tour_walking')), findsOneWidget);
      final group = [1, 2, 3, 4, 5].where((i) => find.byKey(ValueKey('street_tour_$i')).evaluate().isNotEmpty).length;
      final early = streetPeople(tester).keys.where((w) => w.contains('/tour_')).length;
      expect(group, greaterThanOrEqualTo(3), reason: '導遊帶 5 位團員');
      expect(max(group, early), 5, reason: '少的那幾位本來就在街上逛');
      expect(find.byKey(const ValueKey('street_right')), findsNothing, reason: '事件中不能走動');
      expect(find.text('哇，好多人！'), findsWidgets, reason: '路人讓路');
      final start = tester.getCenter(find.byKey(const ValueKey('street_tour_0'))).dx;
      await runFor(tester, 3200);
      expect(tester.getCenter(find.byKey(const ValueKey('street_tour_0'))).dx, lessThan(start), reason: '從右邊走過來');
      expect(find.byKey(const ValueKey('street_tour_posing')), findsOneWidget);
      expect(find.text('各位團員，這攤超有名喔！'), findsOneWidget);
      expect(sounds.played, isNot(contains(Sfx.coin)));
      await runFor(tester, 1100);
      expect(find.text('老闆，十份！'), findsOneWidget);
      expect(sounds.played, contains(Sfx.coin), reason: '買東西叮噹');
      expect(find.byKey(const ValueKey('street_player_smug')), findsOneWidget);
      await runFor(tester, 1100);
      expect(find.text('我要一份！'), findsOneWidget);
      await runFor(tester, 3400);
      expect(find.byKey(const ValueKey('event_tourGroup')), findsOneWidget);
      expect(store.stallStock, 20, reason: '買走 10 份');
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      expect(find.text('下一站，出發！'), findsOneWidget);
      await runFor(tester, 1200);
      expect(find.byKey(const ValueKey('street_tour_leaving')), findsOneWidget);
      final stop = tester.getCenter(find.byKey(const ValueKey('street_tour_0'))).dx;
      await runFor(tester, 1500);
      expect(tester.getCenter(find.byKey(const ValueKey('street_tour_0'))).dx, lessThan(stop), reason: '往左走');
      await runFor(tester, 2600);
      expect(find.byKey(const ValueKey('street_tour_0')), findsNothing, reason: '走出畫面');
      expect(find.byKey(const ValueKey('street_player_normal')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_right')), findsOneWidget, reason: '事件結束可以走動');
      expect(tester.takeException(), isNull);
    });

    testWidgets('突發事件：觀光團來了但食材賣完，主角慌張道歉、沒有金幣聲，導遊說下次再來', (tester) async {
      StreetScreen.debugForceEvent = StallEvent.tourGroup;
      addTearDown(() => StreetScreen.debugForceEvent = null);
      await pumpHome(tester, saved: raidSave());
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await runFor(tester, 5200);
      expect(find.text('不好意思，賣完了…'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_player_panic')), findsOneWidget, reason: '賣完了很慌');
      await runFor(tester, 1100);
      expect(find.text('賣完了？下次再來吧！'), findsOneWidget);
      expect(sounds.played, isNot(contains(Sfx.coin)));
      await runFor(tester, 1200);
      expect(find.byKey(const ValueKey('event_tourGroup')), findsOneWidget);
      expect(find.text('可惜食材賣完了…快去翻牌補貨！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      await runFor(tester, 5000);
      expect(find.byKey(const ValueKey('street_tour_0')), findsNothing);
      expect(find.byKey(const ValueKey('street_player_line')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('突發事件：觀光團要十份但庫存不夠，主角說只剩幾份，導遊全包，通知提醒補貨', (tester) async {
      StreetScreen.debugForceEvent = StallEvent.tourGroup;
      addTearDown(() => StreetScreen.debugForceEvent = null);
      await pumpHome(tester, saved: {...raidSave(), 'stall_stock': 3});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await runFor(tester, 5200);
      expect(find.text('老闆，十份！'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_player_smug')), findsNothing, reason: '還不知道夠不夠');
      expect(sounds.played, isNot(contains(Sfx.coin)));
      await runFor(tester, 1100);
      expect(find.text('只剩 3 份了…'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_player_line')), findsOneWidget, reason: '主角頭上的泡泡');
      expect(find.byKey(const ValueKey('street_player_panic')), findsOneWidget);
      await runFor(tester, 1100);
      expect(find.text('那就全部包了！'), findsOneWidget);
      expect(sounds.played, contains(Sfx.coin));
      expect(find.byKey(const ValueKey('street_player_smug')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_player_line')), findsNothing);
      await runFor(tester, 2400);
      expect(find.byKey(const ValueKey('event_tourGroup')), findsOneWidget);
      final coins = store.stallPending - 100;
      expect(find.text('觀光團想買 10 份，庫存只剩 3 份…快去翻牌補貨！'), findsOneWidget);
      expect(findCoinText('+🪙 $coins'), findsOneWidget);
      expect(store.stallStock, 0);
      await tapAndSettle(tester, find.byKey(const ValueKey('event_ok')));
      await runFor(tester, 5000);
      expect(find.byKey(const ValueKey('street_tour_0')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('突發事件：暫停營業時攤位掛牌子、沒有客人，夜市街也標「暫停營業」；網紅加持顯示剩幾分', (tester) async {
      final now = DateTime.now();
      await pumpHome(tester, saved: {
        'stall_last': now.toIso8601String(),
        'stall_menu': ['chicken_cutlet', 'bubble_tea', 'grilled_squid'],
        'stall_stock': 30,
        'stall_event_day': ProgressStore.stallEventSlot(now),
        'stall_pause_until': now.add(const Duration(minutes: 30)).toIso8601String(),
        'stall_boost_until': now.add(const Duration(minutes: 90)).toIso8601String(),
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(find.byKey(const ValueKey('street_mine_paused')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_police')), findsNothing);
      expect(find.byKey(const ValueKey('street_player_sad')), findsOneWidget, reason: '暫停營業時難過');
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      expect(find.byKey(const ValueKey('stall_paused')), findsOneWidget);
      expect(find.text('暫停營業・還剩 30 分'), findsNWidgets(2), reason: '攤車上的牌子和收入卡片');
      expect(find.byKey(const ValueKey('stall_customer_0')), findsNothing, reason: '暫停中沒有客人');
      expect(find.text('老闆被警察趕走了，晚點再來'), findsOneWidget);
      expect(find.text('📸 網紅加持中，客人加倍・還剩 90 分'), findsOneWidget);
      expect(find.byKey(const ValueKey('police_game')), findsNothing, reason: '今天已經發生過事件');
      expect(tester.takeException(), isNull);
    });

    testWidgets('我的攤位：客人說的都是真的訂單；都招呼完了就沒有客人，顯示下一位多久後來', (tester) async {
      await pumpHome(tester, saved: {
        'coins': 1000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_flavors': ['original', 'saltPepper', 'spicy'],
        'stall_stock': 40,
        'stall_order_next': '',
      });
      await openStall(tester);
      await tester.pump(const Duration(seconds: 3)); // 走進來
      await tester.pump();
      final spoken = find.byType(SpeechBubble);
      final faces = <String>{};
      for (var left = 3; left > 0; left--) {
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        final order = store.stallOrder!;
        expect(store.stallQueue, left, reason: '熱鬧時一批 3 位');
        expect(find.byKey(ValueKey('stall_customer_${left - 1}')), findsOneWidget);
        expect(find.byKey(ValueKey('stall_customer_$left')), findsNothing);
        expect(tester.widget<SpeechBubble>(spoken).text, order.speech);
        expect(find.text('客人點了${order.portions}${order.name}！'), findsOneWidget);
        final image = tester.widget<Image>(
            find.descendant(of: find.byKey(const ValueKey('stall_customer_0')), matching: find.byType(Image)));
        faces.add((image.image as AssetImage).assetName);
        await store.serveStallOrder(order.foodId, [CookGrade.good]);
      }
      expect(faces, hasLength(3), reason: '每位長得不一樣');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.byKey(const ValueKey('stall_customer_0')), findsNothing);
      expect(spoken, findsNothing, reason: '沒有訂單就沒有人喊要雞排');
      expect(find.byKey(const ValueKey('stall_next_customer')), findsOneWidget);

      // 時間到：下一批從右邊走進來，走到攤位前才開口點
      await (await SharedPreferences.getInstance()).setString('stall_order_next', '');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      final boy = find.byKey(const ValueKey('stall_customer_0'));
      final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final from = tester.getCenter(boy).dx;
      expect(from, greaterThan(width), reason: '從畫面右邊外面開始');
      expect(find.byKey(const ValueKey('stall_order')), findsNothing, reason: '還沒走到');
      expect(spoken, findsNothing);
      await tester.pump(const Duration(milliseconds: 900));
      final mid = tester.getCenter(boy).dx;
      expect(mid, lessThan(from), reason: '往左走');
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(tester.getCenter(boy).dx, lessThan(mid));
      expect(find.byKey(const ValueKey('stall_order')), findsOneWidget);
      expect(spoken, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('攤位外觀：Lv.4、7、10，之後每三級和 Lv.30 各換一次', () {
      expect([
        for (var lv = 1; lv <= StallStats.maxLevel; lv++) StallLook.of(lv)
      ], [
        StallLook.cart, StallLook.cart, StallLook.cart, //
        StallLook.bigCart, StallLook.bigCart, StallLook.bigCart, //
        StallLook.shop, StallLook.shop, StallLook.shop, //
        StallLook.famous, StallLook.famous, StallLook.famous, //
        StallLook.oldShop, StallLook.oldShop, StallLook.oldShop, //
        StallLook.goldTower, StallLook.goldTower, StallLook.goldTower, //
        StallLook.brickHouse, StallLook.brickHouse, StallLook.brickHouse, //
        StallLook.baroque, StallLook.baroque, StallLook.baroque, //
        StallLook.neon, StallLook.neon, StallLook.neon, //
        StallLook.pagoda, StallLook.pagoda, StallLook.headquarters,
      ]);
      for (final look in StallLook.values.skip(1)) {
        expect(look.label, isNotEmpty);
        expect(look.signOnArt, isNotNull);
        expect(look.streetRect.bottom, closeTo(960 / 4096 * 1728, 0.01), reason: '${look.name}：街上的圖底部都切齊地面');
      }
      expect(StallLook.headquarters.label, '雞排總部');
    });

    testWidgets('我的攤位：升到 Lv.4 換成大攤車，招牌寫攤位名稱，回夜市街也換了', (tester) async {
      await pumpHome(tester, saved: {...boothsOpened, 
        'coins': 5000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_stock': 30,
        'stall_level': 3,
        'stall_name': '阿嬤雞排',
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byKey(const ValueKey('street_look_bigCart')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      expect(find.byKey(const ValueKey(StallLook.cart)), findsOneWidget);
      await showUpgrade(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_upgrade')));
      // 先搖晃舊攤車，冒煙後才換成新的，放彩帶、跳橫幅
      expect(store.stallLevel, 4);
      for (var i = 0; i < 18; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('stall_party')), findsOneWidget);
      expect(find.text('升級成大攤車！'), findsOneWidget);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('stall_party')), findsNothing, reason: '慶祝完就收掉');
      expect(find.text('升級成大攤車！'), findsNothing);
      expect(find.byType(MatchBurst), findsNothing);
      expect(find.byKey(const ValueKey(StallLook.bigCart)), findsOneWidget);
      expect(find.byKey(const ValueKey(StallLook.cart)), findsNothing);
      expect(find.widgetWithText(StallSignText, '阿嬤雞排'), findsNWidgets(2), reason: '上面的店名招牌和大攤車上的招牌');
      expect(tester.widget<Text>(find.byKey(const ValueKey('stall_title'))).data, '阿嬤雞排');

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(find.byKey(const ValueKey('street_look_bigCart')), findsOneWidget);
      expect(find.widgetWithText(StallSignText, '阿嬤雞排'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('裝潢攤位：先試擺不扣錢，買了就換上，可以收起來；夜市街一起換', (tester) async {
      await pumpHome(tester, saved: {
        'stall_order_next': '',
        'coins': 3000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_stock': 30,
        'stall_name': '阿嬤雞排',
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      expect(find.byKey(const ValueKey('stall_customer_0')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_decor')));
      expect(find.byKey(const ValueKey('stall_customer_0')), findsNothing, reason: '裝潢分頁只放攤車');

      Finder inMain(String text) =>
          find.descendant(of: find.byKey(const ValueKey('decor_main')), matching: findCoinText(text));
      StallDecor? shown() => tester.widgetList<StallDecorSign>(find.byType(StallDecorSign)).firstOrNull?.decor;

      // 試擺：攤位換上，但不扣錢、沒買
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_signWood')));
      expect(shown(), StallDecor.signWood);
      expect(find.widgetWithText(StallDecorSign, '阿嬤雞排'), findsOneWidget);
      expect(store.coins, 3000);
      expect(store.ownedDecor, isEmpty);
      expect(inMain('🪙 800 購買'), findsOneWidget);

      // 金幣不夠：可以試擺，不能買
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_signNeon')));
      expect(shown(), StallDecor.signNeon);
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_main')));
      expect(store.coins, 3000);
      expect(store.ownedDecor, isEmpty);

      // 買了就換上
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_signWood')));
      await tester.tap(find.byKey(const ValueKey('decor_main')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('decor_confetti')), findsOneWidget, reason: '剛買的放彩帶');
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('decor_sparkles')), findsNothing);
      expect(store.coins, 2200);
      expect(store.decorOn(DecorSlot.sign), StallDecor.signWood);
      expect(inMain('使用中'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_main')));
      expect(store.coins, 2200, reason: '使用中再按不會重複扣錢');

      // 收起來再換回來，不用再付錢
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_put_away')));
      expect(store.decorOn(DecorSlot.sign), isNull);
      expect(shown(), isNull);
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_signWood')));
      expect(inMain('使用'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('decor_main')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('decor_sparkles')), findsOneWidget);
      expect(find.byKey(const ValueKey('decor_confetti')), findsNothing, reason: '換回買過的只冒星星');
      await settle(tester);
      expect(store.coins, 2200);

      // 另外兩個位置互不影響
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_tab_lights')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_lightsFlags')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_main')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_tab_ornament')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_kumquat')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_main')));
      // 木頭招牌＋金桔是同一套：發現隱藏搭配
      expect(find.byKey(const ValueKey('decor_set_oldTown')), findsOneWidget);
      expect(find.textContaining('古早味老攤'), findsWidgets);
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_set_ok')));
      expect(store.foundDecorSets, {DecorSet.oldTown});
      expect(store.coins, 600);
      expect(store.ownedDecor, {StallDecor.signWood, StallDecor.lightsFlags, StallDecor.kumquat});

      // 試擺沒買的，離開裝潢分頁就恢復
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_tab_sign')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_signLightbox')));
      expect(shown(), StallDecor.signLightbox);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_manage')));
      expect(find.byKey(const ValueKey('decor_main')), findsNothing);
      expect(shown(), StallDecor.signWood);

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      for (final key in ['street_sign', 'street_lights', 'street_ornament']) {
        expect(find.byKey(ValueKey(key)), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('紅點：買得起新裝潢時裝潢分頁和夜市街的進攤位按鈕亮紅點，看過裝潢就熄', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_name': '阿嬤雞排',
        'stall_stock': 50,
        'coins': StallDecor.signWood.price,
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(find.byKey(const ValueKey('open_stall_dot')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      expect(find.byKey(const ValueKey('stall_dot_decor')), findsOneWidget);
      // 擂台每週最後一天（還沒拿獎牌）本來就會亮紅點提醒，所以看當天實際狀態
      expect(find.byKey(const ValueKey('stall_dot_rival')), store.rivalDot ? findsOneWidget : findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_decor')));
      expect(find.byKey(const ValueKey('stall_dot_decor')), findsNothing, reason: '在裝潢分頁不亮');
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_manage')));
      expect(find.byKey(const ValueKey('stall_dot_decor')), findsNothing, reason: '看過了');
      expect(store.decorDot, isFalse);
    });

    testWidgets('攤位收入卡：食材快賣光時提醒剩幾份、多久賣光；食材還多就不提醒', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_name': '阿嬤雞排',
        'stall_stock': 3,
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      final warn = find.byKey(const ValueKey('stall_low_stock'));
      expect(warn, findsOneWidget);
      final minutes = store.stallStats.minutesUntilSoldOut(3);
      expect(tester.widget<Text>(warn).data, '食材只剩 3 份，大約 $minutes 分鐘後賣光，記得去翻牌補貨！');

      for (var i = 0; i < 30; i++) {
        await store.restockFromMatch(foods.firstWhere((f) => f.id == stallShopFood));
      }
      await tester.pump(const Duration(seconds: 2));
      expect(warn, findsNothing, reason: '補了貨就不提醒');
    });

    testWidgets('新玩家分階段解鎖：攤車 Lv.4 突發事件、Lv.7 裝潢、Lv.10 擂台；變身後跳提示、手指帶去分頁', (tester) async {
      await pumpHome(tester, saved: {...boothsOpened, 
        'stall_unlock_checked': true,
        'stall_order_next': '',
        'coins': 100000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_level': 3,
        'stall_stock': 30,
        'stall_name': '阿嬤雞排',
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      await showUpgrade(tester);
      expect(find.textContaining('下一個解鎖：Lv.4 突發事件'), findsOneWidget);
      // 還沒解鎖的分頁點了只提示
      await tester.tap(find.byKey(const ValueKey('stall_tab_decor')));
      await tester.pump();
      expect(find.text('攤車 Lv.7 解鎖裝潢'), findsOneWidget);
      expect(find.byKey(const ValueKey('stall_page_decor')), findsNothing);
      await settle(tester);

      // Lv.4：變身動畫後跳出突發事件解鎖
      await showUpgrade(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_upgrade')));
      // 變身動畫比較長，播完才跳提示
      Future<void> waitFor(Finder f) async {
        for (var i = 0; i < 80 && f.evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await waitFor(find.byKey(const ValueKey('stall_unlock_events')));
      expect(find.byKey(const ValueKey('stall_unlock_events')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_unlock_ok')));
      expect(store.stallFeatureOpen(StallFeature.events), isTrue);
      await showUpgrade(tester);
      expect(find.textContaining('下一個解鎖：Lv.7 裝潢'), findsOneWidget);

      // Lv.5、6 沒有新功能
      for (var i = 0; i < 2; i++) {
        await showUpgrade(tester);
        await tapAndSettle(tester, find.byKey(const ValueKey('stall_upgrade')));
        expect(find.textContaining('解鎖新功能'), findsNothing);
      }
      // Lv.7：裝潢解鎖，手指指著分頁、分頁上有 NEW
      await showUpgrade(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_upgrade')));
      await waitFor(find.text('解鎖新功能：裝潢！'));
      expect(find.text('解鎖新功能：裝潢！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_unlock_ok')));
      expect(find.text('點這裡看看裝潢'), findsOneWidget);
      expect(find.byKey(const ValueKey('stall_new_decor')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_decor')));
      expect(find.byKey(const ValueKey('stall_page_decor')), findsOneWidget);
      expect(find.textContaining('隱藏的搭配加成'), findsOneWidget, reason: '點進去後說明裝潢');
      await tapAndSettle(tester, find.byKey(const ValueKey('tutorial_next')));
      expect(find.byKey(const ValueKey('tutorial_tip')), findsNothing);
      expect(find.byKey(const ValueKey('stall_new_decor')), findsNothing, reason: '看過了 NEW 收掉');
      expect(store.stallFeatureOpen(StallFeature.rival), isFalse);
      expect(store.rivalWeek, isNull, reason: '擂台還沒開放，不開始比賽');
      expect(tester.takeException(), isNull);
    });

    testWidgets('裝潢加人氣上限：買過才看得到加多少；湊兩件發現隱藏搭配、三件湊齊；人氣第一次破 100% 慶祝', (tester) async {
      await pumpHome(tester, saved: {...boothsOpened, 
        'stall_order_next': '',
        'coins': 10000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_level': 10,
        'stall_flavors': ['original', 'saltPepper', 'spicy', 'plum', 'cheese'],
        'stall_stock': 30,
        'stall_heat': 109.0,
        'stall_heat_at': DateTime.now().toIso8601String(),
        'stall_decor': ['signNeon', 'lightsStar'],
        'stall_decor_on_sign': 'signNeon',
      });
      expect(store.stallDecorBonus, 14, reason: '霓虹 8＋星星 6，星星還沒擺出來不算搭配');
      expect(store.stallStats.popularityCap, 124);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      // 人氣早就破 100%、還沒慶祝過：一進攤位就慶祝（在商店買裝潢破的也一樣）
      expect(find.byKey(const ValueKey('popularity_overflow')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('popularity_overflow_ok')));
      expect(find.byKey(const ValueKey('stall_overflow_bar')), findsOneWidget, reason: '人氣 109% 的條是金色疊在滿格上');
      expect(find.text('人氣爆滿'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_tab_decor')));
      expect(find.text('人氣上限 124%（裝潢 +14%）'), findsOneWidget);
      expect(find.text('？？？'), findsNWidgets(3), reason: '還沒發現任何搭配');
      expect(tester.widget<Text>(find.byKey(const ValueKey('decor_bonus_signWood'))).data, '人氣上限 +？',
          reason: '沒買的不知道加多少');
      expect(tester.widget<Text>(find.byKey(const ValueKey('decor_bonus_signNeon'))).data, '人氣上限 +8%');

      // 擺出星星燈串：霓虹兩件，發現搭配；人氣也第一次破 100%（只慶祝一次）
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_tab_lights')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_lightsStar')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_main')));
      expect(find.byKey(const ValueKey('decor_set_neon')), findsOneWidget);
      expect(find.text('發現隱藏搭配！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_set_ok')));
      expect(find.byKey(const ValueKey('popularity_overflow')), findsNothing, reason: '進攤位時慶祝過了');
      expect(store.stallDecorBonus, 16);
      expect(find.descendant(of: find.byKey(const ValueKey('decor_set_chip_neon')), matching: find.text('2/3')),
          findsOneWidget);

      // 買扭蛋機：三件湊齊
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_tab_ornament')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_gacha')));
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_main')));
      expect(find.text('搭配湊齊！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_set_ok')));
      expect(find.byKey(const ValueKey('popularity_overflow')), findsNothing, reason: '破 100% 只慶祝一次');
      expect(store.stallDecorBonus, 8 + 6 + 10 + DecorSet.pairBonus + DecorSet.neon.fullBonus);
      expect(store.doneDecorSets, {DecorSet.neon});

      // 收起扭蛋機：搭配只剩兩件，但扭蛋機自己的加成還在（買過就算）
      await tapAndSettle(tester, find.byKey(const ValueKey('decor_put_away')));
      expect(store.stallDecorBonus, 8 + 6 + 10 + DecorSet.pairBonus);
      expect(tester.takeException(), isNull);
    });

    /// 在水盆中間撈一次：把一隻紅金魚放到紙網裡再放開。
    Future<void> scoop(WidgetTester tester) async {
      final game = tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game;
      final pool = tester.getRect(find.byKey(const ValueKey('fish_pool')));
      final g = await tester.startGesture(Offset(pool.center.dx, pool.top + pool.height * 0.5));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      game.fish
        ..clear()
        ..add(Goldfish(900, FishKind.red, game.net!, 0, 0)..untilTurn = 9);
      await g.up();
      await tester.pump();
    }

    Future<void> openFish(WidgetTester tester, Map<String, Object> saved,
        {LeaderboardService leaderboards = const NoLeaderboardService()}) async {
      await pumpHome(tester, saved: {...fishOpen, ...saved}, leaderboards: leaderboards);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tester.tap(find.byKey(const ValueKey('street_dot_fish')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tapAndSettle(tester, find.byKey(const ValueKey('start_fish')));
    }

    String todayKey() {
      final d = DateTime.now();
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    testWidgets('夜市街：撈金魚攤、射氣球攤、金幣攤標題旁的商店按鈕直接打開這攤的商店；沒道具可賣的攤位沒有', (tester) async {
      // 走透透過了 6 攤：撈金魚、射氣球都開幕了
      await pumpHome(tester,
          saved: {...boothsOpened, ...fishOpen, 'stars_4': 1, 'stars_5': 1, 'stall_last': twoHoursAgo()});
      expect(store.boothOpen(GameBooth.balloons), isTrue);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_fish')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_shop_fish')));
      expect(find.byType(ShopScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('buy_fish_feed')), findsOneWidget, reason: '撈金魚攤的道具');
      await tester.pageBack();
      await settle(tester);
      expect(find.byType(ShopScreen), findsNothing);

      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_balloons')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_shop_balloons')));
      expect(find.byKey(const ValueKey('buy_balloon_scope')), findsOneWidget, reason: '射氣球攤的道具');
      await tester.pageBack();
      await settle(tester);
      // 金幣攤：打開商店的金幣攤分頁
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_coins')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_shop_coins')));
      expect(find.byType(ShopScreen), findsOneWidget);
      expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, ShopScreen.topUpTab);
      await tester.pageBack();
      await settle(tester);

      for (final none in ['rings', 'pinball', 'cards', 'mine']) {
        await tapAndSettle(tester, find.byKey(ValueKey('street_dot_$none')));
        expect(find.byKey(ValueKey('street_shop_$none')), findsNothing, reason: '$none 沒有攤位商店按鈕');
      }
    });

    testWidgets('遊戲券：有送的直接用；用完跳出視窗，可以取消、看廣告換、花金幣買', (tester) async {
      await pumpHome(tester, saved: {...fishOpen, 'coins': 60, 'daily_ad_ticket_free': '${todayKey()}|2'});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tester.tap(find.byKey(const ValueKey('street_dot_fish')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.descendant(of: find.byKey(const ValueKey('street_info_tickets')), matching: find.text('×1')),
          findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('start_fish')));
      expect(find.byType(GoldfishScreen), findsOneWidget, reason: '還有 1 張送的，直接進去');
      expect(store.playTickets, 0);
      tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game.started = true; // 玩過了，離開不退券
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_leave')));
      await settle(tester);

      // 沒有券：跳出視窗，取消就不進去
      await tapAndSettle(tester, find.byKey(const ValueKey('start_fish')));
      expect(find.byType(PlayTicketDialog), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('ticket_cancel')));
      expect(find.byType(GoldfishScreen), findsNothing);
      expect(store.coins, 60);

      // 看廣告換一張，換到就直接進去
      await tapAndSettle(tester, find.byKey(const ValueKey('start_fish')));
      await tapAndSettle(tester, find.byKey(const ValueKey('ticket_ad')));
      expect(ads.rewardedShown, 1);
      expect(find.byType(GoldfishScreen), findsOneWidget);
      expect(store.playTickets, 0, reason: '換到的那張用掉了');
      tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game.started = true; // 玩過了，離開不退券
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_leave')));
      await settle(tester);

      // 花 50 金幣買一張
      await tapAndSettle(tester, find.byKey(const ValueKey('start_fish')));
      await tapAndSettle(tester, find.byKey(const ValueKey('ticket_buy')));
      expect(find.byType(GoldfishScreen), findsOneWidget);
      expect(store.coins, 10);
      tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game.started = true; // 玩過了，離開不退券
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_leave')));
      await settle(tester);

      // 金幣不夠：買的按鈕不能按，只能看廣告
      await tapAndSettle(tester, find.byKey(const ValueKey('start_fish')));
      expect(find.textContaining('金幣不夠'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('ticket_buy')));
      expect(find.byType(PlayTicketDialog), findsOneWidget, reason: '買不起，按了沒反應');
      await tapAndSettle(tester, find.byKey(const ValueKey('ticket_cancel')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('遊戲券：大胃王要用券，每日挑戰不用', (tester) async {
      await pumpHome(tester, saved: {'daily_ad_ticket_free': '${todayKey()}|3'});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      await tapAndSettle(tester, find.byKey(const ValueKey('endless')));
      expect(find.byType(PlayTicketDialog), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('ticket_cancel')));
      expect(find.byType(EndlessScreen), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('daily_challenge')));
      expect(find.byType(PlayTicketDialog), findsNothing);
      expect(find.byType(EndlessScreen), findsOneWidget, reason: '每日挑戰免費');
      expect(tester.takeException(), isNull);
    });

    testWidgets('撈金魚：撈到進碗、結算看廣告兩倍、再撈一次、記下個人紀錄', (tester) async {
      await openFish(tester, {'coins': 100});
      expect(find.byKey(const ValueKey('fish_hint')), findsOneWidget);
      expect(find.text('60'), findsOneWidget);

      await scoop(tester);
      expect(find.byKey(const ValueKey('fish_hint')), findsNothing, reason: '開始後說明收起來');
      expect(find.text('紅金魚 +4'), findsOneWidget);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.widget<Text>(find.byKey(const ValueKey('fish_count'))).data, '1', reason: '飛進碗裡');
      expect(store.coins, 100, reason: '結算才給');

      // 撈到東西後按返回：先結算
      await tester.tap(find.byKey(const ValueKey('back')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('booth_leave_dialog')), findsOneWidget, reason: '玩到一半先問');
      await tester.tap(find.byKey(const ValueKey('confirm_leave')));
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(ResultDialog), findsOneWidget);
      expect(find.text('紅金魚 ×1'), findsOneWidget);
      expect(store.fishBest, 1);
      expect(store.fishCaught(FishKind.red), 1, reason: '圖鑑記下撈到的魚');
      expect(store.fishCaught(FishKind.gold), 0);
      await tester.tap(find.text('看廣告，金幣 ×2'));
      await settle(tester);
      await settle(tester);
      expect(store.coins, 108);
      expect(store.coinsEarned, 108, reason: '舊存檔從持有的 100 算起，加上這局賺的 8');
      expect(find.byKey(const ValueKey('fish_hint')), findsOneWidget, reason: '接著再撈一局');
      expect(tester.widget<Text>(find.byKey(const ValueKey('fish_count'))).data, '0');

      // 還沒撈到就按返回：直接回夜市街，看得到個人紀錄
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await settle(tester);
      expect(find.byType(GoldfishScreen), findsNothing);
      expect(find.descendant(of: find.byKey(const ValueKey('street_info_fish_best')), matching: find.text('1 隻')),
          findsOneWidget);
      expect(store.fishRounds, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('撈金魚：標題右邊的？打開完整說明，按水面先關掉說明、不會下網', (tester) async {
      await openFish(tester, {'coins': 100});
      expect(find.byKey(const ValueKey('booth_hint')), findsNothing);
      final title = tester.getRect(find.text('撈金魚').first);
      final help = tester.getRect(find.byKey(const ValueKey('booth_help')));
      expect(help.left, greaterThan(title.right - 1), reason: '？在標題右邊');

      await tester.tap(find.byKey(const ValueKey('booth_help')));
      await tester.pump();
      expect(find.byKey(const ValueKey('booth_hint')), findsOneWidget);
      expect(find.text('紙泡久了會破，動太快魚會嚇跑'), findsOneWidget);
      expect(find.byKey(const ValueKey('fish_hint')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('fish_pool')));
      await tester.pump();
      expect(find.byKey(const ValueKey('booth_hint')), findsNothing);
      expect(find.byKey(const ValueKey('fish_hint')), findsOneWidget, reason: '還沒開始');
      expect(find.byKey(const ValueKey('booth_help')), findsOneWidget);

      await scoop(tester);
      expect(find.byKey(const ValueKey('booth_help')), findsNothing, reason: '開始後收起來');
    });

    testWidgets('撈金魚玩到一半按返回：先問要不要回夜市街，按繼續玩不結算、時間停住', (tester) async {
      await openFish(tester, {'coins': 100});
      await scoop(tester);
      final game = tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game;
      await tester.tap(find.byKey(const ValueKey('back')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('確定要返回夜市街嗎？'), findsOneWidget);
      expect(find.text('這局會直接結算，剩下的就不能玩了。'), findsOneWidget);
      final left = game.timeLeft;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(game.timeLeft, left, reason: '確認框開著時暫停');

      await tester.tap(find.byKey(const ValueKey('booth_leave_cancel')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('booth_leave_dialog')), findsNothing);
      expect(game.isEnded, isFalse, reason: '繼續玩');
      expect(find.byType(GoldfishScreen), findsOneWidget);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(game.timeLeft, lessThan(left), reason: '繼續計時');
    });

    testWidgets('撈金魚排行榜：結算送出這局得分（不含廣告加倍），右上角按鈕打開撈金魚排行榜', (tester) async {
      final board = FakeLeaderboardService();
      await openFish(tester, {'coins': 100}, leaderboards: board);
      await scoop(tester);
      await tester.tap(find.byKey(const ValueKey('back')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('booth_leave_dialog')), findsOneWidget, reason: '玩到一半先問');
      await tester.tap(find.byKey(const ValueKey('confirm_leave')));
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(board.submitted, [(Leaderboard.goldfish, 4)]);
      expect(store.fishBestScore, 4);
      await tester.tap(find.text('看廣告，金幣 ×2'));
      await settle(tester);
      await settle(tester);
      expect(board.submitted, [(Leaderboard.goldfish, 4)], reason: '加倍不重送');

      await tapAndSettle(tester, find.byKey(const ValueKey('fish_leaderboard')));
      expect(board.shown, [Leaderboard.goldfish]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('撈金魚道具：開局前選備用紙網，放下紙網才用掉，這局 4 支網、不送排行榜', (tester) async {
      final board = FakeLeaderboardService();
      await openFish(tester, {'coins': 100, 'fish_item_spareNet': 2}, leaderboards: board);
      expect(find.text('×2'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fish_item_spareNet')));
      await tester.pump();
      expect(find.text('✓2'), findsOneWidget, reason: '選上了');
      expect(store.fishItemCount(FishItem.spareNet), 2, reason: '還沒開始不扣');

      await scoop(tester);
      final game = tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game;
      expect(game.item, FishItem.spareNet);
      expect((game.netTotal, game.netsLeft), (4, 4));
      expect(find.byType(NetIcon), findsNWidgets(4));
      await tester.pump(const Duration(milliseconds: 100));
      expect(store.fishItemCount(FishItem.spareNet), 1, reason: '開始時用掉一個');
      expect(store.dailyProgress('item'), 1, reason: '算進每日任務的使用道具');

      await tester.tap(find.byKey(const ValueKey('back')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('booth_leave_dialog')), findsOneWidget, reason: '玩到一半先問');
      await tester.tap(find.byKey(const ValueKey('confirm_leave')));
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('這局用了道具，不列入排行榜'), findsOneWidget);
      expect(board.submitted, isEmpty, reason: '用了道具不送排行榜');
      expect(store.fishBestScore, 0, reason: '登入補送的最高分也不算這局');
      expect(store.fishBest, 1, reason: '個人紀錄照算');
      await tester.tap(findCoinText('領 🪙 4，再撈一次'));
      await settle(tester);
      await settle(tester);
      final next = tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game;
      expect((next.item, next.netTotal), (null, 3), reason: '下一局恢復 3 支、要重新選');
      expect(tester.takeException(), isNull);
    });

    testWidgets('撈金魚道具：沒有就看廣告領一個並選上（一局一次）；厚紙網比較耐用', (tester) async {
      await openFish(tester, {'coins': 100});
      expect(find.text('▶'), findsNWidgets(FishItem.values.length), reason: '沒有的道具都可以看廣告領');
      ads.rewardSucceeds = false;
      await tester.tap(find.byKey(const ValueKey('fish_item_thickNet')));
      await settle(tester);
      expect(store.fishItemCount(FishItem.thickNet), 0, reason: '廣告沒播完不給');
      ads.rewardSucceeds = true;
      await tester.tap(find.byKey(const ValueKey('fish_item_thickNet')));
      await settle(tester);
      expect(ads.rewardedShown, 2);
      expect(store.fishItemCount(FishItem.thickNet), 1);
      expect(find.text('✓1'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fish_item_spareNet')));
      await settle(tester);
      expect(ads.rewardedShown, 2, reason: '一局只能看一次廣告領道具');

      await scoop(tester);
      final game = tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game;
      expect(game.wear, GoldfishGame.thickWear);
      expect(store.fishItemCount(FishItem.thickNet), 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('撈金魚：沒有排行榜（Android）時不顯示排行榜按鈕', (tester) async {
      await openFish(tester, {'coins': 100});
      expect(find.byKey(const ValueKey('fish_leaderboard')), findsNothing);
    });

    testWidgets('撈金魚：紙網全破就結束，沒撈到不給金幣；小螢幕不破版', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await openFish(tester, {'coins': 100});
      final pool = tester.getRect(find.byKey(const ValueKey('fish_pool')));
      final game = tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game;
      for (var i = 0; i < 3; i++) {
        game.fish.clear();
        final g = await tester.startGesture(pool.center);
        game.paper = 0.01;
        for (var k = 0; k < 8; k++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        await g.up();
        await tester.pump();
      }
      expect(game.isEnded, isTrue);
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('魚兒都溜走了'), findsOneWidget);
      expect(find.text('看廣告，金幣 ×2'), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('dialog_primary')));
      await settle(tester);
      expect(store.coins, 100);
      expect(find.byKey(const ValueKey('fish_hint')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('攤車升級但外觀沒變就不慶祝；減少動態效果時直接換外觀', (tester) async {
      await pumpHome(tester, saved: {...boothsOpened, 
        'coins': 9000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_stock': 30,
        'stall_level': 5,
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      await showUpgrade(tester);
      await tester.tap(find.byKey(const ValueKey('stall_upgrade')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(store.stallLevel, 6);
      expect(find.byKey(const ValueKey('stall_party')), findsNothing);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pump();
      await showUpgrade(tester);
      await tester.tap(find.byKey(const ValueKey('stall_upgrade')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(store.stallLevel, 7);
      expect(find.byKey(const ValueKey('stall_party')), findsNothing);
      expect(find.byKey(const ValueKey(StallLook.shop)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('我的攤位：營業兩小時領 30；看廣告領 2 倍，廣告沒播成功不給', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': twoHoursAgo(),
        'stall_menu': ['bubble_tea']
      });
      expect(find.byKey(const ValueKey('play_dot')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(find.byKey(const ValueKey('street_stall_pending')), findsOneWidget, reason: '攤位上冒出可以領的金幣');
      await tapOpenStall(tester);
      expect(findCoinText('🪙 30'), findsOneWidget);

      ads.rewardSucceeds = false;
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_collect_ad')));
      expect(ads.rewardedShown, 1);
      expect(store.coins, 0);
      expect(find.text('廣告還沒準備好，等一下再試試'), findsOneWidget);

      ads.rewardSucceeds = true;
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_collect_ad')));
      expect(store.coins, 60);
      expect(store.stallPending, 0);
      expect(findCoinText('領到 🪙 60！'), findsOneWidget);
    });

    testWidgets('我的攤位：金幣旁的＋打開商店儲值分頁，回來金幣會更新', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['bubble_tea'],
        'coins': 83,
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapOpenStall(tester);
      expect(find.byType(StallScreen), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('top_up')));
      expect(find.byKey(const ValueKey('buy_rename_ticket')), findsOneWidget, reason: '直接到儲值分頁');
      await store.addCoins(100); // 在商店買了金幣
      await tester.pageBack();
      await settle(tester);
      expect(find.byType(StallScreen), findsOneWidget, reason: '回到攤位頁');
      expect(store.coins, 183);
      expect(find.descendant(of: find.byKey(const ValueKey('top_up')), matching: find.textContaining('183')),
          findsOneWidget,
          reason: '金幣數字更新');
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街右上角金幣左邊有排行榜按鈕，打開全部排行榜', (tester) async {
      final board = FakeLeaderboardService();
      await pumpHome(tester, leaderboards: board);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byType(StreetScreen), findsOneWidget);
      final button = find.byKey(const ValueKey('street_leaderboard'));
      expect(button, findsOneWidget);
      expect(tester.getCenter(button).dx, lessThan(tester.getCenter(find.byKey(const ValueKey('top_up'))).dx),
          reason: '在金幣左邊');
      await tapAndSettle(tester, button);
      expect(board.shownAll, 1);
      expect(board.shown, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：沒有排行榜（Android）時金幣左邊不顯示排行榜按鈕', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byType(StreetScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('street_leaderboard')), findsNothing);
    });

    testWidgets('收入王排行榜：領錢後送出累計收入，攤位右上角按鈕打開收入王', (tester) async {
      final board = FakeLeaderboardService();
      await pumpHome(tester,
          saved: {
            'stall_last': twoHoursAgo(),
            'stall_menu': ['bubble_tea'],
            'stall_income_total': 500,
          },
          leaderboards: board);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapOpenStall(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_collect_ad')));
      expect(store.coins, 60);
      expect(board.submitted, [(Leaderboard.stallIncome, 530)], reason: '累計 500 + 這次 30（加倍不算）');

      await tapAndSettle(tester, find.byKey(const ValueKey('stall_leaderboard')));
      expect(board.shown, [Leaderboard.stallIncome]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('我的攤位：花金幣升級攤車、上架新口味；去翻牌補貨回到翻牌攤', (tester) async {
      await pumpHome(tester, saved: {
        'coins': 800,
        'foods': ['bubble_tea', 'grilled_squid']
      });
      await openStall(tester);
      expect(store.stallFlavors, [CutletFlavor.original]);

      await showUpgrade(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_upgrade')));
      expect(store.stallLevel, 2);
      expect(store.coins, 300);
      expect(find.text('攤車 Lv.2'), findsOneWidget);

      await tester.scrollUntilVisible(find.byKey(const ValueKey('stall_add_dish')), 100);
      await tester.ensureVisible(find.byKey(const ValueKey('stall_add_dish')));
      // 升級的提示條會蓋住畫面底部的按鈕，等它收起來
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_add_dish')));
      expect(find.text('選一種新口味上架'), findsOneWidget);
      expect(find.byKey(const ValueKey('flavor_original')), findsNothing, reason: '已經上架的不會再列出來');
      await tapAndSettle(tester, find.byKey(const ValueKey('flavor_spicy')));
      expect(store.stallFlavors, [CutletFlavor.original, CutletFlavor.spicy]);
      expect(store.coins, 150);
      expect(find.text('雞排口味 2/5'), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const ValueKey('stall_add_dish')));
      expect(find.text('金幣不夠，去翻牌賺金幣吧！'), findsOneWidget, reason: '第 3 種要 300');
      expect(store.coins, 150);

      await tester.scrollUntilVisible(find.byKey(const ValueKey('stall_restock')), 100);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_restock')));
      await settle(tester);
      expect(find.byType(StreetScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('street_panel_cards')), findsOneWidget, reason: '走回翻牌攤');
    });

    testWidgets('我的攤位：食材賣完沒客人、寫食材賣光了，人氣照常顯示', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': twoHoursAgo(),
        'stall_menu': ['bubble_tea'],
        'stall_stock': 0
      });
      await openStall(tester);
      expect(find.byKey(const ValueKey('stall_quiet')), findsNothing, reason: '人氣不低，燈還亮著');
      expect(find.byKey(const ValueKey('stall_sold_out_hint')), findsOneWidget);
      expect(find.byKey(const ValueKey('stall_popularity_perk')), findsNothing);
      expect(find.byKey(const ValueKey('stall_sold_out')), findsOneWidget);
      expect(find.text('冷冷清清'), findsNothing, reason: '人氣照常顯示');
      expect(find.byKey(const ValueKey('stall_customer_1')), findsOneWidget, reason: '客人站著等補貨');
      expect(find.byKey(const ValueKey('stall_waiting_line')), findsOneWidget);
      expect(find.byKey(const ValueKey('stall_passerby')), findsNothing);
      expect(find.byKey(const ValueKey('stall_order')), findsNothing, reason: '沒食材不會有新的點單');
      expect(find.byKey(const ValueKey('stall_next_customer')), findsNothing);
      expect(find.text('補貨後客人就會上門'), findsOneWidget);
      expect(find.text('食材賣光了，補貨後才有收入'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 旁邊的按鈕直接走回翻牌攤
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_restock_now')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('street_panel_cards')), findsOneWidget);
    });

    testWidgets('我的攤位：食材賣光、人氣也冷清，才只有一個路人', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_flavors': ['original'],
        'stall_heat': 26.0,
        'stall_heat_at': DateTime.now().toIso8601String(),
        'stall_stock': 0,
      });
      await openStall(tester);
      expect(find.byKey(const ValueKey('stall_quiet')), findsOneWidget);
      expect(find.byKey(const ValueKey('stall_passerby')), findsOneWidget);
      expect(find.text('沒東西吃…'), findsOneWidget);
    });

    testWidgets('夜市街：小人走過去要時間，越遠走越久，走到了停在那一攤前面', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      double playerX() => tester.getCenter(find.byKey(const ValueKey('street_player'))).dx;
      double stallX(String name) => tester.getCenter(find.byKey(ValueKey('street_stall_$name'))).dx;

      await tester.tap(find.byKey(const ValueKey('street_dot_pinball')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect((playerX() - stallX('pinball')).abs(), greaterThan(50), reason: '走六攤要 2.25 秒，0.6 秒還沒到');
      await tester.pump(const Duration(milliseconds: 1900));
      await tester.pump(const Duration(milliseconds: 300));
      expect((playerX() - stallX('pinball')).abs(), lessThan(2), reason: '走到彈珠台前面');
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：走到哪一攤，那一攤就停在畫面正中間（下方視窗高度不同也不會跑掉）', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      final mid = tester.getSize(find.byType(StreetScreen)).width / 2;
      double offset(String n) => tester.getCenter(find.byKey(ValueKey('street_stall_$n'))).dx - mid;
      Future<void> walk(String n) async {
        await tester.tap(find.byKey(ValueKey('street_dot_$n')));
        for (var i = 0; i < 150; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      expect(offset('cards').abs(), lessThan(1));
      await walk('balloons');
      expect(offset('balloons').abs(), lessThan(1), reason: '氣球攤的視窗比較矮，街景大小不能變');
      await walk('cards');
      expect(offset('cards').abs(), lessThan(1));
    });

    testWidgets('夜市街：路人在街上散步；減少動態效果時站著不動', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      int moved(Map<String, Rect> a, Map<String, Rect> b) =>
          a.keys.where((w) => b.containsKey(w) && (a[w]!.center.dx - b[w]!.center.dx).abs() > 5).length;
      final before = streetPeople(tester);
      expect(before, hasLength(StreetCrowd.size), reason: '一進來街上就有人，散在整條街');
      await tester.pump(const Duration(seconds: 2));
      expect(moved(before, streetPeople(tester)), greaterThan(2), reason: '兩秒後走了一段');

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300)); // 身體回到站姿
      final still = streetPeople(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(moved(still, streetPeople(tester)), 0, reason: '減少動態效果時不走');
    });

    testWidgets('夜市街：客人輪流進來逛街、離開，街上一直有人，也不會有兩個一樣的', (tester) async {
      await pumpHome(tester, saved: {
        'coins': 1000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_flavors': ['original', 'saltPepper', 'spicy'],
        'stall_stock': 40,
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      final names = {for (final g in StallCustomers.groups) ...g.map((c) => c.image)};
      final seen = <String>{};
      for (var t = 0; t < 1200; t++) {
        await tester.pump(const Duration(milliseconds: 500));
        final now = [
          for (final e in find.byType(Image).evaluate())
            if ((e.widget as Image).image case AssetImage(:final assetName) when names.contains(assetName)) assetName
        ];
        expect(now.toSet(), hasLength(now.length), reason: '第 ${t / 2} 秒：$now');
        expect(now.length, greaterThanOrEqualTo(3), reason: '第 ${t / 2} 秒街上太空');
        seen.addAll(now);
      }
      expect(seen.length, greaterThanOrEqualTo(17), reason: '會來買的人平常都會來逛街：$seen');
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：左右滑動放手後，小人走到畫面中間最近的那一攤；滑一點點就彈回原攤', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      final mid = tester.getSize(find.byType(StreetScreen)).width / 2;
      double offset(String n) => tester.getCenter(find.byKey(ValueKey('street_stall_$n'))).dx - mid;
      Future<void> settleWalk() async {
        for (var i = 0; i < 150; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }

      // 往左拖一攤的距離：金魚攤到畫面中間
      final gap = offset('fish') - offset('cards');
      await tester.dragFrom(Offset(mid, 300), Offset(-gap, 0));
      await settleWalk();
      expect(find.byKey(const ValueKey('street_panel_fish')), findsOneWidget, reason: '走到撈金魚');
      expect(offset('fish').abs(), lessThan(1));
      expect((tester.getCenter(find.byKey(const ValueKey('street_player'))).dx - mid).abs(), lessThan(2),
          reason: '小人站到金魚攤前');

      // 只滑一點點：彈回原本那攤
      await tester.dragFrom(Offset(mid, 300), Offset(gap * 0.3, 0));
      await settleWalk();
      expect(find.byKey(const ValueKey('street_panel_fish')), findsOneWidget);
      expect(offset('fish').abs(), lessThan(1), reason: '拉回置中');
    });

    testWidgets('我的攤位可以自己取名字：標題和夜市街的招牌都換；清空回到「我的攤位」', (tester) async {
      await pumpHome(tester, saved: {'coins': StallStats.openCost}); // 開張費
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      String sign() => tester.widget<Text>(find.byKey(const ValueKey('street_stall_sign'))).data!;
      expect(find.byKey(const ValueKey('street_stall_sign')), findsNothing, reason: '還沒開張，招牌是插畫上的「準備中」');
      double closed() => tester.widget<Opacity>(find.byKey(const ValueKey('street_mine_closed'))).opacity;
      expect(closed(), 1, reason: '蓋著「準備中」的攤位');
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapOpenStall(tester);
      expect(find.text('我的攤位'), findsOneWidget, reason: '還沒取名用預設');

      await tapAndSettle(tester, find.byKey(const ValueKey('stall_rename')));
      await tester.enterText(find.byKey(const ValueKey('stall_name_field')), '  阿嬤的雞排  ');
      await tester.pump();
      await saveStallName(tester);
      expect(store.stallName, '阿嬤的雞排', reason: '去掉前後空白');
      expect(find.byKey(const ValueKey('stall_title')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('stall_title'))).data, '阿嬤的雞排');

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      expect(closed(), 0, reason: '開張後「準備中」淡出，露出亮燈的攤位');
      expect(sign(), '阿嬤的雞排', reason: '夜市街的招牌也換了');
      expect(find.text('阿嬤的雞排'), findsNWidgets(2), reason: '招牌和下方視窗的標題');

      await store.setStallName('   ');
      expect(store.stallName, isNull, reason: '空的回到預設');
      await store.setStallName('一二三四五六七八九十');
      expect(store.stallName, '一二三四五六七八', reason: '最多 8 個字');
    });

    testWidgets('攤位頁：最長 8 個字的店名在木招牌上完整顯示，最小的螢幕也不截斷', (tester) async {
      await pumpHome(tester, saved: {'stall_last': twoHoursAgo(), 'stall_name': '夜市第一好吃雞排'});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapOpenStall(tester);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await settle(tester);

      final title = find.byKey(const ValueKey('stall_title'));
      expect(tester.widget<Text>(title).data, '夜市第一好吃雞排');
      final text = tester.renderObject<RenderParagraph>(find.descendant(of: title, matching: find.byType(RichText)));
      expect(text.didExceedMaxLines, isFalse, reason: '沒有被截斷');
      final sign = tester.getRect(find.byKey(const ValueKey('stall_rename')));
      final name = tester.getRect(title);
      expect(name.left, greaterThan(sign.left));
      expect(name.right, lessThan(sign.right - 34), reason: '不壓到鉛筆');
      expect(name.width / text.size.width * 40, greaterThan(18), reason: '字不會縮得太小');
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街下方視窗：攤位名稱置中，我的攤位可以直接點鉛筆改名', (tester) async {
      await pumpHome(tester, saved: {'stall_last': twoHoursAgo()}); // 已開張，招牌才會寫名字
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      final title = find.byKey(const ValueKey('street_panel_title'));
      final panel = find.byKey(const ValueKey('street_panel_cards'));
      expect((tester.getCenter(title).dx - tester.getCenter(panel).dx).abs(), lessThan(1), reason: '翻牌攤標題置中');
      expect(find.byKey(const ValueKey('street_rename')), findsNothing, reason: '別人的攤位不能改名');

      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      final minePanel = find.byKey(const ValueKey('street_panel_mine'));
      expect((tester.getCenter(title).dx - tester.getCenter(minePanel).dx).abs(), lessThan(1), reason: '有鉛筆時名字還是在正中間');
      await tapAndSettle(tester, find.byKey(const ValueKey('street_rename')));
      await tester.enterText(find.byKey(const ValueKey('stall_name_field')), '阿嬤的雞排');
      await tester.pump();
      await saveStallName(tester);
      expect(store.stallName, '阿嬤的雞排');
      expect(tester.widget<Text>(title).data, '阿嬤的雞排');
      expect(tester.widget<Text>(find.byKey(const ValueKey('street_stall_sign'))).data, '阿嬤的雞排', reason: '招牌也跟著換');
    });

    testWidgets('夜市街撈金魚看板：標題旁邊顯示攤位等級，點了有說明，開幕前不顯示', (tester) async {
      // 玩過撈金魚的老玩家（直接算開幕），累計撈到 85 隻是 Lv.3
      await pumpHome(tester, saved: {...boothsOpened, 'fish_rounds': 3, 'fish_caught_red': 60, 'fish_caught_calico': 25});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_fish')));
      expect(tester.widget<Text>(find.descendant(of: find.byKey(const ValueKey('street_fish_level')), matching: find.byType(Text))).data,
          'Lv.3');
      // 點等級：說明升級進度和每一級的新魚
      await tapAndSettle(tester, find.byKey(const ValueKey('street_fish_level')));
      expect(find.byKey(const ValueKey('fish_stall_info')), findsOneWidget);
      expect(find.text('累計撈到 85 / 150 隻'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const ValueKey('fish_stall_info_lv3')), matching: find.byIcon(Icons.check_circle_rounded)),
          findsOneWidget, reason: 'Lv.3 已經到了');
      expect(find.descendant(of: find.byKey(const ValueKey('fish_stall_info_lv4')), matching: find.text('150 隻')), findsOneWidget,
          reason: 'Lv.4 還沒到，標要撈幾隻');
      expect(find.descendant(of: find.byKey(const ValueKey('fish_stall_info_lv4')), matching: find.byType(ColorFiltered)),
          findsOneWidget, reason: '還沒解鎖的魚只看得到黑影');
      expect(tester.takeException(), isNull);
      await tapAndSettle(tester, find.byKey(const ValueKey('fish_stall_info_ok')));
      expect(find.byKey(const ValueKey('fish_stall_info')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      expect(find.byKey(const ValueKey('street_fish_level')), findsNothing, reason: '別的攤位沒有');
    });

    // ── 射氣球、套圈圈、彈珠台 ──────────────────────────────

    /// 三攤都開幕了（開幕動畫看過、免費玩用掉）。
    const allBooths = <String, Object>{
      ...fishOpen,
      'stars_4': 1,
      'stars_5': 1,
      'fish_caught_red': 80,
      'stall_level': 3,
      ...boothsOpened,
      'booth_free_balloons': true,
      'booth_free_rings': true,
      'booth_free_pinball': true,
    };

    Future<void> walkTo(WidgetTester tester, String stall) async {
      await tester.tap(find.byKey(ValueKey('street_dot_$stall')));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> openBoothGame(WidgetTester tester, String stall,
        {Map<String, Object> saved = const {}, LeaderboardService leaderboards = const NoLeaderboardService()}) async {
      await pumpHome(tester, saved: {...allBooths, 'stall_last': twoHoursAgo(), ...saved}, leaderboards: leaderboards);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await walkTo(tester, stall);
      await tapAndSettle(tester, find.byKey(ValueKey('start_$stall')));
    }

    Future<void> untilResult(WidgetTester tester) async {
      for (var i = 0; i < 60 && find.byType(ResultDialog).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(ResultDialog), findsOneWidget);
    }

    testWidgets('套圈圈：開局前選加購圈圈，丟出第一個就用掉，這局多 3 個圈圈', (tester) async {
      await openBoothGame(tester, 'rings', saved: {'ring_item_extraRings': 1, 'booth_rounds_rings': 1});
      final st = tester.state<RingTossScreenState>(find.byType(RingTossScreen));
      expect(find.text('▶ 看廣告領'), findsOneWidget, reason: '沒有大圈圈：看廣告領');
      await tester.tap(find.byKey(const ValueKey('ring_item_extraRings')));
      await tester.pump();
      expect(find.text('✓ ×1'), findsOneWidget);
      await tester.fling(find.byKey(const ValueKey('ring_field')), const Offset(0, -300), 1800);
      await tester.pump();
      expect(st.game.totalRings, RingTossGame.ringsPerRound + RingItem.extraCount);
      expect(st.game.ringsLeft, RingTossGame.ringsPerRound + RingItem.extraCount - 1);
      expect(store.ringItemCount(RingItem.extraRings), 0);
      expect(find.byKey(const ValueKey('ring_item_extraRings')), findsNothing, reason: '開始後換成用了什麼');
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('彈珠台：彈珠袋多一顆；選加購彈珠，射出第一顆就用掉', (tester) async {
      await openBoothGame(tester, 'pinball',
          saved: {'pinball_item_extraBalls': 1, 'pinball_gear_ballBag': 1, 'booth_rounds_pinball': 1});
      final st = tester.state<PinballScreenState>(find.byType(PinballScreen));
      expect(st.game.ballsLeft, PinballGame.ballsPerRound + 1, reason: '彈珠袋 Lv.1');
      await tester.tap(find.byKey(const ValueKey('pinball_item_extraBalls')));
      await tester.pump();
      final board = find.byKey(const ValueKey('pinball_board'));
      await tester.drag(board, const Offset(0, 4));
      await tester.pump();
      expect(store.pinballItemCount(PinballItem.extraBalls), 1, reason: '拉太小沒發射，道具還在');
      await tester.drag(board, const Offset(0, 160));
      await tester.pump();
      expect(st.game.rolling, isTrue);
      expect(st.game.ballsLeft, PinballGame.ballsPerRound + 1 + PinballItem.extraCount - 1);
      expect(store.pinballItemCount(PinballItem.extraBalls), 0);
      for (var i = 0; i < 160 && st.game.rolling; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：套圈圈、彈珠台開幕後，標題旁的商店按鈕打開這攤的商店', (tester) async {
      await pumpHome(tester, saved: {...allBooths, 'stall_last': twoHoursAgo()});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      for (final (stall, buy) in [('rings', 'buy_ring_bigRing'), ('pinball', 'buy_pinball_extraBalls')]) {
        await walkTo(tester, stall);
        await tapAndSettle(tester, find.byKey(ValueKey('street_shop_$stall')));
        expect(find.byKey(ValueKey(buy)), findsOneWidget, reason: '$stall 攤的道具');
        await tester.pageBack();
        await settle(tester);
      }
    });

    for (final withItem in [false, true]) {
      testWidgets('套圈圈排行榜：${withItem ? '用了道具的局不送' : '沒用道具的局送出這局金幣'}，頂部按鈕打開套圈圈排行榜',
          (tester) async {
        final board = FakeLeaderboardService();
        await openBoothGame(tester, 'rings',
            saved: {'booth_rounds_rings': 1, if (withItem) 'ring_item_bigRing': 1}, leaderboards: board);
        final st = tester.state<RingTossScreenState>(find.byType(RingTossScreen));
        await tapAndSettle(tester, find.byKey(const ValueKey('booth_leaderboard')));
        expect(board.shown, [Leaderboard.rings]);
        if (withItem) {
          await tester.tap(find.byKey(const ValueKey('ring_item_bigRing')));
          await tester.pump();
          await tester.fling(find.byKey(const ValueKey('ring_field')), const Offset(0, -300), 1800);
          await tester.pump();
        }
        // 剩下的圈圈都丟中獎品
        while (st.game.ringsLeft > 0) {
          final t = st.game.targets.firstWhere((t) => !t.won && !st.game.flying.any((f) => f.to == t.at));
          st.game.tossTo(t.at);
          for (var i = 0; i < 16; i++) {
            await tester.pump(const Duration(milliseconds: 50));
          }
        }
        await untilResult(tester);
        final coins = st.game.coins;
        expect(coins, greaterThan(0));
        expect(store.boothBest(GameBooth.rings), coins);
        if (withItem) {
          expect(board.submitted, isEmpty);
          expect(store.boothRankedBest(GameBooth.rings), 0, reason: '用了道具不算排行榜紀錄');
        } else {
          expect(board.submitted, [(Leaderboard.rings, coins)]);
          expect(store.boothRankedBest(GameBooth.rings), coins);
        }
      });
    }

    testWidgets('排行榜列表：三個遊戲攤開幕後顯示自己的最佳，點了打開那個排行榜', (tester) async {
      final board = FakeLeaderboardService();
      await pumpHome(tester,
          saved: {...allBooths, 'stall_last': twoHoursAgo(), 'booth_ranked_best_pinball': 88}, leaderboards: board);
      await tapAndSettle(tester, find.byKey(const ValueKey('achievements')));
      final row = find.byKey(const ValueKey('board_pinball'));
      await tester.scrollUntilVisible(row, 200,
          scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
      expect(findCoinText('我的最佳：88'), findsOneWidget);
      await tapAndSettle(tester, row);
      expect(board.shown, [Leaderboard.pinball]);
    });

    testWidgets('三攤還沒開幕：鐵門掛各自的開幕進度，點了說差什麼，按鈕帶去做', (tester) async {
      await pumpHome(tester, saved: {...fishOpen, 'stall_last': twoHoursAgo()});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.text('走透透 4/6'), findsWidgets);
      expect(find.text('撈金魚 Lv1/3'), findsWidgets);
      expect(find.text('攤位 Lv1/3'), findsWidgets);
      expect(find.byKey(const ValueKey('street_balloons_open')), findsNothing);

      await walkTo(tester, 'rings');
      expect(find.text('套圈圈攤準備中！撈金魚攤升到 Lv3 就開幕（現在 Lv1）'), findsOneWidget);
      expect(find.byKey(const ValueKey('start_rings')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('booth_go_fishStall')));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('street_panel_fish')), findsOneWidget, reason: '帶去撈金魚攤');

      await walkTo(tester, 'pinball');
      expect(find.text('彈珠台準備中！你的攤位升到 Lv3 就開幕（現在 Lv1）'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('booth_go_myStall')));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('street_panel_mine')), findsOneWidget, reason: '帶去我的攤位');

      await walkTo(tester, 'balloons');
      await tapAndSettle(tester, find.byKey(const ValueKey('booth_go_tour')));
      expect(find.byType(LevelSelectScreen), findsOneWidget);
      expect(find.text('🎈 解鎖射氣球'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('三攤同時達成：回夜市街一攤一攤播開幕，等等再玩的攤位寫免費玩一次', (tester) async {
      await pumpHome(tester, saved: {
        ...fishOpen,
        'stars_4': 1,
        'stars_5': 1,
        'fish_caught_red': 80,
        'stall_level': 3,
        'stall_last': twoHoursAgo(),
      });
      final tickets = store.playTickets;
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      for (final title in ['射氣球攤開幕了！', '套圈圈攤開幕了！', '彈珠台開幕了！']) {
        for (var i = 0; i < 80 && find.text(title).evaluate().isEmpty; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.text(title), findsOneWidget);
        await tapAndSettle(tester, find.byKey(const ValueKey('booth_later')));
      }
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('booth_later')), findsNothing, reason: '每攤只播一次');
      for (final b in ['balloons', 'rings', 'pinball']) {
        expect(find.byKey(ValueKey('street_${b}_open')), findsOneWidget, reason: b);
        expect(find.byKey(ValueKey('street_${b}_closed')), findsNothing, reason: b);
      }
      await walkTo(tester, 'rings');
      expect(find.text('🎁 免費玩一次'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('start_rings')));
      expect(find.byType(RingTossScreen), findsOneWidget);
      expect(store.playTickets, tickets, reason: '第一次免費');
      expect(tester.takeException(), isNull);
    });

    testWidgets('射氣球：點氣球射飛鏢，射破拿金幣；返回先結算，看廣告兩倍、記個人紀錄', (tester) async {
      await openBoothGame(tester, 'balloons', saved: {'coins': 100});
      expect(find.byType(BalloonScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('booth_hint')), findsOneWidget);
      final state = tester.state<BalloonScreenState>(find.byType(BalloonScreen));
      final target = state.game.balloons.firstWhere((b) => b.row == 0)..kind = BalloonKind.red;
      final wall = tester.getRect(find.byKey(const ValueKey('balloon_wall')));
      // 牆在畫面上的位置：四周留 10 給木框、下面留 66 給道具，牆和道具一起置中
      final k = min((wall.width - 20) / BalloonGame.width, (wall.height - 20 - 66) / BalloonGame.height);
      final origin = wall.topLeft +
          Offset((wall.width - BalloonGame.width * k) / 2, (wall.height - BalloonGame.height * k - 66) / 2);
      // 第一下只關掉說明：不射飛鏢、不開始計時
      await tester.tapAt(origin + const Offset(5, 5));
      await tester.pump();
      expect(find.byKey(const ValueKey('booth_hint')), findsNothing);
      expect(state.game.started, isFalse);
      expect(state.game.dartsLeft, BalloonGame.dartsPerRound);
      final c = state.game.centerOf(target);
      await tester.tapAt(origin + Offset(c.x * k, c.y * k));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(state.game.hits, 1);
      expect(state.game.coins, 3);
      expect(find.byKey(const ValueKey('booth_hint')), findsNothing);
      expect(store.coins, 100, reason: '結算才給');

      await tester.tap(find.byKey(const ValueKey('back')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('booth_leave_dialog')), findsOneWidget, reason: '玩到一半先問');
      await tester.tap(find.byKey(const ValueKey('confirm_leave')));
      await untilResult(tester);
      await tester.tap(find.text('看廣告，金幣 ×2'));
      await settle(tester);
      await settle(tester);
      expect(store.coins, 106);
      expect(store.boothBest(GameBooth.balloons), 3);
      expect(store.boothRounds(GameBooth.balloons), 1);
      expect(find.byType(BalloonScreen), findsOneWidget, reason: '接著再射一局');
      expect(tester.state<BalloonScreenState>(find.byType(BalloonScreen)).game.started, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('射氣球道具與裝備：鏢袋多飛鏢、輕量飛鏢飛比較快；開局前選道具，第一支飛鏢用掉；沒有的看廣告領一次', (tester) async {
      await openBoothGame(tester, 'balloons', saved: {
        'balloon_item_scope': 1,
        'balloon_gear_dartBag': 2,
        'balloon_gear_lightDart': 1,
        'dart_skin': 'flame',
        'dart_skins_owned': ['flame'],
      });
      final state = tester.state<BalloonScreenState>(find.byType(BalloonScreen));
      expect(state.game.dartsLeft, BalloonGame.dartsPerRound + 2);
      expect(state.game.flightScale, closeTo(0.85, 1e-9));
      expect(find.text('▶ 看廣告領'), findsOneWidget, reason: '加購飛鏢沒有，可以看廣告領');
      expect(find.text('×1'), findsOneWidget);

      // 選準星；看廣告領加購飛鏢（失敗不給，成功給一個並選上）
      await tester.tap(find.byKey(const ValueKey('balloon_item_scope')));
      await tester.pump();
      ads.rewardSucceeds = false;
      await tester.tap(find.byKey(const ValueKey('balloon_item_extraDarts')));
      await settle(tester);
      expect(store.balloonItemCount(BalloonItem.extraDarts), 0);
      ads.rewardSucceeds = true;
      await tester.tap(find.byKey(const ValueKey('balloon_item_extraDarts')));
      await settle(tester);
      expect(store.balloonItemCount(BalloonItem.extraDarts), 1);
      expect(find.text('✓ ×1'), findsNWidgets(2));
      // 取消再選回來不會再看廣告
      await tester.tap(find.byKey(const ValueKey('balloon_item_extraDarts')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('balloon_item_extraDarts')));
      await tester.pump();
      expect(ads.rewardedShown, 2);
      expect(state.game.started, isFalse, reason: '點道具不會開始');

      // 關掉說明、射第一支：道具用掉
      final wall = tester.getRect(find.byKey(const ValueKey('balloon_wall')));
      await tester.tapAt(wall.center);
      await tester.pump();
      await tester.tapAt(wall.topCenter + const Offset(0, 60));
      await tester.pump();
      expect(state.game.started, isTrue);
      expect(state.game.dartsLeft, BalloonGame.dartsPerRound + 2 + BalloonItem.extraDartsCount - 1);
      expect(state.game.scopeOn, isTrue);
      expect(store.balloonItemCount(BalloonItem.extraDarts), 0);
      expect(store.balloonItemCount(BalloonItem.scope), 0);
      expect(find.byKey(const ValueKey('balloon_item_scope')), findsNothing, reason: '開始後道具按鈕收起來');
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('射氣球：飛鏢造型的加成在結算多給金幣', (tester) async {
      await openBoothGame(tester, 'balloons', saved: {
        'coins': 0,
        'dart_skin': 'flame',
        'dart_skins_owned': ['flame'],
      });
      final state = tester.state<BalloonScreenState>(find.byType(BalloonScreen));
      state.game
        ..coins = 50
        ..hits = 5
        ..started = true;
      await tester.tap(find.byKey(const ValueKey('back')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('booth_leave_dialog')), findsOneWidget, reason: '玩到一半先問');
      await tester.tap(find.byKey(const ValueKey('confirm_leave')));
      await untilResult(tester);
      expect(findCoinText('🎯 飛鏢加成 +🪙 6'), findsOneWidget);
      expect(store.coins, 56);
    });

    testWidgets('套圈圈：往右上斜滑，圈圈往右邊飛', (tester) async {
      await openBoothGame(tester, 'rings', saved: {'booth_rounds_rings': 1});
      final st = tester.state<RingTossScreenState>(find.byType(RingTossScreen));
      await tester.fling(find.byKey(const ValueKey('ring_field')), const Offset(200, -300), 1800);
      await tester.pump();
      expect(st.game.flying, isNotEmpty);
      expect(st.game.flying.last.to.x, greaterThan(RingTossGame.width / 2 + 10), reason: '斜著丟要偏右');
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.fling(find.byKey(const ValueKey('ring_field')), const Offset(-200, -300), 1800);
      await tester.pump();
      expect(st.game.flying.last.to.x, lessThan(RingTossGame.width / 2 - 10), reason: '往左上斜要偏左');
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    });

    testWidgets('套圈圈：往上滑丟圈圈，套中拿金幣；五個丟完結算', (tester) async {
      await openBoothGame(tester, 'rings', saved: {'coins': 0});
      final state = tester.state<RingTossScreenState>(find.byType(RingTossScreen));
      await tester.fling(find.byKey(const ValueKey('ring_field')), const Offset(0, -300), 1800);
      await tester.pump();
      expect(state.game.ringsLeft, RingTossGame.ringsPerRound - 1, reason: '滑一下丟出一個');
      expect(state.game.flying, hasLength(1));
      // 太慢不算
      await tester.drag(find.byKey(const ValueKey('ring_field')), const Offset(0, -20));
      await tester.pump();
      expect(state.game.ringsLeft, RingTossGame.ringsPerRound - 1);
      // 每一格畫面最多算 0.05 秒（切到背景回來不會一次跳很久），圈圈飛 0.7 秒要 14 格以上
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // 剩下四個直接丟在獎品上
      final targets = state.game.targets.where((t) => !t.won && t.prize == RingPrize.near).take(4).toList();
      var expected = state.game.coins;
      for (final t in targets) {
        state.game.tossTo(t.at);
        expected += t.prize.coins;
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
      expect(state.game.coins, expected);
      await untilResult(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('dialog_close')));
      await settle(tester);
      expect(find.byType(RingTossScreen), findsNothing);
      expect(store.coins, expected);
      expect(store.boothBest(GameBooth.rings), expected);
      expect(find.byKey(const ValueKey('street_info_best_rings')), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('彈珠台：往下拉放開發射，彈珠落定得分；十顆打完結算', (tester) async {
      await openBoothGame(tester, 'pinball', saved: {'coins': 0});
      final state = tester.state<PinballScreenState>(find.byType(PinballScreen));
      final board = find.byKey(const ValueKey('pinball_board'));
      // 拉一點點就放開：不發射
      await tester.drag(board, const Offset(0, 4));
      await tester.pump();
      expect(state.game.rolling, isFalse);
      await tester.drag(board, const Offset(0, 160));
      await tester.pump();
      expect(state.game.rolling, isTrue, reason: '彈珠射出去了');
      expect(state.game.ballsLeft, PinballGame.ballsPerRound - 1);
      for (var i = 0; i < 160 && state.game.rolling; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(state.game.rolling, isFalse, reason: '落定了');
      expect(state.game.results, hasLength(1));
      // 剩下的直接打完
      state.game.ballsLeft = 0;
      state.game.finish();
      await untilResult(tester);
      final score = state.game.score;
      await tapAndSettle(tester, find.byKey(const ValueKey('dialog_close')));
      await settle(tester);
      expect(store.coins, score);
      expect(store.boothRounds(GameBooth.pinball), 1);
      expect(tester.takeException(), isNull);
    });

    for (final stall in ['balloons', 'rings', 'pinball']) {
      testWidgets('$stall：第一局開局是完整說明卡', (tester) async {
        await openBoothGame(tester, stall);
        expect(find.byKey(const ValueKey('booth_hint')), findsOneWidget, reason: '第一局完整說明');
        expect(find.byKey(const ValueKey('booth_hint_short')), findsNothing);
      });

      testWidgets('$stall：玩過一局以後開局只剩一行，❓ 可以再看完整說明', (tester) async {
        await openBoothGame(tester, stall, saved: {'booth_rounds_$stall': 1});
        expect(find.byKey(const ValueKey('booth_hint')), findsNothing, reason: '玩過一局只剩一行');
        expect(find.byKey(const ValueKey('booth_hint_short')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('booth_help')));
        await tester.pump();
        expect(find.byKey(const ValueKey('booth_hint')), findsOneWidget, reason: '❓ 再看完整說明');
        expect(tester.takeException(), isNull);
      });
    }

    for (final (stall, type) in [('balloons', BalloonScreen), ('rings', RingTossScreen), ('pinball', PinballScreen)]) {
      testWidgets('$stall：還沒開始就離開退遊戲券', (tester) async {
        await openBoothGame(tester, stall);
        final tickets = store.playTickets;
        expect(find.byType(type), findsOneWidget);
        await tapAndSettle(tester, find.byKey(const ValueKey('back')));
        await settle(tester);
        expect(find.byType(type), findsNothing);
        expect(store.playTickets, tickets + 1, reason: '退回遊戲券');
      });

      testWidgets('$stall：玩到一半按返回先問，還沒拿到金幣就離開不退遊戲券', (tester) async {
        await openBoothGame(tester, stall, saved: {'booth_rounds_$stall': 1});
        final tickets = store.playTickets;
        final screen = tester.state(find.byType(type));
        final game = switch (screen) {
          BalloonScreenState s => s.game,
          RingTossScreenState s => s.game,
          PinballScreenState s => s.game,
          _ => throw StateError('?'),
        };
        // 直接讓這局開始（沒拿到金幣）
        if (game is RingTossGame) game.tossTo(const Point(0, 0));
        if (game is PinballGame) game.launch(0.5);
        if (game is BalloonGame) game.started = true;
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.byKey(const ValueKey('back')));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('確定要返回夜市街嗎？'), findsOneWidget);
        expect(find.text('這局還沒拿到金幣，遊戲券不會退回。'), findsOneWidget);
        await tapAndSettle(tester, find.byKey(const ValueKey('confirm_leave')));
        await settle(tester);
        expect(find.byType(type), findsNothing, reason: '回夜市街');
        expect(store.playTickets, tickets, reason: '已經開始玩，不退券');
      });

      testWidgets('$stall：小螢幕不破版', (tester) async {
        tester.view.physicalSize = const Size(320 * 3, 568 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await openBoothGame(tester, stall);
        expect(find.byType(type), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('撈金魚攤開幕前：鐵門拉著、掛走透透進度，點了說還差幾攤，可以直接去走透透', (tester) async {
      await pumpHome(tester, saved: {'stars_0': 1, 'stars_1': 1, 'stall_last': twoHoursAgo()});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byKey(const ValueKey('street_fish_closed')), findsOneWidget);
      expect(find.text('走透透 2/4'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('street_dot_fish')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('street_panel_fish')), findsOneWidget);
      expect(find.byKey(const ValueKey('start_fish')), findsNothing, reason: '還沒開幕不能撈');
      expect(find.text('撈金魚攤準備中！走透透過到第 4 攤就開幕，還差 2 攤'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_stall_fish')));
      expect(find.byType(GoldfishScreen), findsNothing);
      expect(find.text('撈金魚攤準備中！走透透過到第 4 攤就開幕，還差 2 攤'), findsNWidgets(2), reason: '點了跳出說明');
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 300)); // 說明收起來
      }

      await tapAndSettle(tester, find.byKey(const ValueKey('booth_go_tour')));
      expect(find.byType(LevelSelectScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('level_booth_3')), findsOneWidget, reason: '第 4 攤標著解鎖撈金魚');
      expect(find.text('🐟 解鎖撈金魚'), findsOneWidget);
    });

    testWidgets('走透透過到第 4 攤：回夜市街播一次開幕動畫，第一次免費撈，之後要遊戲券', (tester) async {
      await pumpHome(tester, saved: {
        for (var i = 0; i < 4; i++) 'stars_$i': 1,
        'stall_last': twoHoursAgo(),
      });
      final tickets = store.playTickets;
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      var sawBanner = false;
      for (var i = 0; i < 80 && find.byKey(const ValueKey('booth_free_play')).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        final banner = find.byKey(const ValueKey('street_booth_banner'));
        if (banner.evaluate().isNotEmpty) {
          sawBanner = true;
          final text = find.descendant(of: banner, matching: find.text('遊戲攤解鎖囉！'));
          expect(tester.getSize(text).height, lessThan(40), reason: '「遊戲攤解鎖囉！」排成一行，不分兩行');
        }
      }
      expect(sawBanner, isTrue, reason: '鐵門捲上去、「遊戲攤解鎖囉！」');
      expect(find.text('撈金魚攤開幕了！'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_fish_closed')), findsNothing, reason: '鐵門收起來了');
      expect(find.byKey(const ValueKey('street_panel_fish')), findsOneWidget, reason: '主角走到撈金魚攤');

      await tapAndSettle(tester, find.byKey(const ValueKey('booth_free_play')));
      expect(find.byType(GoldfishScreen), findsOneWidget);
      expect(store.playTickets, tickets, reason: '第一次免費，不用遊戲券');
      tester.state<GoldfishScreenState>(find.byType(GoldfishScreen)).game.started = true; // 玩過了，離開不退券
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await tapAndSettle(tester, find.byKey(const ValueKey('confirm_leave')));
      await settle(tester);
      if (find.byKey(const ValueKey('dialog_leave')).evaluate().isNotEmpty) {
        await tapAndSettle(tester, find.byKey(const ValueKey('dialog_leave')));
        await settle(tester);
      }
      expect(find.byKey(const ValueKey('booth_free_play')), findsNothing, reason: '開幕動畫只播一次');
      expect(find.text('🎁 免費撈一次'), findsNothing);

      await tapAndSettle(tester, find.byKey(const ValueKey('start_fish')));
      expect(find.byType(GoldfishScreen), findsOneWidget);
      expect(store.playTickets, tickets - 1, reason: '第二次起照樣用遊戲券');
    });

    testWidgets('開幕視窗按「等等再玩」：攤位按鈕寫免費撈一次，按了一樣不用遊戲券', (tester) async {
      await pumpHome(tester, saved: {
        for (var i = 0; i < 4; i++) 'stars_$i': 1,
        'stall_last': twoHoursAgo(),
      });
      final tickets = store.playTickets;
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      for (var i = 0; i < 80 && find.byKey(const ValueKey('booth_later')).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tapAndSettle(tester, find.byKey(const ValueKey('booth_later')));
      expect(find.byType(GoldfishScreen), findsNothing);
      expect(find.text('🎁 免費撈一次'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('start_fish')));
      expect(find.byType(GoldfishScreen), findsOneWidget);
      expect(store.playTickets, tickets);
    });

    testWidgets('更新前就撈過金魚的老玩家：撈金魚攤直接開著，沒有開幕動畫', (tester) async {
      await pumpHome(tester, saved: {'fish_rounds': 4, 'stall_last': twoHoursAgo()});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('street_fish_closed')), findsNothing);
      expect(find.byKey(const ValueKey('booth_free_play')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('street_dot_fish')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('start_fish')), findsOneWidget);
      expect(find.text('🎁 免費撈一次'), findsNothing);
    });

    testWidgets('夜市街：點兩下我的攤位、撈金魚直接進去；還沒開張的點兩下沒反應', (tester) async {
      await pumpHome(tester, saved: {...fishOpen, 'stall_last': twoHoursAgo()}); // 已開張（第一次開張會先演動畫）
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_fish')));
      expect(find.byType(GoldfishScreen), findsNothing, reason: '走過去不會自己開始');
      await tapAndSettle(tester, find.byKey(const ValueKey('street_stall_fish')));
      expect(find.byType(GoldfishScreen), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await settle(tester);
      expect(find.byKey(const ValueKey('street_panel_fish')), findsOneWidget);

      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_balloons')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_stall_balloons')));
      expect(find.byKey(const ValueKey('street_panel_balloons')), findsOneWidget, reason: '還沒開張，留在街上');

      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100)); // 走比較遠
      }
      expect(find.byType(StallScreen), findsNothing, reason: '走過去不會自己進攤位');
      await tapAndSettle(tester, find.byKey(const ValueKey('street_stall_mine')));
      expect(find.byType(StallScreen), findsOneWidget, reason: '站在攤位前再點一下就進去');
    });

    testWidgets('夜市街：撈金魚右邊是金幣攤，點兩下或按「去金幣攤」打開商店的金幣攤分頁', (tester) async {
      await pumpHome(tester, saved: {'stall_last': twoHoursAgo()});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      double x(String n) => tester.getCenter(find.byKey(ValueKey('street_stall_$n'))).dx;
      expect(x('coins'), greaterThan(x('fish')));
      expect(x('balloons'), greaterThan(x('coins')), reason: '即將開張的攤位往右移');

      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_coins')));
      expect(find.byKey(const ValueKey('street_panel_coins')), findsOneWidget);
      expect(find.byType(ShopScreen), findsNothing, reason: '走過去不會自己打開');
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100)); // 走比較遠
      }
      await tapAndSettle(tester, find.byKey(const ValueKey('street_stall_coins')));
      expect(find.byType(ShopScreen), findsOneWidget);
      expect(find.text('金幣攤'), findsWidgets);
      expect(find.byKey(const ValueKey('buy_rename_ticket')), findsOneWidget, reason: '直接在金幣攤分頁');
      await tester.pageBack();
      await settle(tester);

      await tapAndSettle(tester, find.byKey(const ValueKey('start_coins')));
      expect(find.byType(ShopScreen), findsOneWidget, reason: '下面視窗的按鈕也能進去');
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：點兩下記憶翻牌進選玩法頁，三種玩法都開得起來，玩完回到這頁', (tester) async {
      await pumpHome(tester, saved: {'endless_best': 12345});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_stall_cards')));
      expect(find.byType(CardModesScreen), findsOneWidget);
      for (final (key, screen) in [('mode_endless', EndlessScreen), ('mode_tour', LevelSelectScreen)]) {
        await tapAndSettle(tester, find.byKey(ValueKey(key)));
        expect(find.byType(screen), findsOneWidget);
        Navigator.of(tester.element(find.byType(screen))).pop();
        await settle(tester);
        await settle(tester);
        expect(find.byType(CardModesScreen), findsOneWidget, reason: '$key 回到選玩法');
      }
      // 選擇夜市的「回夜市街開攤位」：一路回到夜市街、走到我的攤位
      await tapAndSettle(tester, find.byKey(const ValueKey('mode_tour')));
      Navigator.of(tester.element(find.byType(LevelSelectScreen))).pop(openStallResult);
      await settle(tester);
      await settle(tester);
      expect(find.byType(CardModesScreen), findsNothing);
      expect(find.byKey(const ValueKey('street_panel_mine')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('選玩法頁：每日挑戰玩過了就不能再開；小螢幕不破版', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpHome(tester);
      await store.startDailyChallenge();
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_stall_cards')));
      await tapAndSettle(tester, find.byKey(const ValueKey('mode_daily')));
      expect(find.byType(EndlessScreen), findsNothing);
      expect(find.byType(CardModesScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：從隔壁攤快速點兩下我的攤位，第二下在走路途中也算數', (tester) async {
      await pumpHome(tester, saved: {'stall_last': twoHoursAgo()}); // 已開張（第一次開張會先演動畫）
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      expect(find.byKey(const ValueKey('street_panel_cards')), findsOneWidget);
      final mine = tester.getRect(find.byKey(const ValueKey('street_stall_mine')));
      final spot = Offset(mine.right - 12, mine.center.dy); // 避開左邊的箭頭
      await tester.tapAt(spot);
      await tester.pump(const Duration(milliseconds: 150)); // 還在走
      expect(find.byType(StallScreen), findsNothing);
      final now = tester.getRect(find.byKey(const ValueKey('street_stall_mine')));
      await tester.tapAt(Offset(now.right - 12, now.center.dy));
      await settle(tester);
      expect(find.byType(StallScreen), findsOneWidget);
    });

    testWidgets('夜市街：路人會在我的攤位、翻牌攤前停下來說話；台詞看攤位生意', (tester) async {
      // 同一個地方的台詞會輪流換，出現其中一句就算
      Future<bool> waitFor(String text, [List<String> others = const []]) async {
        for (var i = 0; i < 1600; i++) {
          if ([text, ...others].any((t) => find.text(t).evaluate().isNotEmpty)) return true;
          await tester.pump(const Duration(milliseconds: 500));
        }
        return false;
      }

      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(await waitFor('這攤還沒開耶。', ['咦？這攤還沒營業。']), isTrue, reason: '還沒開張');
      expect(await waitFor('來玩翻牌囉！'), isTrue);
      expect(speakerAbove(tester, '來玩翻牌囉！'), greaterThan(60), reason: '往上走到翻牌攤前面');
      expect(await waitFor('我也來翻一下！', ['記憶力大考驗！', '看我一次翻對！']), isTrue);

      await tapAndSettle(tester, find.byKey(const ValueKey('back')));
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(await waitFor('看起來不錯，下次來吃！', ['聞起來還不錯耶。', '等等再來買！']), isTrue, reason: '剛開張、有食材');

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await tester.pump(const Duration(seconds: 1));
      for (final t in ['這攤還沒開耶。', '看起來不錯，下次來吃！', '聞起來還不錯耶。', '等等再來買！', '來玩翻牌囉！', '我也來翻一下！', '這攤什麼時候開啊？']) {
        expect(find.text(t), findsNothing, reason: '減少動態效果時不說話');
      }
    });

    testWidgets('夜市街：生意好時路人會稱讚我的攤位；沒開的攤位前也會說話；台詞每圈換一句', (tester) async {
      Future<bool> waitFor(String text) async {
        for (var i = 0; i < 1600; i++) {
          if (find.text(text).evaluate().isNotEmpty) return true;
          await tester.pump(const Duration(milliseconds: 500));
        }
        return false;
      }

      await pumpHome(tester);
      // 攤位生意好：3 道菜、食材夠
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('stall_flavors', ['original', 'saltPepper', 'spicy']);
      await prefs.setInt('stall_stock', 40);
      expect(store.stallStats.busy, isTrue);

      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(await waitFor('哇，好香！排隊排隊！'), isTrue, reason: '生意好');

      expect(await waitFor('這攤什麼時候開啊？'), isTrue, reason: '沒開的攤位');
      expect(await waitFor('來玩翻牌囉！'), isTrue);
      expect(await waitFor('今天一定要破紀錄！'), isTrue, reason: '下一圈換一句');
    });

    testWidgets('夜市街：路人會走到撈金魚攤前面撈、在金幣攤前停下，各 5 句台詞每圈換一句', (tester) async {
      Future<bool> waitFor(String text) async {
        for (var i = 0; i < 1600; i++) {
          if (find.text(text).evaluate().isNotEmpty) return true;
          await tester.pump(const Duration(milliseconds: 500));
        }
        return false;
      }

      await pumpHome(tester, saved: fishOpen);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(await waitFor('撈到一隻了！'), isTrue, reason: '撈金魚攤');
      expect(speakerAbove(tester, '撈到一隻了！'), greaterThan(60), reason: '往上走到撈金魚攤前面');
      expect(find.text('這攤什麼時候開啊？').evaluate().length, lessThanOrEqualTo(2), reason: '撈金魚攤不再說還沒開');
      expect(await waitFor('紙網又破了啦～'), isTrue, reason: '下一圈換一句');
      expect(await waitFor('換點金幣來玩！'), isTrue, reason: '金幣攤');
      expect(await waitFor('金幣攤好閃喔～'), isTrue, reason: '下一圈換一句');
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：網紅加持期間粉絲排隊、記者採訪，沒加持或暫停營業時不在', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['bubble_tea', 'grilled_squid', 'oyster_omelet'],
        'stall_stock': 40,
      });
      final prefs = await SharedPreferences.getInstance();
      Future<void> visit() async {
        if (find.byKey(const ValueKey('back')).evaluate().isNotEmpty) {
          await tapAndSettle(tester, find.byKey(const ValueKey('back')));
        }
        await tapAndSettle(tester, find.byKey(const ValueKey('play')));
        await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      }

      final later = DateTime.now().add(const Duration(minutes: 30)).toIso8601String();
      await visit();
      expect(find.byKey(const ValueKey('street_reporter')), findsNothing);
      expect(find.byKey(const ValueKey('street_fan_0')), findsNothing);

      await prefs.setString('stall_boost_until', later);
      await visit();
      expect(find.byKey(const ValueKey('street_reporter')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_fan_2')), findsOneWidget);
      var talked = false;
      for (var t = 0; t < 40 && !talked; t++) {
        await tester.pump(const Duration(milliseconds: 200));
        talked = find.text('夜市現場直擊！').evaluate().isNotEmpty;
      }
      expect(talked, isTrue, reason: '記者輪到時會說話');
      // 路人在粉絲前後各畫一份同步走：任何時候每位路人都只看得到一個
      // （坐上板凳、離開時淡出淡入那 0.2 秒除外：不能連續兩次都看到兩個）
      var doubled = <String>{};
      for (var t = 0; t < 60; t++) {
        await tester.pump(const Duration(milliseconds: 500));
        final counts = <String, int>{};
        for (final e in find.byType(Image).evaluate()) {
          if ((e.widget as Image).image case AssetImage(:final assetName) when assetName.contains('walker_')) {
            counts[assetName] = (counts[assetName] ?? 0) + 1;
          }
        }
        final twice = {
          for (final e in counts.entries)
            if (e.value > 1) e.key
        };
        expect(twice.intersection(doubled), isEmpty, reason: '第 ${t / 2} 秒：$counts');
        doubled = twice;
      }

      await prefs.setString('stall_pause_until', later);
      await visit();
      expect(find.byKey(const ValueKey('street_reporter')), findsNothing, reason: '暫停營業沒人排');
    });

    testWidgets('夜市街：有客人點雞排時，排第一位的站在櫃台前等，頭上是點的菜和倒數；出餐後就走掉', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': DateTime.now().toIso8601String(),
        'stall_menu': ['chicken_cutlet'],
        'stall_stock': 40,
        'stall_order_next': '',
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(store.stallOrder?.foodId, 'chicken_cutlet', reason: '在夜市街也會有客人點餐');
      expect(find.byKey(const ValueKey('street_order_wait')), findsNothing, reason: '還在走過來，還沒開口');
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const ValueKey('street_queue_waiting')), findsOneWidget, reason: '站在櫃台前等');
      expect(find.byKey(const ValueKey('street_order_wait')), findsOneWidget);
      expect(find.textContaining('等原味雞排中…'), findsOneWidget);

      await (await SharedPreferences.getInstance()).setInt('stall_order_queue', 1); // 這一批只剩這位
      await store.serveStallOrder('chicken_cutlet', [CookGrade.good]);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.byKey(const ValueKey('street_order_wait')), findsNothing, reason: '出餐後不用再等');
      expect(find.byKey(const ValueKey('street_queue_waiting')), findsNothing);
    });

    testWidgets('夜市街和攤位裡排隊的是同樣的人、同樣的順序；去排隊的路人不會同時在街上散步', (tester) async {
      // 找一個第一位是街上路人的號碼
      final start = List.generate(30, (n) => n).firstWhere((n) => StallCustomers.of(n).image.contains('walker_1.'));
      await pumpHome(tester, saved: {
        'coins': 1000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_flavors': ['original', 'saltPepper', 'spicy'],
        'stall_stock': 40,
        'stall_order_food': 'chicken_cutlet',
        'stall_order_flavors': ['spicy'],
        'stall_order_until': DateTime.now().add(const Duration(minutes: 20)).toIso8601String(),
        'stall_order_queue': 3,
        'stall_order_customer': start,
      });
      String? face(String key) {
        final at = find.byKey(ValueKey(key));
        if (at.evaluate().isEmpty) return null;
        final image = tester.widget<Image>(find.descendant(of: at, matching: find.byType(Image)));
        return (image.image as AssetImage).assetName;
      }

      List<String?> outside() => [for (var i = 0; i < 4; i++) face('street_queue_$i')];
      List<String?> inside() => [for (var i = 0; i < 4; i++) face('stall_customer_$i')];
      List<String?> expected(int from, int count) =>
          [for (var i = 0; i < 4; i++) i < count ? StallCustomers.of(from + i).image : null];

      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      expect(outside(), expected(start, 3));
      expect(
          find.byWidgetPredicate((w) =>
              w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/street/walker_1.png'),
          findsOneWidget,
          reason: '在排隊就不在街上散步');
      await tapAndSettle(tester, find.byKey(const ValueKey('open_stall')));
      expect(inside(), expected(start, 3));

      // 走了一位：兩邊都往前補
      await store.serveStallOrder('chicken_cutlet', [CookGrade.good]);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(inside(), expected(start + 1, 2));
      await tester.pageBack();
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(outside(), expected(start + 1, 2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：矮的攤位視窗補上小資訊，可以先買遊戲券、在金幣攤看廣告領金幣、去每日任務', (tester) async {
      await pumpHome(tester, saved: {...fishOpen, 'coins': 1000, 'stall_last': DateTime.now().toIso8601String()});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      // 撈金魚：遊戲券格子按下去是買券視窗，買了放著
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_fish')));
      final tickets = store.playTickets;
      await tapAndSettle(tester, find.byKey(const ValueKey('street_info_tickets')));
      expect(find.text('遊戲券用完了'), findsNothing, reason: '還有券，標題不是用完了');
      await tapAndSettle(tester, find.byKey(const ValueKey('ticket_buy')));
      expect(store.playTickets, tickets + 1);
      expect(store.coins, 1000 - ProgressStore.playTicketCoins);
      expect(find.byType(GoldfishScreen), findsNothing, reason: '只買券，不會直接開始');
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('street_info_tickets')), matching: find.text('×${tickets + 1}')),
          findsOneWidget);
      // 金幣攤：看廣告直接領金幣；每日任務格子打開每日任務
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_coins')));
      expect(
          find.descendant(of: find.byKey(const ValueKey('street_info_daily')), matching: find.textContaining('項可以領')),
          findsOneWidget);
      final coins = store.coins, left = store.shopAdCoinsLeft;
      await tapAndSettle(tester, find.byKey(const ValueKey('street_info_ad_coins')));
      expect(store.coins, coins + shopAdCoins);
      expect(store.shopAdCoinsLeft, left - 1);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('street_info_ad_coins')), matching: find.text('今天還有 ${left - 1} 次')),
          findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_info_daily')));
      expect(find.byType(DailyScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市街：走到哪一攤，街景都一樣大', (tester) async {
      await pumpHome(tester, saved: {'coins': 1000, 'stall_last': DateTime.now().toIso8601String()});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      double height() => tester.getSize(find.byKey(const ValueKey('street_scroll'))).height;
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      final first = height();
      for (final s in StreetStall.values) {
        await tapAndSettle(tester, find.byKey(ValueKey('street_dot_${s.name}')));
        expect(height(), first, reason: s.name);
      }
    });

    testWidgets('夜市街：客人都是用走的，不會突然出現或消失', (tester) async {
      await pumpHome(tester, saved: {
        'coins': 1000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_flavors': ['original', 'saltPepper', 'spicy'],
        'stall_stock': 40,
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      final screen = tester.getRect(find.byKey(const ValueKey('street_scroll')));
      final sitOf = {for (final d in StallDiners.all) d.sit: d.image};
      Map<String, double> people() {
        final at = <String, double>{};
        for (final e in find.byType(Image).evaluate()) {
          if ((e.widget as Image).image case AssetImage(:final assetName)
              when sitOf.containsKey(assetName) || StallDiners.all.any((d) => d.image == assetName)) {
            at[sitOf[assetName] ?? assetName] = tester.getCenter(find.byWidget(e.widget)).dx;
          }
        }
        return at;
      }

      bool inside(double x) => x > screen.left + 5 && x < screen.right - 5;
      var last = people();
      var noticed = false, moved = 0;
      for (var t = 0; t < 1200; t++) {
        await tester.pump(const Duration(milliseconds: 100));
        final now = people();
        for (final who in {...last.keys, ...now.keys}) {
          final a = last[who], b = now[who];
          if (a != null && b != null) {
            if (inside(a) || inside(b)) expect((a - b).abs(), lessThan(30), reason: '第 $t 格 $who：$a → $b');
          } else {
            expect(inside((a ?? b)!), isFalse, reason: '第 $t 格 $who 突然${a == null ? '出現' : '消失'}在 ${a ?? b}');
            moved++;
          }
        }
        noticed |= find.byKey(const ValueKey('street_notice')).evaluate().isNotEmpty;
        last = now;
      }
      expect(noticed, isTrue, reason: '看到攤位會停下來說一句');
      expect(moved, greaterThan(0), reason: '有人從畫面外走進來或走出去');
    });

    testWidgets('夜市街：三張板凳隨機輪流坐不同客人；同一個人不會同時坐兩張、也不會又坐又在街上', (tester) async {
      await pumpHome(tester, saved: {
        'coins': 1000,
        'stall_last': DateTime.now().toIso8601String(),
        'stall_flavors': ['original', 'saltPepper', 'spicy'],
        'stall_stock': 40,
      });
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      String? sitting(int i) {
        final at = find.byKey(ValueKey('street_seat_sit_$i'));
        return at.evaluate().isEmpty ? null : (tester.widget<Image>(at).image as AssetImage).assetName;
      }

      Finder standing(String image) => find
          .byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == image);
      final bySitArt = {for (final d in StallDiners.all) d.sit: d.image};

      expect([0, 1, 2].map(sitting), everyElement(isNotNull), reason: '生意好：一進來三張都有人');
      bool flipped(int i) =>
          tester
              .widget<Transform>(
                  find.ancestor(of: find.byKey(ValueKey('street_seat_sit_$i')), matching: find.byType(Transform)).first)
              .transform
              .storage[0] <
          0;
      expect([0, 1, 2].map(flipped), [false, false, true], reason: '最右邊那位朝左，大家都面向攤位中間');
      final seen = [<String?>{}, <String?>{}, <String?>{}], lines = <String>{};
      final last = <String?>[null, null, null];
      final since = [0, 0, 0];
      for (var t = 0; t < 1500; t++) {
        await tester.pump(const Duration(milliseconds: 200));
        final now = [0, 1, 2].map(sitting).toList();
        final people = now.whereType<String>().toList();
        for (var i = 0; i < 3; i++) {
          expect(find.byKey(ValueKey('street_stool_$i')), now[i] == null ? findsOneWidget : findsNothing,
              reason: '板凳一直都在：沒人坐是空的，有人坐就是坐著的那張');
        }
        expect(people.toSet(), hasLength(people.length), reason: '不會有兩個一樣的人');
        for (var i = 0; i < 3; i++) {
          seen[i].add(now[i]);
          if (now[i] != last[i]) {
            last[i] = now[i];
            since[i] = t;
          }
          // 坐滿 1 秒後（淡出完）街上就沒有另一個他
          if (now[i] != null && t - since[i] > 5) {
            expect(standing(bySitArt[now[i]]!), findsNothing, reason: now[i]);
          }
        }
        final talking = [0, 1, 2].where((i) => find.byKey(ValueKey('street_seat_line_$i')).evaluate().isNotEmpty);
        expect(talking.length, lessThanOrEqualTo(1), reason: '同時只有一位說話');
        for (final i in talking) {
          lines.add(tester.widget<SpeechBubble>(find.byKey(ValueKey('street_seat_line_$i'))).text);
        }
      }
      for (final s in seen) {
        expect(s, contains(null), reason: '中間會空著');
        expect(s.length, greaterThanOrEqualTo(4), reason: '每張板凳都換過好幾位：$s');
      }
      expect(seen.expand((s) => s).toSet().length, greaterThanOrEqualTo(8), reason: '不是固定那幾位');
      expect(lines.length, greaterThanOrEqualTo(4), reason: '$lines');

      // 有人排隊：右邊板凳讓出來；排隊的那位不會同時坐著
      final prefs = await SharedPreferences.getInstance();
      for (final who in ['walker_8.', 'walker_3.']) {
        final n = List.generate(30, (n) => n).firstWhere((n) => StallCustomers.of(n).image.contains(who));
        await prefs.setInt('stall_order_customer', n);
        await prefs.setInt('stall_order_queue', 1);
        await prefs.setString('stall_order_food', 'chicken_cutlet');
        await prefs.setStringList('stall_order_flavors', ['spicy']);
        await prefs.setString('stall_order_until', DateTime.now().add(const Duration(minutes: 20)).toIso8601String());
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        for (var t = 0; t < 300; t++) {
          await tester.pump(const Duration(milliseconds: 500));
          expect(sitting(2), isNull, reason: '排隊第一位站在這裡');
          for (final i in [0, 1]) {
            if (sitting(i) case final sit?) expect(bySitArt[sit], isNot(contains(who)));
          }
        }
      }
      expect(tester.takeException(), isNull);
    });

    test('坐著吃的客人：圖都在、名單不重複', () {
      expect(StallDiners.all.map((d) => d.image).toSet(), hasLength(StallDiners.all.length));
      for (final d in StallDiners.all) {
        expect(File(d.image).existsSync(), isTrue, reason: d.image);
        expect(File(d.sit).existsSync(), isTrue, reason: d.sit);
      }
    });

    testWidgets('夜市街：我的攤位有人氣火焰，櫃台前只站著真的在排隊的客人', (tester) async {
      Finder badge(Finder what) =>
          find.descendant(of: find.byKey(const ValueKey('street_mine_popularity')), matching: what);
      int flames() => badge(find.text('🔥')).evaluate().length;
      int queue() => [0, 1, 2].where((i) => find.byKey(ValueKey('street_queue_$i')).evaluate().isNotEmpty).length;
      Future<void> reopenStreet() async {
        await tapAndSettle(tester, find.byKey(const ValueKey('back')));
        await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      }

      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.descendant(of: find.byKey(const ValueKey('street_mine_popularity')), matching: find.text('尚未開張')),
          findsOneWidget);
      expect(queue(), 0);

      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall(); // 1 道菜：普通
      await reopenStreet();
      expect(flames(), 2);
      expect(badge(find.text('普通')), findsNothing, reason: '只有火焰不加字');
      expect(queue(), 0, reason: '還沒有客人點餐');

      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('stall_flavors', ['original', 'saltPepper', 'spicy']);
      await prefs.setInt('stall_stock', 40);
      await prefs.setInt('stall_order_queue', 3);
      await reopenStreet();
      expect(flames(), 3, reason: '熱門');
      expect(badge(find.text('熱門')), findsNothing, reason: '只有火焰不加字');
      expect(queue(), 3);
      expect(find.bySemanticsLabel('人氣：熱門'), findsOneWidget);

      await prefs.setInt('stall_stock', 0);
      await prefs.setInt('stall_order_queue', 0);
      await reopenStreet();
      expect(find.descendant(of: find.byKey(const ValueKey('street_mine_popularity')), matching: find.text('賣完了')),
          findsOneWidget);
      expect(queue(), 3, reason: '人氣高，客人站著等補貨');
    });

    testWidgets('設定裡也可以打開玩法說明', (tester) async {
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('settings')));
      await tester.scrollUntilVisible(find.byKey(const ValueKey('settings_howto')), 100);
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('settings_howto')));
      expect(find.byType(HowToPlayScreen), findsOneWidget);
    });

    testWidgets('夜市街和我的攤位在小螢幕上不跑版', (tester) async {
      await pumpHome(tester, saved: {
        'stall_last': twoHoursAgo(),
        'stall_menu': ['bubble_tea']
      });
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      await tester.pump();
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(tester.takeException(), isNull, reason: '夜市街');
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapOpenStall(tester);
      expect(tester.takeException(), isNull, reason: '我的攤位');
    });
  });

  group('卡背加成公告', () {
    testWidgets('老玩家更新後回到首頁跳一次公告，按「去看卡背」打開卡背商店', (tester) async {
      await pumpHome(tester, saved: {'skin_intro_shown': '', 'stat_level_games': 3});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('新功能：卡背加成！'), findsOneWidget);
      expect(store.skinIntroShown, isTrue);
      await tester.tap(find.byKey(const ValueKey('skin_intro_go')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('skin_collection')), findsOneWidget);

      // 回到首頁不會再跳
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('新功能：卡背加成！'), findsNothing);
    });

    testWidgets('還沒玩過的新玩家不跳公告', (tester) async {
      await pumpHome(tester, saved: {'skin_intro_shown': ''});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('新功能：卡背加成！'), findsNothing);
      expect(store.skinIntroShown, isFalse);
    });
  });

  testWidgets('彈珠台、夾娃娃卡背：攤位開張前買不到，排在最後顯示即將開張', (tester) async {
    await setUpStore(tester, {'coins': 99999});
    await tester.pumpWidget(MaterialApp(
      home: ShopScreen(
          store: store,
          sounds: sounds,
          purchases: DevPurchaseService(enabled: true),
          stall: ShopStall.cards,
          initialTab: ShopScreen.skinsTab),
    ));
    await tester.pumpAndSettle();
    expect(ShopScreen.sortedSkins.map((s) => s.id).skip(ShopScreen.sortedSkins.length - 2), ['pinball', 'claw']);
    final tile = find.byKey(const ValueKey('skin_claw'));
    await tester.scrollUntilVisible(tile, 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.descendant(of: tile, matching: find.text('🔒 即將開張')), findsOneWidget);
    expect(find.descendant(of: tile, matching: find.text('夾娃娃攤 +15%')), findsOneWidget);
    await tester.tap(tile);
    await tester.pump();
    expect(find.text('夾娃娃攤還在準備中，開張後玩這攤達成條件就能解鎖這款卡背'), findsOneWidget);
    expect(store.ownedSkins.contains('claw'), isFalse);
    expect(store.coins, 99999);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('鹹酥雞要攤車 Lv.4、霓虹招牌要 Lv.10 才能買', (tester) async {
    expect(skinById('fried_chicken').stallLevel, 4);
    expect(skinById('neon').stallLevel, 10);
    await setUpStore(tester, {'coins': 99999, 'stall_level': 4});
    await tester.pumpWidget(MaterialApp(
      home: ShopScreen(
          store: store,
          sounds: sounds,
          purchases: DevPurchaseService(enabled: true),
          stall: ShopStall.cards,
          initialTab: ShopScreen.skinsTab),
    ));
    await tester.pumpAndSettle();
    final neon = find.byKey(const ValueKey('skin_neon'));
    await tester.scrollUntilVisible(neon, 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.descendant(of: neon, matching: findCoinText('🔒 攤車 Lv.10・🪙 20000')), findsOneWidget);
    await tester.tap(neon);
    await tester.pump();
    expect(find.text('攤車升到 Lv.10 就能買霓虹招牌卡背'), findsOneWidget);
    expect(store.ownedSkins.contains('neon'), isFalse);
    expect(await store.buySkin(skinById('neon')), isFalse);
    expect(store.coins, 99999);

    // Lv.4 已經可以買鹹酥雞
    expect(store.skinStallReady(skinById('fried_chicken')), isTrue);
    expect(await store.buySkin(skinById('fried_chicken')), isTrue);
    await tester.pump(const Duration(seconds: 4));
  });

  test('攤車等級不夠的卡背不算「買得起」', () async {
    SharedPreferences.setMockInitialValues({'coins': 8000, 'owned_skins': ['milk_tea', 'fireworks', 'fortune', 'goldfish', 'starry', 'balloon', 'mahjong', 'ringtoss', 'pokepoke', 'lantern_fest']});
    final s = await ProgressStore.load();
    expect(s.skinAffordable, isFalse, reason: '只剩鹹酥雞買得起，但攤車才 Lv.1');
  });

  group('商店的卡背加成標籤', () {
    Future<void> pumpStalls(WidgetTester tester, int coins) async {
      await setUpStore(tester, {'coins': coins});
      await tester.pumpWidget(MaterialApp(
        home: ShopScreen(
            store: store, sounds: sounds, purchases: DevPurchaseService(enabled: true), initialTab: ShopScreen.stallsTab),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('記憶翻牌攤入口標「加成」，買得起新卡背時亮紅點', (tester) async {
      await pumpStalls(tester, 2000);
      final entry = find.byKey(const ValueKey('shop_cards_stall'));
      expect(find.descendant(of: entry, matching: find.text('加成')), findsOneWidget);
      expect(find.descendant(of: entry, matching: find.byKey(const ValueKey('skin_bonus_dot'))), findsOneWidget);

      await tester.tap(entry);
      await tester.pumpAndSettle();
      final tab = find.byKey(const ValueKey('tab_skins'));
      expect(find.descendant(of: tab, matching: find.text('加成')), findsOneWidget);
      expect(find.descendant(of: tab, matching: find.byKey(const ValueKey('skin_bonus_dot'))), findsOneWidget);
    });

    testWidgets('金幣不夠時只有標籤、沒有紅點', (tester) async {
      await pumpStalls(tester, 100);
      expect(find.byKey(const ValueKey('skin_bonus_tag')), findsOneWidget);
      expect(find.byKey(const ValueKey('skin_bonus_dot')), findsNothing);
    });
  });

  group('大胃王賽季', () {
    // 把「這個月」當成有賽季（內容借用 1 月的限定燈串和卡背），不管哪天跑測試都一樣
    late ScoreSeason season;
    setUp(() {
      season = ScoreSeason(id: seasonIdAt(DateTime.now()), decor: StallDecor.lightsNewYear, skinId: 'season_2027_01');
      ScoreSeason.debugSeasons = [season];
    });
    Map<String, Object> seasonSaved({int best = 0, List<String> claimed = const []}) => {
          'season_best_${season.id}': best,
          'season_claimed_${season.id}': claimed,
          'season_intro_seen': season.id,
        };

    testWidgets('夜市街翻牌攤：標題旁有賽季按鈕，點了看本季最高分、四個門檻和下一個獎勵', (tester) async {
      await pumpHome(tester, saved: seasonSaved(best: 60000, claimed: ['tickets', 'items']));
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_season')));
      expect(find.byKey(const ValueKey('season_info')), findsOneWidget);
      expect(find.text(season.title), findsOneWidget);
      expect(find.text('本季最高 60000 分'), findsOneWidget);
      Finder check(SeasonTier t) => find.descendant(
          of: find.byKey(ValueKey('season_tier_${t.name}')), matching: find.byIcon(Icons.check_circle_rounded));
      expect(check(SeasonTier.tickets), findsOneWidget);
      expect(check(SeasonTier.items), findsOneWidget);
      expect(check(SeasonTier.decor), findsNothing);
      expect(check(SeasonTier.skin), findsNothing);
      expect(find.text('再 40000 分拿限定燈串「新春燈籠」'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapAndSettle(tester, find.byKey(const ValueKey('season_info_ok')));
      expect(find.byKey(const ValueKey('season_info')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_fish')));
      expect(find.byKey(const ValueKey('street_season')), findsNothing, reason: '只有翻牌攤有');
    });

    FakeSeasonBoard fakeBoard({bool online = true}) => FakeSeasonBoard(
          online: online,
          standing: SeasonStanding(
            top: const [
              SeasonEntry(uid: 'a', name: '阿嬤的雞排', score: 412600, rank: 1),
              SeasonEntry(uid: 'b', name: '壞名字', score: 300000, rank: 2, flagged: true),
              SeasonEntry(uid: 'c', name: null, score: 200000, rank: 3),
              SeasonEntry(uid: 'd', name: '小明炸物', score: 100000, rank: 4),
            ],
            me: const SeasonEntry(uid: 'me', name: 'XDD', score: 60000, rank: 57),
            total: 230,
          ),
        );

    testWidgets('排行榜圖示（Android 沒有 Game Center 也有）打開賽季排行榜：名次、前幾名、自己那一行、名次獎勵', (tester) async {
      final board = fakeBoard();
      await pumpHome(tester, saved: {...seasonSaved(best: 60000), 'stall_name': 'XDD'}, seasonBoard: board);
      await tapAndSettle(tester, find.byKey(const ValueKey('home_leaderboard')));
      expect(find.byKey(const ValueKey('season_board_header')), findsOneWidget);
      expect(find.text(season.title), findsOneWidget);
      expect(find.text('你是第 57 名・共 230 人'), findsOneWidget);
      expect(find.text('阿嬤的雞排'), findsOneWidget);
      expect(find.text('壞名字'), findsNothing, reason: '被檢舉、還沒核准：顯示替代名稱');
      expect(find.text(substituteName('b')), findsOneWidget);
      expect(find.text(substituteName('c')), findsOneWidget, reason: '沒給名字');
      expect(find.byKey(const ValueKey('season_row_me')), findsOneWidget, reason: '不在前幾名：最後面另外列自己');
      expect(board.sent, [(60000, 'XDD')], reason: '打開時補送還沒送的本季最高分');
      await tester.scrollUntilVisible(find.byKey(const ValueKey('season_board_rewards')), 300,
          scrollable: find.descendant(of: find.byKey(const ValueKey('season_board_list')), matching: find.byType(Scrollable)).first);
      expect(find.byKey(const ValueKey('season_board_global')), findsNothing, reason: '沒有 Game Center');
      expect(tester.takeException(), isNull);
    });

    testWidgets('連不上排行榜：顯示再試一次，連上後出現榜單', (tester) async {
      final board = fakeBoard(online: false);
      await pumpHome(tester, saved: seasonSaved(), seasonBoard: board);
      await tapAndSettle(tester, find.byKey(const ValueKey('home_leaderboard')));
      expect(find.byKey(const ValueKey('season_board_offline')), findsOneWidget);
      expect(find.text('還沒上榜，玩一局大胃王就上榜'), findsOneWidget);
      board.online = true;
      await tapAndSettle(tester, find.byKey(const ValueKey('season_board_retry')));
      expect(find.byKey(const ValueKey('season_board_offline')), findsNothing);
      expect(find.text('阿嬤的雞排'), findsOneWidget);
    });

    testWidgets('長按別人的名字：不要再顯示（只對自己）、檢舉（送出並先換成替代名稱）；自己那一行長按沒反應', (tester) async {
      final board = fakeBoard();
      await pumpHome(tester, saved: seasonSaved(), seasonBoard: board);
      await tapAndSettle(tester, find.byKey(const ValueKey('home_leaderboard')));

      await tester.longPress(find.byKey(const ValueKey('season_row_a')));
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('season_hide')));
      expect(find.text('阿嬤的雞排'), findsNothing);
      expect(find.text(substituteName('a')), findsOneWidget);
      expect(store.seasonHidden, {'a'});
      expect(board.reported, isEmpty);

      await tester.longPress(find.byKey(const ValueKey('season_row_d')));
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('season_report')));
      expect(board.reported, ['d']);
      expect(find.text('小明炸物'), findsNothing);
      expect(find.text('已檢舉，我們會盡快處理'), findsOneWidget);

      await tester.longPress(find.byKey(const ValueKey('season_row_me')));
      await settle(tester);
      expect(find.byKey(const ValueKey('season_report')), findsNothing);
    });

    testWidgets('夜市街賽季視窗的「看排行榜」打開賽季排行榜；沒有賽季也沒有 Game Center 就沒有排行榜圖示', (tester) async {
      await pumpHome(tester, saved: seasonSaved(), seasonBoard: fakeBoard());
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byKey(const ValueKey('street_leaderboard')), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_season')));
      await tapAndSettle(tester, find.byKey(const ValueKey('season_info_board')));
      expect(find.byKey(const ValueKey('season_info')), findsNothing);
      expect(find.byKey(const ValueKey('season_board_header')), findsOneWidget);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('season_board_play')), 300,
          scrollable: find.descendant(of: find.byKey(const ValueKey('season_board_list')), matching: find.byType(Scrollable)).first);
      expect(find.byKey(const ValueKey('season_board_play')), findsOneWidget, reason: '從夜市街來的可以直接去玩');

      ScoreSeason.debugSeasons = const [];
      await pumpHome(tester, seasonBoard: fakeBoard());
      expect(find.byKey(const ValueKey('home_leaderboard')), findsNothing);
    });

    testWidgets('首頁金色賽季橫幅顯示名次、點了開排行榜；夜市街賽季按鈕也顯示名次', (tester) async {
      await pumpHome(tester, saved: seasonSaved(best: 60000), seasonBoard: fakeBoard());
      await settle(tester);
      expect(find.text('${season.title}・你是第 57 名'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('home_season_banner')));
      expect(find.byKey(const ValueKey('season_board_header')), findsOneWidget);
      Navigator.of(tester.element(find.byKey(const ValueKey('season_board_header')))).pop();
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      expect(find.text('🏆 第 57 名'), findsOneWidget);
    });

    testWidgets('夜市街撈金魚攤旁邊是冠軍攤位：照上季冠軍現在的等級和裝潢畫，招牌寫他的名字', (tester) async {
      // 上個月也有一季，冠軍是「阿嬤的雞排」（後台核准過），攤位 Lv.7、星星燈串、招財貓
      final now = DateTime.now();
      final last = ScoreSeason(
          id: seasonIdAt(DateTime(now.year, now.month, 1).subtract(const Duration(days: 3))),
          decor: StallDecor.lightsNewYear,
          skinId: 'season_2027_01');
      ScoreSeason.debugSeasons = [last, season];
      final board = FakeSeasonBoard(
        champion: SeasonChampion(
          season: last,
          entry: const SeasonEntry(uid: 'champ', name: '阿嬤的雞排', score: 412600, rank: 1, approved: true),
          stall: const StallShowcase(level: 7, lights: StallDecor.lightsStar, ornament: StallDecor.luckyCat),
        ),
      );
      await pumpHome(tester, saved: seasonSaved(best: 60000), seasonBoard: board);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_champion')));
      await tester.pump(const Duration(seconds: 1)); // 從我的攤位走過來要走三格
      await settle(tester);
      expect(tester.getCenter(find.byKey(const ValueKey('street_stall_champion'))).dx, closeTo(393 / 2, 2),
          reason: '鏡頭停在冠軍攤位');
      expect(find.byKey(const ValueKey('street_champion_look_shop')), findsOneWidget, reason: 'Lv.7 是店面');
      expect(find.byKey(const ValueKey('street_champion_lights')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_champion_ornament')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_champion_crown')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_champion_sign_text')), findsOneWidget);
      expect((tester.widget<Text>(find.byKey(const ValueKey('street_champion_sign_text')))).data, '阿嬤的雞排');
      expect(find.text('${last.month} 月冠軍'), findsOneWidget);
      expect(find.text('412600 分・攤位 Lv.7'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tapAndSettle(tester, find.byKey(const ValueKey('champion_board')));
      expect(find.byKey(const ValueKey('season_board_header')), findsOneWidget, reason: '面板按鈕開本季排行榜');
      Navigator.of(tester.element(find.byKey(const ValueKey('season_board_header')))).pop();
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_stall_champion')));
      expect(find.byKey(const ValueKey('season_board_header')), findsOneWidget, reason: '點冠軍攤位本身也開排行榜');
      Navigator.of(tester.element(find.byKey(const ValueKey('season_board_header')))).pop();
      await settle(tester);

      // 還沒有冠軍（第一季還沒結束）：空攤車，招牌寫「冠軍攤位」，金牌寫「虛位以待」
      ScoreSeason.debugSeasons = [season];
      await tester.pumpWidget(Container());
      await pumpHome(tester, saved: seasonSaved(best: 60000), seasonBoard: FakeSeasonBoard());
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_champion')));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect((tester.widget<Text>(find.byKey(const ValueKey('street_champion_sign_text')))).data, '冠軍攤位');
      expect(find.text('虛位以待'), findsOneWidget);
      expect(find.byKey(const ValueKey('street_champion_crown')), findsNothing);
      expect(find.byKey(const ValueKey('champion_board')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('夜市入口牌樓掛上季冠軍紅布條：寫名字和分數，點了開上季排行榜；還沒有上季冠軍時布條和冠軍攤位都擺本季目前第一名', (tester) async {
      final now = DateTime.now();
      final last = ScoreSeason(
          id: seasonIdAt(DateTime(now.year, now.month, 1).subtract(const Duration(days: 3))),
          decor: StallDecor.lightsNewYear,
          skinId: 'season_2027_01');
      ScoreSeason.debugSeasons = [last, season];
      final board = fakeBoard()
        ..champion = SeasonChampion(
          season: last,
          entry: const SeasonEntry(uid: 'champ', name: '阿嬤的雞排', score: 412600, rank: 1, approved: true),
          stall: const StallShowcase(level: 7),
        );
      await pumpHome(tester, saved: seasonSaved(best: 60000), seasonBoard: board);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byKey(const ValueKey('street_gate_banner')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const ValueKey('street_gate_champion_name'))).data, '阿嬤的雞排');
      expect(find.text('${last.month} 月大胃王冠軍'), findsOneWidget);
      expect(find.text('✦ 412600 分 ✦'), findsOneWidget);
      expect(find.text('👆 點布條看 ${last.month} 月完整榜單'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tapAndSettle(tester, find.byKey(const ValueKey('street_gate_board')));
      expect(find.byKey(const ValueKey('season_board_header')), findsOneWidget);
      expect(find.text(last.title), findsOneWidget, reason: '開的是上一季');
      expect(find.text('這季已經結束'), findsOneWidget);
      expect(find.byKey(const ValueKey('season_board_rewards')), findsNothing);
      expect(find.byKey(const ValueKey('season_board_play')), findsNothing);
      Navigator.of(tester.element(find.byKey(const ValueKey('season_board_header')))).pop();
      await settle(tester);

      // 第一季期間還沒有上季冠軍：先掛本季目前第一名，點了開本季排行榜
      ScoreSeason.debugSeasons = [season];
      await tester.pumpWidget(Container());
      final live = fakeBoard()
        ..champion = SeasonChampion(
          season: season,
          entry: const SeasonEntry(uid: 'lead', name: '深夜豆花達人', score: 300000, rank: 1, approved: true),
          stall: const StallShowcase(level: 4, lights: StallDecor.lightsStar),
        );
      await pumpHome(tester, saved: seasonSaved(best: 60000), seasonBoard: live);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(tester.widget<Text>(find.byKey(const ValueKey('street_gate_champion_name'))).data, '深夜豆花達人');
      expect(find.text('${season.month} 月目前領先'), findsNWidgets(2), reason: '布條和冠軍攤位的金牌');
      expect(find.text('✦ 300000 分 ✦'), findsOneWidget);
      expect(find.text('👆 點布條看本季排行榜'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('street_gate_banner')));
      expect(find.text(season.title), findsOneWidget, reason: '開的是本季');
      expect(find.text('這季已經結束'), findsNothing);
      Navigator.of(tester.element(find.byKey(const ValueKey('season_board_header')))).pop();
      await settle(tester);
      // 冠軍攤位也先擺目前第一名的攤位
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_champion')));
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect((tester.widget<Text>(find.byKey(const ValueKey('street_champion_sign_text')))).data, '深夜豆花達人');
      expect(find.byKey(const ValueKey('street_champion_lights')), findsOneWidget);
      expect(find.byKey(const ValueKey('street_champion_crown')), findsOneWidget);
      expect(find.text('目前成績'), findsOneWidget);
      expect(find.text('300000 分・攤位 Lv.4'), findsOneWidget);
      expect(find.text('賽季還沒結束，誰拿第一名，這間攤位就換成誰的！'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 本季也還沒人上榜：牌樓不掛布條
      await tester.pumpWidget(Container());
      await pumpHome(tester, saved: seasonSaved(best: 60000), seasonBoard: FakeSeasonBoard());
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      expect(find.byKey(const ValueKey('street_gate_banner')), findsNothing);
    });

    testWidgets('首頁橫幅：還沒上榜顯示「看排行榜」；沒有賽季不顯示', (tester) async {
      await pumpHome(tester, saved: seasonSaved(), seasonBoard: FakeSeasonBoard());
      await settle(tester);
      expect(find.text('${season.title}・看排行榜'), findsOneWidget);
      ScoreSeason.debugSeasons = const [];
      await pumpHome(tester, seasonBoard: FakeSeasonBoard());
      await settle(tester);
      expect(find.byKey(const ValueKey('home_season_banner')), findsNothing);
    });

    testWidgets('大胃王結算：顯示本季名次，比開局前進步的話標出進步幾名', (tester) async {
      final board = fakeBoard();
      await pumpHome(tester, saved: seasonSaved(best: 60000), seasonBoard: board);
      await settle(tester);
      await openMode(tester, 'endless');
      // 開局時是第 57 名；這局打完變第 50 名
      board.standing = SeasonStanding(
          top: board.standing!.top,
          me: const SeasonEntry(uid: 'me', name: 'XDD', score: 70000, rank: 50),
          total: 230);
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      expect(find.text('🏆 本季排行第 50 名（▲7）'), findsOneWidget);
    });

    testWidgets('Android 沒有 Game Center：有賽季時首頁按鈕叫「排行榜」，分頁最上面是賽季卡；沒賽季維持「成就」', (tester) async {
      await pumpHome(tester, saved: seasonSaved(best: 60000), seasonBoard: fakeBoard());
      await settle(tester);
      expect(find.text('排行榜'), findsWidgets);
      await tapAndSettle(tester, find.byKey(const ValueKey('achievements')));
      expect(find.byKey(const ValueKey('tab_achievements')), findsOneWidget);
      expect(find.byKey(const ValueKey('board_season')), findsOneWidget);
      expect(find.text('第 57 名'), findsOneWidget);
      expect(find.byKey(const ValueKey('board_endless')), findsNothing, reason: '沒有 Game Center 的榜');
      expect(find.byKey(const ValueKey('board_all')), findsNothing);
      await tapAndSettle(tester, find.byKey(const ValueKey('board_season')));
      expect(find.byKey(const ValueKey('season_board_header')), findsOneWidget);

      ScoreSeason.debugSeasons = const [];
      await tester.pumpWidget(Container());
      await pumpHome(tester, seasonBoard: fakeBoard());
      await settle(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('achievements')));
      expect(find.byKey(const ValueKey('tab_achievements')), findsNothing, reason: '沒有排行榜：直接是成就頁');
    });

    testWidgets('攤位名稱有髒話或聯絡方式不能存，改了就可以', (tester) async {
      await pumpHome(tester, saved: {'coins': StallStats.openCost});
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_mine')));
      await tapOpenStall(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('stall_rename')));
      await tester.enterText(find.byKey(const ValueKey('stall_name_field')), '加賴abc');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('stall_name_save')));
      await settle(tester);
      expect(find.text('這個名字不能用喔，換一個吧'), findsOneWidget);
      expect(find.byKey(const ValueKey('stall_name_confirm')), findsNothing);
      await tester.enterText(find.byKey(const ValueKey('stall_name_field')), '阿嬤的雞排');
      await tester.pump();
      expect(find.text('這個名字不能用喔，換一個吧'), findsNothing);
      await saveStallName(tester);
      expect(store.stallName, '阿嬤的雞排');
    });

    testWidgets('沒有賽季的月份：夜市街不顯示賽季按鈕', (tester) async {
      ScoreSeason.debugSeasons = const [];
      await pumpHome(tester);
      await tapAndSettle(tester, find.byKey(const ValueKey('play')));
      await tapAndSettle(tester, find.byKey(const ValueKey('street_dot_cards')));
      expect(find.byKey(const ValueKey('street_season')), findsNothing);
    });

    testWidgets('大胃王結算：顯示剛拿到的賽季獎勵和離下一個門檻還差多少；每日挑戰不算', (tester) async {
      // 本季最高已經 1 萬分但還沒領（例如上一局領獎前關掉 App）：這局結束就發
      await pumpHome(tester, saved: seasonSaved(best: 10000));
      await openMode(tester, 'endless');
      await eatEndlessPair(tester);
      await fillEndlessTable(tester);
      expect(find.text('🎉 賽季獎勵：遊戲券 ×2'), findsOneWidget);
      expect(find.text('🏆 本季最高 10000 分・再 40000 分拿放大鏡、護身符各 ×2'), findsOneWidget);
      expect(store.boughtPlayTickets, 2);
      expect(store.seasonClaimed(season), {SeasonTier.tickets});
      expect(tester.takeException(), isNull);
    });

    testWidgets('每季第一次回首頁跳開季公告，只跳一次；還沒玩過的新玩家不跳', (tester) async {
      await pumpHome(tester, saved: {'stat_endless_rounds': 1});
      await tester.pump();
      await settle(tester);
      expect(find.byKey(const ValueKey('season_intro')), findsOneWidget);
      expect(find.text('🎉 ${season.title}開始！'), findsOneWidget);
      await tapAndSettle(tester, find.byKey(const ValueKey('season_info_ok')));
      expect(store.seasonIntroPending, isFalse);

      await tester.pumpWidget(Container());
      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(store: store, ads: ads, sounds: sounds, random: Random(1), previewSeconds: 0),
      ));
      await settle(tester);
      expect(find.byKey(const ValueKey('season_intro')), findsNothing, reason: '同一季不再跳');

      await pumpHome(tester); // 沒玩過
      await settle(tester);
      expect(find.byKey(const ValueKey('season_intro')), findsNothing);
    });

    testWidgets('商店卡背：本季限定卡背標「賽季限定」，點了說幾分拿得到；沒有賽季的月份看不到', (tester) async {
      Future<void> openSkins() async {
        await tester.pumpWidget(MaterialApp(
          home: ShopScreen(
              store: store,
              sounds: sounds,
              purchases: DevPurchaseService(enabled: true),
              initialTab: ShopScreen.skinsTab,
              stall: ShopStall.cards),
        ));
        await settle(tester);
      }

      Future<bool> scrollTo(Finder f) async {
        for (var i = 0; i < 12 && f.evaluate().isEmpty; i++) {
          await tester.drag(find.byType(GridView), const Offset(0, -400));
          await tester.pump();
        }
        return f.evaluate().isNotEmpty;
      }

      await setUpStore(tester, seasonSaved());
      await openSkins();
      final skin = find.byKey(const ValueKey('skin_season_2027_01'));
      expect(await scrollTo(skin), isTrue);
      expect(find.descendant(of: skin, matching: find.text('${season.month} 月賽季限定')), findsOneWidget);
      // 最後一排可能被下面的收藏加成面板蓋住，直接按那一格
      tester.widget<InkWell>(skin).onTap!();
      await tester.pump();
      expect(find.text('${season.title}：大胃王一局 20 萬分就能拿到'), findsOneWidget);
      expect(store.ownedSkins, isNot(contains('season_2027_01')), reason: '不能用金幣買');

      // 過季：這款卡背是以前那一季的，這個月沒有賽季
      ScoreSeason.debugSeasons = [ScoreSeason(id: '2000-01', decor: StallDecor.lightsNewYear, skinId: 'season_2027_01')];
      await setUpStore(tester, const {});
      await tester.pumpWidget(Container());
      await openSkins();
      expect(await scrollTo(find.byKey(const ValueKey('skin_season_2027_01'))), isFalse, reason: '過季就看不到（沒拿到的話）');
    });
  });
}
