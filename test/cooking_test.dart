import 'dart:io';
import 'dart:math';

import 'package:night_market_match/game/cutlet_flavor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/cooking.dart';
import 'package:night_market_match/game/night_market_data.dart';
import 'package:night_market_match/game/stall.dart';
import 'package:night_market_match/game/stall_customers.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 每次都抽到最小的：點原味、一份。
const _twoMinutes = Duration(minutes: 2);

class _Lowest implements Random {
  const _Lowest();
  @override
  int nextInt(int max) => 0;
  @override
  double nextDouble() => 0;
  @override
  bool nextBool() => false;
}

/// 每次都抽到最大的：份數點到上限。
class _Highest extends _Lowest {
  const _Highest();
  @override
  int nextInt(int max) => max - 1;
}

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

    test('人氣越高：一批越多人、來得越快、一張點越多份', () {
      final random = Random(3);
      expect([
        for (final p in [10, 40, 70]) StallOrderRules.groupSize(p, random)
      ], [
        1,
        2,
        3
      ]);
      expect({for (var i = 0; i < 100; i++) StallOrderRules.groupSize(90, random)}, {4, 5});
      expect([
        for (final p in [10, 40, 70, 90]) StallOrderRules.gap(p)
      ], [
        _twoMinutes,
        _twoMinutes,
        const Duration(minutes: 1),
        const Duration(seconds: 30)
      ]);
      expect([
        for (final p in [10, 40, 70, 90]) StallOrderRules.maxCountFor(p)
      ], [
        2,
        4,
        6,
        10
      ]);
      expect([
        for (final n in [0, 1, 2, 3, 6]) StallOrderRules.streakBonusPercent(n)
      ], [
        0,
        0,
        10,
        20,
        20
      ]);
    });

    test('人氣上限看口味和攤車，最低是上限的一半；舊存檔照舊的算法起算', () {
      const start = StallStats(level: 1, dishes: 1, stock: 10);
      expect(start.popularityCap, 52);
      expect(start.popularityFloor, 26);
      expect(start.popularity, 37, reason: '沒存過人氣，照舊的算法');
      const full = StallStats(level: 10, dishes: 5, stock: 10, heat: 150);
      expect(full.popularityCap, 110, reason: '口味和攤車滿了可以超過 100%');
      expect(full.popularity, 110);
      expect(full.overflowing, isTrue);
      const decorated = StallStats(level: 10, dishes: 5, stock: 10, heat: 300, decorBonus: 200);
      expect(decorated.popularityCap, StallStats.maxPopularity, reason: '最高 200%');
      expect(const StallStats(level: 4, dishes: 5, stock: 10, decorBonus: 24).popularityCap, 122);
      expect(const StallStats(level: 10, dishes: 5, stock: 0, heat: 90).popularity, 90, reason: '賣光時人氣照常顯示');
    });
  });

  group('客人點餐：存檔', () {
    late DateTime now;
    late SharedPreferences prefs;

    /// 開張的攤位（Lv.1，每份 3），菜單 [menu]。
    Future<ProgressStore> load(
        {List<String> menu = const ['chicken_cutlet'], Map<String, Object> extra = const {}}) async {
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

    test('客人點雞排，口味從上架的裡面挑；做完換下一張', () async {
      final store = await load(extra: {
        'stall_flavors': ['original', 'spicy', 'cheese']
      });
      final order = await store.maybeNewStallOrder(const _Lowest());
      expect(order!.foodId, 'chicken_cutlet');
      expect(order.until, now.add(StallOrderRules.lifetime));
      expect(store.stallOrder!.flavor, CutletFlavor.original);
      expect(store.stallOrder!.name, '原味雞排');
      expect(await store.maybeNewStallOrder(Random(1)), isNull, reason: '已經有一張在等');

      final seen = <CutletFlavor?>{};
      final random = Random(2);
      for (var i = 0; i < 40; i++) {
        seen.addAll(store.stallOrder!.flavors);
        await store.serveStallOrder('chicken_cutlet', [CookGrade.good]);
        now = now.add(_twoMinutes);
        await prefs.setInt('stall_stock', 40); // 賣光就沒人點，先補滿
        await store.maybeNewStallOrder(random);
      }
      expect(seen, {CutletFlavor.original, CutletFlavor.spicy, CutletFlavor.cheese}, reason: '只點上架的口味');
    });

    test('更新前就在等的單照樣做得完：雞排當作原味，飲料還是飲料', () async {
      final until = now.add(const Duration(minutes: 10)).toIso8601String();
      final cutlet = await load(extra: {'stall_order_food': 'chicken_cutlet', 'stall_order_until': until});
      expect(cutlet.stallOrder!.flavor, CutletFlavor.original);
      final tea = await load(extra: {'stall_order_food': 'bubble_tea', 'stall_order_until': until});
      expect(tea.stallOrder!.name, '珍珠奶茶');
      expect(tea.stallOrder!.dish, CookDish.drink);
      expect(await tea.serveStallOrder('bubble_tea', [CookGrade.good]), isNotNull);
    });

    test('出餐拿小費、付成本（金幣＋食材 1 份）；後面的客人馬上接著點，一批都走了隔 2 分鐘再來', () async {
      final store = await load(extra: {'coins': 100});
      await store.maybeNewStallOrder(const _Lowest());
      expect(store.stallOrderCost, 6);
      expect(await store.serveStallOrder('chicken_cutlet', [CookGrade.perfect]), (tip: 30, cost: 6, streak: 1));
      expect(store.coins, 124);
      expect(store.stallStock, 39);
      expect(store.stallOrder, isNull);
      expect(await store.serveStallOrder('chicken_cutlet', [CookGrade.perfect]), isNull, reason: '不能重複領');
      expect(store.coins, 124);

      expect(store.stallQueue, 1, reason: '普通熱鬧一批 2 位，走了 1 位');
      expect(store.stallNextCustomerAt, isNull);
      expect(await store.maybeNewStallOrder(const _Lowest()), isNotNull, reason: '後面那位馬上點');
      await store.serveStallOrder('chicken_cutlet', [CookGrade.poor]);
      expect(store.stallQueue, 0);
      expect(store.stallCustomer, 2);
      expect(store.stallNextCustomerAt, now.add(_twoMinutes));

      now = now.add(_twoMinutes - const Duration(seconds: 1));
      expect(await store.maybeNewStallOrder(const _Lowest()), isNull);
      now = now.add(const Duration(seconds: 1));
      expect(await store.maybeNewStallOrder(const _Lowest()), isNotNull);
    });

    test('一次點很多份：每份各自評分、各自拿小費，成本和食材照份數算', () async {
      final store = await load(extra: {
        'coins': 1000,
        'stall_heat': 90.0,
        'stall_level': 10,
        'stall_flavors': ['original', 'spicy', 'cheese', 'plum', 'saltPepper']
      });
      final order = await store.maybeNewStallOrder(const _Highest());
      expect(order!.count, 10, reason: '熱鬧滾滾最多點 10 份');

      expect(store.stallOrderCost, 160);
      expect(store.stallOrderStock, 10);
      expect(store.stallOrderBestTip, 800);
      // 8 份完美、1 份不錯、1 份失手
      for (final g in [...List.filled(8, CookGrade.perfect), CookGrade.good, CookGrade.poor]) {
        await store.addStallOrderGrade(g);
      }
      expect(await store.serveStallOrder('chicken_cutlet', store.stallOrderGrades), (tip: 704, cost: 160, streak: 0));
      expect(store.coins, 1544);
      expect(store.stallStock, 30);
      expect(store.stallOrderGrades, isEmpty, reason: '下一張單從頭算');
    });

    test('同一張單可以混不同口味；兩種會分開講，三種以上只說幾份', () async {
      final store = await load(extra: {
        'coins': 1000,
        'stall_flavors': ['original', 'spicy', 'cheese']
      });
      final random = Random(3);
      var mixed = 0;
      for (var i = 0; i < 40; i++) {
        final order = (await store.maybeNewStallOrder(random))!;
        expect(store.stallOrder!.flavors, order.flavors, reason: '存起來再讀一樣');
        if (order.byFlavor.length > 1) mixed++;
        await store.serveStallOrder('chicken_cutlet', [CookGrade.poor]);
        now = now.add(_twoMinutes);
        await (await SharedPreferences.getInstance()).setInt('stall_stock', 40);
      }
      expect(mixed, greaterThan(5));
      StallOrder of(List<CutletFlavor> flavors) => StallOrder(foodId: 'chicken_cutlet', until: now, flavors: flavors);
      const o = CutletFlavor.original, s = CutletFlavor.spicy, c = CutletFlavor.cheese;
      expect(of([s]).speech, '我要一份香辣雞排！');
      expect(of([s, s, c]).speech, '我要香辣兩份、起司一份！');
      expect(of([o, s, c]).speech, '我要三份雞排！');
    });

    test('路人、粉絲、老闆、遊客都會來排隊，突發事件的主角不會；排在一起的不會是同一個人', () {
      final images = [for (var n = 0; n < 220; n++) StallCustomers.of(n).image];
      expect(images.toSet(), hasLength(StallCustomers.total));
      expect(images.toSet().where((i) => i.contains('walker_')), hasLength(8), reason: '街上的路人全都會來');
      for (var n = 0; n + 4 <= images.length; n++) {
        expect(images.sublist(n, n + 4).toSet(), hasLength(4), reason: '第 $n 號起');
      }
      const total = 20;
      expect(StallCustomers.total, total);
      expect(images.toSet().where((i) => i.contains('rival_')), hasLength(4), reason: '擂台的四位老闆');
      for (final who in ['police', 'influencer', 'reporter', 'tour_guide', 'player']) {
        expect(images.where((i) => i.contains(who)), isEmpty, reason: who);
      }
      for (final image in images.toSet()) {
        expect(File(image).existsSync(), isTrue, reason: image);
      }
      expect(images.sublist(0, total), isNot(images.sublist(total, total * 2)), reason: '每輪順序不同');
      expect(StallCustomers.of(57), StallCustomers.of(57));
    });

    test('整張單的表現：全部完美才算完美，平均有不錯算不錯', () {
      const p = CookGrade.perfect, g = CookGrade.good, x = CookGrade.poor;
      expect(orderGrade([p, p, p]), p);
      expect(orderGrade([p, p, g]), g);
      expect(orderGrade([p, x]), g);
      expect(orderGrade([g, x, x]), x);
      for (final one in CookGrade.values) {
        expect(orderGrade([one]), one);
      }
    });

    test('份數不超過食材和金幣做得出來的，1～10 份都會出現', () async {
      final few = await load(extra: {'coins': 1000, 'stall_stock': 3});
      expect((await few.maybeNewStallOrder(const _Highest()))!.count, 3, reason: '食材剩 3 份');
      final poor = await load(extra: {'coins': 13});
      expect((await poor.maybeNewStallOrder(const _Highest()))!.count, 2, reason: '13 枚只夠做 2 份');
      final broke = await load(extra: {'coins': 0});
      expect((await broke.maybeNewStallOrder(const _Highest()))!.count, 1);
      final random = Random(5);
      expect({for (var i = 0; i < 2000; i++) StallOrderRules.rollCount(random, 10)}, {for (var n = 1; n <= 10; n++) n});
    });

    test('看廣告只有小費加倍，成本不變', () async {
      final store = await load(extra: {'coins': 10});
      await store.maybeNewStallOrder(const _Lowest());
      expect(await store.serveStallOrder('chicken_cutlet', [CookGrade.good], doubled: true),
          (tip: 36, cost: 6, streak: 0));
      expect(store.coins, 40);
    });

    test('金幣或食材不夠付成本', () async {
      final store = await load(extra: {'coins': 5, 'stall_stock': 0});
      expect(store.stallOrderCoinsShort, isTrue);
      expect(store.stallOrderStockShort, isTrue);
      await store.addCoins(1);
      expect(store.stallOrderCoinsShort, isFalse);
    });

    test('食材賣光：不來新的點單、等到走掉不扣人氣；補到貨馬上就來', () async {
      final store = await load(extra: {'coins': 100});
      expect(await store.maybeNewStallOrder(const _Lowest()), isNotNull);
      await prefs.setInt('stall_stock', 0); // 客人還在等，食材就賣光了
      final before = store.stallStats.popularity;
      now = now.add(StallOrderRules.lifetime + const Duration(seconds: 1));
      expect(await store.maybeNewStallOrder(const _Lowest()), isNull);
      expect(store.stallStats.popularity, inInclusiveRange(before - 1, before), reason: '只有平常的下降，沒扣 5');
      expect(store.stallNextCustomerAt, isNull, reason: '賣光時不倒數');
      expect(store.stallOrder, isNull);

      await store.restockFromMatch(foods.firstWhere((f) => f.id == stallShopFood));
      expect(store.stallSoldOut, isFalse);
      expect(store.stallWaiting, 0);
      expect(await store.maybeNewStallOrder(const _Lowest()), isNotNull, reason: '不用再等');
    });

    test('做菜途中訂單過期，端出來照樣算、不扣人氣', () async {
      final store = await load(extra: {'coins': 10});
      await store.maybeNewStallOrder(const _Lowest());
      now = now.add(StallOrderRules.lifetime + const Duration(minutes: 1));
      expect(await store.serveStallOrder('chicken_cutlet', [CookGrade.good]), (tip: 18, cost: 6, streak: 0));
      expect(store.stallStats.popularity, 37 + 2 + 2, reason: '沒扣人氣，還加了做菜的人氣');
    });

    test('一天最多 200 張', () async {
      // 200 張 × 2 分鐘要跑將近 7 小時，從凌晨開始才不會跨日
      now = DateTime(2026, 12, 19, 0, 1);
      final store = await load();
      for (var i = 0; i < StallOrderRules.perDay; i++) {
        await prefs.setInt('stall_stock', 40); // 賣光就沒人點，先補滿
        await store.maybeNewStallOrder(const _Lowest());
        await store.serveStallOrder('chicken_cutlet', [CookGrade.poor]);
        now = now.add(_twoMinutes);
      }
      expect(store.stallOrdersLeftToday, 0);
      expect(await store.maybeNewStallOrder(const _Lowest()), isNull);
    });

    test('做點單加人氣：完美 3、不錯 2、失手 1，整張再加 2；每小時掉 2，最低到上限的一半', () async {
      final store = await load(extra: {
        'coins': 100,
        'stall_flavors': ['original', 'spicy', 'cheese']
      });
      expect(store.stallStats.popularity, 65, reason: '舊算法 20 + 14×3 + 3');
      await store.maybeNewStallOrder(const _Lowest());
      await store.serveStallOrder('chicken_cutlet', [CookGrade.perfect]);
      expect(store.stallStats.popularity, 70);
      await store.maybeNewStallOrder(const _Lowest());
      await store.serveStallOrder('chicken_cutlet', [CookGrade.poor]);
      expect(store.stallStats.popularity, 72, reason: '上限 40 + 30 + 2 = 72');
      now = now.add(const Duration(hours: 5));
      expect(store.stallStats.popularity, 62);
      now = now.add(const Duration(days: 2));
      expect(store.stallStats.popularity, 36, reason: '最低掉到上限的一半');
    });

    test('客人等太久走掉：人氣 -5；沒顧攤時一直走掉也只扣一次，做好下一張才會再算', () async {
      final store = await load(extra: {'stall_heat': 50.0, 'stall_heat_at': now.toIso8601String()});
      await store.maybeNewStallOrder(const _Lowest());
      final expiredAt = now.add(StallOrderRules.lifetime);
      now = expiredAt;
      await store.settleStall();
      expect(store.stallOrder, isNull);
      expect(store.stallStats.popularity, 44, reason: '50 − 1（半小時）− 5');
      expect(prefs.getString('stall_order_next'), expiredAt.toIso8601String(), reason: '後面那位接著點');

      expect(await store.maybeNewStallOrder(const _Lowest()), isNotNull);
      now = now.add(StallOrderRules.lifetime);
      await store.settleStall();
      expect(store.stallStats.popularity, 43, reason: '第二位走掉不再扣，只有時間的 −1');

      now = now.add(_twoMinutes);
      await store.maybeNewStallOrder(const _Lowest());
      await store.serveStallOrder('chicken_cutlet', [CookGrade.good]);
      await store.maybeNewStallOrder(const _Lowest());
      now = now.add(StallOrderRules.lifetime);
      await store.settleStall();
      expect(store.stallStats.popularity, closeTo(43 + 4 - 5 - 1, 1), reason: '做好一張後，再走掉又會扣');
    });

    test('同一批連續完美：第 2 張小費多 10%、第 3 張起多 20%；換一批重新算', () async {
      final store = await load(extra: {
        'coins': 1000,
        'stall_heat': 90.0,
        'stall_level': 10,
        'stall_flavors': ['original', 'spicy', 'cheese', 'plum', 'saltPepper']
      });
      const random = _Lowest(); // 一批 4 位、每張 1 份
      final tips = <int>[];
      for (var i = 0; i < 4; i++) {
        await store.maybeNewStallOrder(random);
        tips.add((await store.serveStallOrder('chicken_cutlet', [CookGrade.perfect]))!.tip);
      }
      expect(tips, [80, 88, 96, 96]);
      expect(store.stallQueue, 0);
      expect(store.stallOrderStreak, 0, reason: '這批走完了');
      now = now.add(_twoMinutes);
      await store.maybeNewStallOrder(random);
      expect((await store.serveStallOrder('chicken_cutlet', [CookGrade.perfect]))!.tip, 80);
      await store.maybeNewStallOrder(random);
      expect((await store.serveStallOrder('chicken_cutlet', [CookGrade.good]))!.tip, 48, reason: '沒完美就斷掉');
    });

    test('暫停營業時不來點餐', () async {
      final store = await load(extra: {
        'stall_pause_until': DateTime(2026, 12, 19, 21).toIso8601String(),
      });
      expect(await store.maybeNewStallOrder(const _Lowest()), isNull);
    });

    test('重置進度會清掉點餐和扣分', () async {
      final store = await load();
      await store.maybeNewStallOrder(const _Lowest());
      await store.resetProgress();
      expect(store.stallOrder, isNull);
      expect(store.stallOpened, isFalse, reason: '攤位也清掉了');
      expect(prefs.getDouble('stall_heat'), isNull);
    });
  });
}
