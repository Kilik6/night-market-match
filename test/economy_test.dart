import 'package:night_market_match/game/cutlet_flavor.dart';
import 'package:flutter_test/flutter_test.dart';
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
    expect(Economy.coinsRange(6400), '5k-20k');
    expect(Economy.coinsRange(0), '0-999');
    expect(Economy.coinsRange(80000), '50k+');
  });
}
