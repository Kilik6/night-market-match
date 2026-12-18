import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/stall.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('攤位數值', () {
    test('剛開張一道菜是普普通通；招牌菜多就熱鬧；食材賣完就冷清', () {
      const opening = StallStats(level: 1, dishes: 1, stock: 40);
      expect(opening.popularity, 37);
      expect(opening.busy, isFalse);
      expect(opening.quiet, isFalse);
      expect(const StallStats(level: 1, dishes: 3, stock: 40).busy, isTrue);
      const soldOut = StallStats(level: 1, dishes: 3, stock: 0);
      expect(soldOut.quiet, isTrue);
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
      expect(const StallStats(level: 1, dishes: StallStats.maxDishes, stock: 0).dishCost, isNull);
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

    test('開張前不營業也不補貨；開張先免費上架吃過的第一道小吃', () async {
      final store = await load({
        'foods': ['bubble_tea', 'grilled_squid']
      });
      expect(store.stallOpened, isFalse);
      now = now.add(const Duration(hours: 3));
      expect(store.stallPendingPreview, 0);
      await store.restockStall();
      expect(store.stallOpened, isFalse);

      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      expect(store.stallMenu, ['bubble_tea']);
      expect(store.stallStock, 40, reason: '一開張食材是滿的');
      expect(store.stallDishCandidates.map((f) => f.id), ['grilled_squid']);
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
      expect(store.stallPendingMinutes, 8 * 60, reason: '最多累積 8 小時');
      expect(store.stallStock, 0, reason: '剩下的 35 份在 8 小時內賣完');
      expect(store.stallPending, 105);
      expect(await store.collectStall(doubled: true), 210);
      expect(store.coins, 225);
      expect(store.stallIncomeTotal, 120, reason: '看廣告加倍的那份不算進收入王');
      expect(await store.collectStall(), 0);
      expect(store.stallIncomeTotal, 120);
    });

    test('食材賣完就沒收入；玩一局補 15 份（不超過上限）', () async {
      final store = await load({});
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      now = now.add(const Duration(hours: 10));
      await store.collectStall();
      expect(store.stallStock, 0);
      expect(store.stallStats.quiet, isTrue);
      now = now.add(const Duration(hours: 2));
      expect(store.stallPendingPreview, 0, reason: '賣完就沒客人');

      await store.addLevelGame();
      expect(store.stallStock, StallStats.restockPerGame);
      await store.recordEndlessRound();
      await store.recordEndlessRound();
      await store.recordEndlessRound();
      expect(store.stallStock, 40, reason: '補到上限為止');
    });

    test('升級攤車、上架招牌菜要花金幣；金幣不夠、沒吃過、重複上架都不行', () async {
      final store = await load({
        'coins': 100,
        'foods': ['bubble_tea', 'grilled_squid']
      });
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      expect(await store.addStallDish('grilled_squid'), isFalse, reason: '第二道要 150');
      expect(await store.upgradeStall(), isFalse, reason: '升 2 級要 500');
      expect(store.coins, 100);
      await store.addCoins(450);
      expect(await store.upgradeStall(), isTrue);
      expect(store.coins, 50);
      expect(store.stallLevel, 2);
      expect(await store.upgradeStall(), isFalse, reason: '升 3 級要 1000');

      await store.addCoins(500);
      expect(await store.addStallDish('oyster_omelette'), isFalse, reason: '沒吃過');
      expect(await store.addStallDish('bubble_tea'), isFalse, reason: '已經上架');
      expect(await store.addStallDish('grilled_squid'), isTrue);
      expect(store.coins, 400);
      expect(store.stallMenu, ['bubble_tea', 'grilled_squid']);
    });

    test('重置進度會清掉攤位', () async {
      final store = await load({});
      await store.addCoins(StallStats.openCost); // 開張費
      await store.openStall();
      await store.upgradeStall();
      await store.resetProgress();
      expect(store.stallOpened, isFalse);
      expect(store.stallMenu, isEmpty);
      expect(store.stallLevel, 1);
    });
  });
}
