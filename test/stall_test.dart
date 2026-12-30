import 'dart:math';

import 'package:night_market_match/game/cutlet_flavor.dart';
import 'package:night_market_match/game/endless_game.dart';
import 'package:night_market_match/game/matching_game.dart';
import 'package:night_market_match/game/night_market_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/stall.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('攤位數值', () {
    test('剛開張一道菜是普普通通；招牌菜多就熱鬧；食材賣完人氣不變、但沒有生意', () {
      const opening = StallStats(level: 1, dishes: 1, stock: 40);
      expect(opening.popularity, 37);
      expect(opening.busy, isFalse);
      expect(opening.quiet, isFalse);
      expect(const StallStats(level: 1, dishes: 3, stock: 40).busy, isTrue);
      const soldOut = StallStats(level: 1, dishes: 3, stock: 0);
      expect((soldOut.popularity, soldOut.busy), (65, true), reason: '人氣照常顯示');
      expect((soldOut.soldOut, soldOut.deserted), (true, true));
      expect(soldOut.incomePerHour, 0);
      expect(const StallStats(level: 10, dishes: 5, stock: 1).popularity, 100);
    });

    test('升級和上架的價錢；滿了回傳 null', () {
      expect(const StallStats(level: 1, dishes: 1, stock: 0).upgradeCost, 500);
      expect(const StallStats(level: 9, dishes: 1, stock: 0).upgradeCost, 4500);
      expect(const StallStats(level: 1, dishes: 1, stock: 0).price, 3);
      expect(const StallStats(level: 2, dishes: 1, stock: 0).price, 4);
      expect(const StallStats(level: 10, dishes: 1, stock: 0).price, 8);
      expect(const StallStats(level: StallStats.maxLevel, dishes: 1, stock: 0).upgradeCost, isNull);
      expect(const StallStats(level: 1, dishes: 2, stock: 0).dishCost, 300);
      expect(StallStats.maxLevel, 30);
      expect(const StallStats(level: 1, dishes: StallStats.maxDishes, stock: 0).dishCost, isNull);
    });

    test('Lv.10 以後：升級貴很多，售價一樣每兩級 +1，人氣上限每級 +3、全滿到 200%', () {
      StallStats lv(int level) => StallStats(level: level, dishes: 1, stock: 0);
      expect(lv(9).upgradeCost, 4500);
      expect(lv(10).upgradeCost, 10000);
      expect(lv(11).upgradeCost, 12500);
      expect(lv(29).upgradeCost, 57500);
      expect(lv(30).upgradeCost, isNull);
      var total = 0;
      for (var l = 10; l < 30; l++) {
        total += lv(l).upgradeCost!;
      }
      expect(total, 675000, reason: 'Lv.10 升到 Lv.30 總共的金幣');

      expect([for (final l in [10, 13, 14, 18, 22, 26, 30]) lv(l).price], [8, 9, 10, 12, 14, 16, 18]);
      expect(lv(30).maxStock, 330);
      expect(lv(10).popularityCap, 40 + 10 + 20);
      expect(lv(30).popularityCap, 40 + 10 + 20 + 60, reason: 'Lv.10 以後每級人氣上限 +3');
      // 口味 5 種、裝潢全滿（三個位置最好的 8＋6＋10、整套霓虹 10）：Lv.29 起碰到 200%
      StallStats full(int l) => StallStats(level: l, dishes: 5, stock: 0, decorBonus: 34);
      expect(full(10).popularityCap, 144);
      expect(full(28).popularityCap, 198);
      expect(full(29).popularityCap, StallStats.maxPopularity);
      expect(full(30).popularityCap, StallStats.maxPopularity);
      expect(const StallStats(level: 30, dishes: 5, stock: 0).popularityCap, 170, reason: '沒有裝潢');
      expect(StallStats.startPopularity(30, 1), StallStats.startPopularity(10, 1), reason: '起點人氣只算到 Lv.10');
    });

    test('結算：最多累積 8 小時、賣的份數不超過食材，不滿一份的零頭留到下次', () {
      const stats = StallStats(level: 1, dishes: 1, stock: 40); // 每小時 5 位、每份 3
      final hour = settleSales(stats: stats, elapsedMinutes: 60, pendingMinutes: 0, carry: 0);
      expect(hour.portions, 5);
      expect(hour.coins, 15);

      final capped = settleSales(stats: stats, elapsedMinutes: 600, pendingMinutes: 7 * 60, carry: 0);
      expect(capped.minutes, 60, reason: '已經累積 7 小時，只再算 1 小時');

      final few = settleSales(
          stats: const StallStats(level: 1, dishes: 1, stock: 3), elapsedMinutes: 120, pendingMinutes: 0, carry: 0);
      expect(few.portions, 3, reason: '只剩 3 份');
      expect(few.minutes, closeTo(36, 1e-9), reason: '每小時 5 位，賣完 3 份只花 36 分鐘，之後不算');

      final soldOut = settleSales(
          stats: const StallStats(level: 1, dishes: 1, stock: 0), elapsedMinutes: 600, pendingMinutes: 0, carry: 0);
      expect(soldOut.minutes, 0, reason: '賣光放著不算累積時間');

      final part = settleSales(stats: stats, elapsedMinutes: 6, pendingMinutes: 0, carry: 0);
      expect(part.portions, 0);
      expect(part.carry, closeTo(0.5, 1e-9));
      final next = settleSales(stats: stats, elapsedMinutes: 6, pendingMinutes: 6, carry: part.carry);
      expect(next.portions, 1, reason: '兩次的零頭湊成一份');
    });
  });

  group('我的攤位存檔', () {
    late DateTime now;
    Future<ProgressStore> load(Map<String, Object> saved) async {
      SharedPreferences.setMockInitialValues(saved);
      return ProgressStore.load(clock: () => now);
    }

    setUp(() => now = DateTime(2026, 12, 13, 20));

    test('舊版卡住的攤位：累積滿 8 小時、收入 0、食材補滿，下次結算就重新開始賣', () async {
      final store = await load({
        'stall_last': now.toIso8601String(),
        'stall_level': 10,
        'stall_flavors': ['original'],
        'stall_stock': 130,
        'stall_pending': 0,
        'stall_pending_minutes': 480.0,
      });
      await store.settleStall();
      expect(store.stallPendingMinutes, 0, reason: '沒有收入就不留累積時間');
      now = now.add(const Duration(hours: 2));
      expect(store.stallPendingPreview, greaterThan(0), reason: '補滿以後客人會再來');
    });

    test('食材賣光放著不會吃掉累積時間：補貨以後還能賺滿 8 小時', () async {
      final store = await load({
        'stall_last': now.toIso8601String(),
        'stall_flavors': ['original'],
        'stall_stock': 0,
      });
      now = now.add(const Duration(hours: 10));
      await store.settleStall();
      expect(store.stallPendingMinutes, 0);
      await store.restockFromMatch(foods.firstWhere((f) => f.id == 'chicken_cutlet'));
      expect(store.stallStock, 2);
      now = now.add(const Duration(hours: 1));
      expect(store.stallPendingPreview, greaterThan(0), reason: '補到就賣');
    });

    test('開張前不營業也不補貨；開張先免費上架原味雞排', () async {
      final store = await load({
        'foods': ['bubble_tea', 'grilled_squid']
      });
      expect(store.stallOpened, isFalse);
      now = now.add(const Duration(hours: 3));
      expect(store.stallPendingPreview, 0);
      expect(await store.restockFromMatch(foods.firstWhere((f) => f.id == 'chicken_cutlet')), 0, reason: '還沒開張不補');
      expect(store.stallOpened, isFalse);

      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      expect(store.stallFlavors, [CutletFlavor.original]);
      expect(store.stallStock, 40, reason: '一開張食材是滿的');
      expect(store.stallFlavorCandidates, CutletFlavor.values.skip(1));
    });

    test('離線收入：一小時 15 金幣，最多 8 小時；領走歸零、看廣告領 2 倍', () async {
      final store = await load({'coins': 0});
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      now = now.add(const Duration(hours: 1));
      expect(store.stallPendingPreview, 15);
      expect(await store.collectStall(), 15);
      expect(store.coins, 15);
      expect(store.stallIncomeTotal, 15, reason: '收入王累計');
      expect(store.stallPendingPreview, 0);

      now = now.add(const Duration(hours: 20));
      await store.settleStall();
      expect(store.stallPendingMinutes, closeTo(7 * 60, 1e-6), reason: '35 份在第 7 小時賣完，賣光以後不算');
      expect(store.stallStock, 0, reason: '剩下的 35 份在 8 小時內賣完');
      expect(store.stallPending, 105);
      expect(await store.collectStall(doubled: true), 210);
      expect(store.coins, 225);
      expect(store.stallIncomeTotal, 120, reason: '看廣告加倍的那份不算進收入王');
      expect(await store.collectStall(), 0);
      expect(store.stallIncomeTotal, 120);
    });

    test('食材賣完就沒收入；只有翻到雞排補 2 份，玩完一局不補（不超過上限）', () async {
      final store = await load({});
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      now = now.add(const Duration(hours: 10));
      await store.collectStall();
      expect(store.stallStock, 0);
      expect(store.stallStats.deserted, isTrue);
      now = now.add(const Duration(hours: 2));
      expect(store.stallPendingPreview, 0, reason: '賣完就沒客人');

      await store.addLevelGame();
      await store.recordEndlessRound();
      expect(store.stallStock, 0, reason: '玩完一局不補');
      final cutlet = foods.firstWhere((f) => f.id == 'chicken_cutlet');
      final tea = foods.firstWhere((f) => f.id == 'bubble_tea');
      expect(await store.restockFromMatch(tea), 0, reason: '別的小吃不補');
      expect(await store.restockFromMatch(cutlet), 2);
      expect(store.stallStock, 2);
      for (var i = 0; i < 19; i++) {
        expect(await store.restockFromMatch(cutlet), 2, reason: '一局翻到好幾對，每對都補');
      }
      expect(await store.restockFromMatch(cutlet), 0);
      expect(store.stallStock, 40, reason: '補到上限為止');
    });

    test('升級攤車、上架口味要花金幣；金幣不夠、重複上架都不行', () async {
      final store = await load({
        'coins': 100,
        'foods': ['bubble_tea', 'grilled_squid']
      });
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      expect(await store.addStallFlavor(CutletFlavor.spicy), isFalse, reason: '第二種要 150');
      expect(await store.upgradeStall(), isFalse, reason: '升 2 級要 500');
      expect(store.coins, 100);
      await store.addCoins(450);
      expect(await store.upgradeStall(), isTrue);
      expect(store.coins, 50);
      expect(store.stallLevel, 2);
      expect(await store.upgradeStall(), isFalse, reason: '升 3 級要 1000');

      await store.addCoins(500);
      expect(await store.addStallFlavor(CutletFlavor.original), isFalse, reason: '已經上架');
      expect(await store.addStallFlavor(CutletFlavor.spicy), isTrue);
      expect(store.coins, 400);
      expect(store.stallFlavors, [CutletFlavor.original, CutletFlavor.spicy]);
    });

    test('翻牌補貨和過關結算同時進來，同一段生意不會算兩次', () async {
      final store = await load({});
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      now = now.add(const Duration(hours: 1));
      final pending = store.stallPendingPreview;
      final cutlet = foods.firstWhere((f) => f.id == 'chicken_cutlet');
      await Future.wait([store.restockFromMatch(cutlet), store.addLevelGame(), store.settleStall()]);
      expect(store.stallPending, pending);
      expect(store.stallPendingMinutes, 60);
    });

    test('改成雞排店以前的攤位：幾道招牌菜就換成幾種口味', () async {
      final store = await load({
        'stall_last': now.toIso8601String(),
        'stall_menu': ['chicken_cutlet', 'sausage_bun', 'sweet_potato_balls'],
        'coins': 1000,
      });
      expect(store.stallFlavors, [CutletFlavor.original, CutletFlavor.saltPepper, CutletFlavor.spicy]);
      expect(store.stallStats.dishes, 3);
      expect(await store.addStallFlavor(CutletFlavor.cheese), isTrue);
      expect(store.coins, 550, reason: '第 4 種 450');
      expect(store.stallFlavors,
          [CutletFlavor.original, CutletFlavor.saltPepper, CutletFlavor.spicy, CutletFlavor.cheese]);
    });

    test('開了雞排店也不保證有雞排：和其他小吃一樣隨機出現', () async {
      final cutlet = foods.firstWhere((f) => f.id == 'chicken_cutlet');
      var withCutlet = 0, firstPair = 0;
      for (var seed = 0; seed < 200; seed++) {
        // 招牌小吃一定上桌，這裡用沒有招牌的關卡看一般小吃怎麼抽
        final level = Level(name: levels.first.name, city: levels.first.city, pairs: 1, seconds: 20);
        if (MatchingGame(level: level, random: Random(seed)).cards.contains(cutlet)) withCutlet++;
        if (EndlessGame(random: Random(seed)).slots.whereType<Food>().contains(cutlet)) firstPair++;
      }
      expect(withCutlet, inExclusiveRange(1, 199), reason: '有時候有、有時候沒有：$withCutlet');
      expect(firstPair, lessThan(40), reason: '大胃王第一組不再固定是雞排：$firstPair');
    });

    test('重置進度會清掉攤位', () async {
      final store = await load({});
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      await store.upgradeStall();
      await store.resetProgress();
      expect(store.stallOpened, isFalse);
      expect(store.stallFlavors, isEmpty);
      expect(store.stallLevel, 1);
    });
  });
}
