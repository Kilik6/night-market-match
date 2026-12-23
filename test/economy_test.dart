import 'package:night_market_match/game/cutlet_flavor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/stall_unlock.dart';
import 'package:night_market_match/screens/how_to_play_screen.dart';
import 'package:night_market_match/services/screen_tracker.dart';
import 'package:night_market_match/game/items.dart';
import 'package:night_market_match/game/stall.dart';
import 'package:night_market_match/services/economy.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<(String, Map<String, Object>)> events;
  late DateTime now;

  Future<ProgressStore> load(Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    return ProgressStore.load(clock: () => now);
  }

  setUp(() {
    events = [];
    now = DateTime(2026, 12, 15, 20);
    Economy.debugSink = (name, params) => events.add((name, params));
  });
  tearDown(() => Economy.debugSink = null);

  test('沒有開統計時什麼都不送', () async {
    Economy.debugSink = null;
    expect(Economy.enabled, isFalse);
    final store = await load({});
    await store.addCoins(100, source: CoinSource.tour);
    expect(events, isEmpty);
  });

  test('賺金幣記來源和是不是看廣告；沒標來源（例如測試加錢）不記', () async {
    final store = await load({});
    await store.addCoins(120, source: CoinSource.endless);
    await store.addCoins(80, source: CoinSource.tour, ad: true);
    await store.addCoins(999);
    expect(events.map((e) => e.$1), ['earn_virtual_currency', 'earn_virtual_currency']);
    expect(events[0].$2, {'virtual_currency_name': 'coins', 'value': 120, 'source': 'endless', 'ad': 0});
    expect(events[1].$2, {'virtual_currency_name': 'coins', 'value': 80, 'source': 'tour', 'ad': 1});
    expect(store.coins, 1199);
  });

  test('簽到、商店看廣告、攤位收入都記到對的來源', () async {
    final store = await load({
      'foods': ['bubble_tea']
    });
    await store.checkIn();
    await store.claimShopAdCoins();
    await store.addCoins(StallStats.openCost); // 開張費
    await store.openStall();
    now = now.add(const Duration(hours: 1));
    await store.collectStall(doubled: true);
    final earned = [
      for (final (n, p) in events)
        if (n == 'earn_virtual_currency') (p['source'], p['value'], p['ad'])
    ];
    expect(earned, [('check_in', 20, 0), ('shop_ad', 100, 1), ('stall', 30, 1)]);
  });

  test('花金幣記買了什麼；買不起不記', () async {
    final store = await load({
      'coins': 3000,
      'foods': ['bubble_tea', 'grilled_squid']
    });
    await store.addCoins(StallStats.openCost); // 開張費
    await store.openStall();
    expect(await store.buyItem(ItemType.hourglass), isTrue);
    expect(await store.upgradeStall(), isTrue);
    expect(await store.addStallFlavor(CutletFlavor.spicy), isTrue);
    expect(await store.upgradeGear(GearType.abacus), isTrue);
    expect(await store.upgradeGear(GearType.abacus), isFalse, reason: '買不起');
    final spent = [
      for (final (n, p) in events)
        if (n == 'spend_virtual_currency') (p['item_name'], p['value'])
    ];
    expect(spent, [
      ('stall_open', 200),
      ('item_hourglass', 300),
      ('stall_level_2', 500),
      ('stall_dish_2', 150),
      ('gear_abacus_1', 2000)
    ]);
    expect(store.coins, 50);
  });

  test('開遊戲記一次經濟狀況', () async {
    final store = await load({
      'coins': 6400,
      'foods': ['bubble_tea'],
      'gear_abacus': 2,
    });
    await store.addCoins(StallStats.openCost); // 開張費
    await store.openStall();
    events.clear();
    store.logEconomySnapshot();
    expect(events.single.$1, 'economy_snapshot');
    expect(events.single.$2, containsPair('coins', 6400));
    expect(events.single.$2, containsPair('stall_level', 1));
    expect(events.single.$2, containsPair('stall_dishes', 1));
    expect(events.single.$2, containsPair('stall_stock', StallStats(level: 1, dishes: 1, stock: 0).maxStock),
        reason: '剛開張食材是滿的');
    expect(events.single.$2, containsPair('stall_stock_max', StallStats(level: 1, dishes: 1, stock: 0).maxStock));
    expect(events.single.$2, containsPair('tour_cleared', 0));
    expect(Economy.coinsRange(6400), '5k-20k');
    expect(Economy.coinsRange(0), '0-999');
    expect(Economy.coinsRange(80000), '50k+');
  });

  test('開遊戲記的食材是現在實際剩的（扣掉上次結算後賣掉的）、走透透過了幾攤；沒開張不送食材', () async {
    final store = await load({'coins': 0, 'stars_0': 3, 'stars_1': 1, 'stars_4': 2});
    store.logEconomySnapshot();
    expect(events.last.$2, containsPair('tour_cleared', 3));
    expect(events.last.$2.containsKey('stall_stock'), isFalse, reason: '還沒開張');

    await store.addCoins(StallStats.openCost);
    await store.openStall();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('stall_stock', 10);
    await prefs.setString('stall_last', now.subtract(const Duration(hours: 3)).toIso8601String());
    events.clear();
    store.logEconomySnapshot();
    final stock = events.single.$2['stall_stock']! as int;
    expect(stock, lessThan(10), reason: '過了 3 小時有客人買走');
    expect(stock, greaterThanOrEqualTo(0));
  });

  test('食材分段：賣光、1/4 以下、一半以下、一半以上、滿的', () {
    expect(Economy.stockRange(0, 40), 'empty');
    expect(Economy.stockRange(10, 40), 'low');
    expect(Economy.stockRange(20, 40), 'half');
    expect(Economy.stockRange(30, 40), 'most');
    expect(Economy.stockRange(40, 40), 'full');
  });

  test('攤位：開張、食材賣光、領收入（有沒有放到上限、看廣告）、升級和解鎖新功能都記', () async {
    final store = await load({'stall_unlock_checked': true, 'coins': 10000});
    await store.openStall();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('stall_stock', 3);
    events.clear();
    now = now.add(const Duration(hours: 2));
    await store.settleStall();
    expect(events.map((e) => e.$1), ['stall_stock_out']);
    await store.settleStall();
    expect(events.where((e) => e.$1 == 'stall_stock_out'), hasLength(1), reason: '賣光期間再結算不重複記');

    events.clear();
    await store.collectStall();
    final collect = events.firstWhere((e) => e.$1 == 'stall_collect').$2;
    expect(collect, containsPair('amount', 9));
    expect(collect, containsPair('capped', 0));
    expect(collect, containsPair('ad', 0));
    expect(collect, containsPair('stock_left', 0));

    events.clear();
    for (var i = 0; i < 3; i++) {
      await store.upgradeStall();
    }
    final named = [
      for (final (n, p) in events)
        if (n != 'spend_virtual_currency') (n, p['feature'] ?? p['stall_level'])
    ];
    expect(named, [
      ('stall_level_up', 2),
      ('stall_level_up', 3),
      ('stall_level_up', 4),
      ('feature_unlock', 'events'),
    ]);

    events.clear();
    await store.markStallFeatureSeen(StallFeature.events);
    await store.markStallFeatureSeen(StallFeature.events);
    expect(events.map((e) => e.$1), ['feature_first_open']);
  });

  test('老玩家升到 Lv.4 不記解鎖（本來就開了）；放滿 8 小時領收入記 capped', () async {
    final store = await load({
      'stall_last': now.toIso8601String(),
      'stall_menu': ['chicken_cutlet'],
      'stall_level': 3,
      'stall_stock': 500,
      'coins': 10000,
    });
    now = now.add(const Duration(hours: 9));
    events.clear();
    await store.collectStall(doubled: true);
    final collect = events.firstWhere((e) => e.$1 == 'stall_collect').$2;
    expect(collect, containsPair('capped', 1));
    expect(collect, containsPair('minutes', 480));
    expect(collect, containsPair('ad', 1));
    events.clear();
    await store.upgradeStall();
    expect(events.map((e) => e.$1), isNot(contains('feature_unlock')));
  });

  test('頁面名字：認得的頁面才有名字', () {
    expect(screenName(const HowToPlayScreen()), 'how_to_play');
    expect(screenName(const SizedBox()), isNull);
  });

  testWidgets('換頁統計：打開頁面記名字', (tester) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: nav,
      navigatorObservers: [ScreenTracker()],
      home: const SizedBox(),
    ));
    nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => const HowToPlayScreen()));
    await tester.pumpAndSettle();
    expect(events.where((e) => e.$1 == 'screen_view').map((e) => e.$2['screen_name']), ['how_to_play']);
  });

  test('一局開始、結束（過關、續命、中途離開）', () {
    Economy.levelStart('tour', level: 3);
    Economy.levelEnd('tour', success: true, level: 3, stars: 2, revived: true);
    Economy.levelEnd('endless', success: false, score: 120, quit: true);
    expect(events[0].$1, 'level_start');
    expect(events[0].$2, {'level_name': 'tour_3', 'mode': 'tour', 'level': 3});
    expect(events[1].$2, {
      'level_name': 'tour_3',
      'mode': 'tour',
      'success': 1,
      'level': 3,
      'stars': 2,
      'revived': 1,
      'quit': 0,
    });
    expect(events[2].$2, containsPair('level_name', 'endless'));
    expect(events[2].$2, containsPair('quit', 1));
  });

  test('新手導覽：每一步只記一次；跳過或走完時帶最後一步；走完後不再記', () async {
    final store = await load({});
    await store.beginTutorial();
    await store.noteTutorialStep('home_play');
    await store.noteTutorialStep('home_play');
    await store.markStreetIntroSeen();
    await store.noteTutorialStep('card_modes');
    await store.finishTutorial(skipped: true);
    await store.noteTutorialStep('level_select');
    final steps = [
      for (final (n, p) in events)
        if (n == 'tutorial_step') (p['step'], p['index'])
    ];
    expect(steps, [('home_play', 1), ('street_intro', 2), ('card_modes', 3)]);
    final skip = events.singleWhere((e) => e.$1 == 'tutorial_skip');
    expect(skip.$2, {'step': 'card_modes'});
  });
}
