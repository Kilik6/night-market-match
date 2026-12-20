import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/cooking.dart';
import 'package:night_market_match/game/stall.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('客人點餐：規則', () {
    test('哪些招牌菜可以做', () {
      expect(cookDishFor('chicken_cutlet'), CookDish.cutlet);
      expect(cookDishFor('bubble_tea'), CookDish.drink);
      expect(cookDishFor('papaya_milk'), CookDish.drink);
      expect(cookDishFor('grilled_squid'), isNull);
    });

    test('兩步合起來的評分', () {
      expect(overallGrade(CookGrade.perfect, CookGrade.perfect), CookGrade.perfect);
      expect(overallGrade(CookGrade.perfect, CookGrade.good), CookGrade.good);
      expect(overallGrade(CookGrade.perfect, CookGrade.poor), CookGrade.good);
      expect(overallGrade(CookGrade.good, CookGrade.good), CookGrade.good);
      expect(overallGrade(CookGrade.good, CookGrade.poor), CookGrade.poor);
      expect(overallGrade(CookGrade.poor, CookGrade.poor), CookGrade.poor);
    });

    test('炸雞排：太早沒熟、金黃完美、太久焦掉', () {
      expect(FryRules.grade(FryRules.doneness(2)), CookGrade.poor, reason: '0.4 還沒熟');
      expect(FryRules.grade(FryRules.doneness(3)), CookGrade.good, reason: '0.6');
      expect(FryRules.grade(FryRules.doneness(3.8)), CookGrade.perfect, reason: '0.76');
      expect(FryRules.grade(FryRules.doneness(4.6)), CookGrade.good, reason: '0.92');
      expect(FryRules.grade(FryRules.doneness(5)), CookGrade.poor, reason: '焦了');
    });

    test('撒胡椒：罐子在中間才撒中；全中完美、中兩下不錯', () {
      expect(PepperRules.hit(PepperRules.position(0)), isTrue);
      expect(PepperRules.hit(PepperRules.position(PepperRules.period / 4)), isFalse, reason: '擺到最右邊');
      expect(PepperRules.grade(3), CookGrade.perfect);
      expect(PepperRules.grade(2), CookGrade.good);
      expect(PepperRules.grade(1), CookGrade.poor);
    });

    test('倒飲料：靠近紅線越好，滿出來失手', () {
      expect(PourRules.grade(0.8), CookGrade.perfect);
      expect(PourRules.grade(0.86), CookGrade.good);
      expect(PourRules.grade(0.6), CookGrade.poor);
      expect(PourRules.grade(1.0), CookGrade.poor);
    });

    test('搖飲料：越快集滿越好', () {
      expect(ShakeRules.grade(2), CookGrade.perfect);
      expect(ShakeRules.grade(4), CookGrade.good);
      expect(ShakeRules.grade(6), CookGrade.poor);
    });

    test('小費是每份售價的倍數', () {
      expect(StallOrderRules.tip(CookGrade.perfect, 3), 30);
      expect(StallOrderRules.tip(CookGrade.good, 3), 18);
      expect(StallOrderRules.tip(CookGrade.poor, 8), 16);
      expect(StallOrderRules.cost(3), 6, reason: '成本是售價 2 倍');
      expect(StallOrderRules.cost(3), StallOrderRules.tip(CookGrade.poor, 3), reason: '失手剛好打平');
    });

    test('人氣被扣的時間客人變少', () {
      // Lv.1、1 道菜：人氣 37 → 每小時 5 位；扣 10 → 27 → 每小時 4 位
      const stats = StallStats(level: 1, dishes: 1, stock: 100, popularityPenalty: 10);
      expect(stats.popularity, 27);
      expect(stats.withoutPenalty.popularity, 37);
      final sales = settleSales(stats: stats, elapsedMinutes: 120, pendingMinutes: 0, carry: 0, penalizedMinutes: 60);
      expect(sales.portions, 9, reason: '一小時 5 位 + 一小時 4 位');
    });
  });

  group('客人點餐：存檔', () {
    late DateTime now;
    late SharedPreferences prefs;

    /// 開張的攤位（Lv.1，每份 3），菜單 [menu]。
    Future<ProgressStore> load({List<String> menu = const ['chicken_cutlet'], Map<String, Object> extra = const {}}) async {
      SharedPreferences.setMockInitialValues({
        'stall_last': now.toIso8601String(),
        'stall_opened_at': now.toIso8601String(),
        'stall_menu': menu,
        'stall_stock': 40,
        ...extra,
      });
      prefs = await SharedPreferences.getInstance();
      return ProgressStore.load(clock: () => now);
    }

    setUp(() => now = DateTime(2026, 12, 19, 20));

    test('菜單上有能做的菜才來點餐，點的是菜單上的', () async {
      final squid = await load(menu: ['grilled_squid']);
      expect(await squid.maybeNewStallOrder(Random(1)), isNull);

      final store = await load(menu: ['grilled_squid', 'bubble_tea']);
      final order = await store.maybeNewStallOrder(Random(1));
      expect(order!.foodId, 'bubble_tea');
      expect(order.until, now.add(StallOrderRules.lifetime));
      expect(store.stallOrder!.foodId, 'bubble_tea');
      expect(await store.maybeNewStallOrder(Random(1)), isNull, reason: '已經有一張在等');
    });

    test('出餐拿小費、付成本（金幣＋食材 1 份），下一位客人 2 分鐘後才來', () async {
      final store = await load(extra: {'coins': 100});
      await store.maybeNewStallOrder(Random(1));
      expect(store.stallOrderCost, 6);
      expect(await store.serveStallOrder('chicken_cutlet', CookGrade.perfect), (tip: 30, cost: 6));
      expect(store.coins, 124);
      expect(store.stallStock, 39);
      expect(store.stallOrder, isNull);
      expect(await store.serveStallOrder('chicken_cutlet', CookGrade.perfect), isNull, reason: '不能重複領');
      expect(store.coins, 124);

      now = now.add(StallOrderRules.gap - const Duration(seconds: 1));
      expect(await store.maybeNewStallOrder(Random(1)), isNull);
      now = now.add(const Duration(seconds: 1));
      expect(await store.maybeNewStallOrder(Random(1)), isNotNull);
    });

    test('看廣告只有小費加倍，成本不變', () async {
      final store = await load(extra: {'coins': 10});
      await store.maybeNewStallOrder(Random(1));
      expect(await store.serveStallOrder('chicken_cutlet', CookGrade.good, doubled: true), (tip: 36, cost: 6));
      expect(store.coins, 40);
    });

    test('金幣或食材不夠付成本', () async {
      final store = await load(extra: {'coins': 5, 'stall_stock': 0});
      expect(store.stallOrderCoinsShort, isTrue);
      expect(store.stallOrderStockShort, isTrue);
      await store.addCoins(1);
      expect(store.stallOrderCoinsShort, isFalse);
    });

    test('做菜途中訂單過期，端出來照樣算、不扣人氣', () async {
      final store = await load(extra: {'coins': 10});
      await store.maybeNewStallOrder(Random(1));
      now = now.add(StallOrderRules.lifetime + const Duration(minutes: 1));
      expect(await store.serveStallOrder('chicken_cutlet', CookGrade.good), (tip: 18, cost: 6));
      expect(store.stallFrown, isNull);
    });

    test('一天最多 200 張', () async {
      // 200 張 × 2 分鐘要跑將近 7 小時，從凌晨開始才不會跨日
      now = DateTime(2026, 12, 19, 0, 1);
      final store = await load();
      for (var i = 0; i < StallOrderRules.perDay; i++) {
        await store.maybeNewStallOrder(Random(1));
        await store.serveStallOrder('chicken_cutlet', CookGrade.poor);
        now = now.add(StallOrderRules.gap);
      }
      expect(store.stallOrdersLeftToday, 0);
      expect(await store.maybeNewStallOrder(Random(1)), isNull);
    });

    test('客人等太久走掉：人氣 -10 兩小時，再走一位疊加，走掉後的生意照扣過的人氣算', () async {
      final store = await load();
      await store.maybeNewStallOrder(Random(1));
      final expiredAt = now.add(StallOrderRules.lifetime);
      // 玩家不在，一小時後才回來
      now = now.add(const Duration(hours: 1));
      expect(store.stallOrder, isNull);
      await store.settleStall();
      expect(store.stallFrown!.points, 10);
      expect(store.stallFrown!.until, expiredAt.add(StallOrderRules.missDuration));
      expect(store.stallStats.popularity, 27);
      // 前 30 分鐘每小時 5 位、後 30 分鐘每小時 4 位：2.5 + 2 = 4.5 → 4 份
      expect(store.stallPending, 4 * 3);
      expect(prefs.getString('stall_order_next'), expiredAt.add(StallOrderRules.gap).toIso8601String());

      // 再來一張也沒做（第一次扣分還沒結束）
      expect(await store.maybeNewStallOrder(Random(1)), isNotNull);
      now = now.add(StallOrderRules.lifetime);
      await store.settleStall();
      expect(store.stallFrown!.points, 20);

      // 兩小時後恢復
      now = now.add(StallOrderRules.missDuration);
      expect(store.stallFrown, isNull);
      expect(store.stallStats.popularity, 37);
    });

    test('暫停營業時不來點餐', () async {
      final store = await load(extra: {
        'stall_pause_until': DateTime(2026, 12, 19, 21).toIso8601String(),
      });
      expect(await store.maybeNewStallOrder(Random(1)), isNull);
    });

    test('重置進度會清掉點餐和扣分', () async {
      final store = await load();
      await store.maybeNewStallOrder(Random(1));
      await store.resetProgress();
      expect(store.stallOrder, isNull);
      expect(store.stallFrown, isNull);
    });
  });
}
