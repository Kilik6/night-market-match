import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/rival.dart';
import 'package:night_market_match/game/stall.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:night_market_match/widgets/rival_stalls.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('隔壁攤每週擂台：數值', () {
    final monday = DateTime(2026, 12, 14); // 週一

    RivalWeek week({DateTime? start, int price = 4, int earned = 0}) =>
        RivalWeek(weekStart: monday, start: start ?? monday, price: price, earned: earned);

    test('週一 00:00 起算；整週的目標照對手的份數乘上單價（冰店阿嬤 360 份）', () {
      expect(RivalWeek.mondayOf(DateTime(2026, 12, 20, 23, 59)), monday, reason: '週日還算同一週');
      expect(RivalWeek.mondayOf(DateTime(2026, 12, 21)), DateTime(2026, 12, 21));
      final w = week();
      expect(w.share, 1);
      expect(w.goal(RivalTier.bronze), 720);
      expect(w.goal(RivalTier.silver), 1440);
      expect(w.goal(RivalTier.gold), 2160);
    });

    test('等級和獎勵：剛好達標就算', () {
      expect(week(earned: 719).tier, RivalTier.none);
      expect(week(earned: 719).reward, 0);
      expect(week(earned: 720).tier, RivalTier.bronze);
      expect(week(earned: 720).reward, 100);
      expect(week(earned: 1440).tier, RivalTier.silver);
      expect(week(earned: 1440).reward, 250);
      expect(week(earned: 5000).tier, RivalTier.gold);
      expect(week(earned: 5000).reward, 500);
      expect(week(earned: 5000).nextTier, isNull);
    });

    test('週中才開始比：目標按剩下的時間打折', () {
      final w = week(start: DateTime(2026, 12, 17)); // 週四開始，剩 4 天
      expect(w.share, closeTo(4 / 7, 1e-9));
      expect(w.goal(RivalTier.bronze), (180 * 4 / 7).ceil() * 4);
      expect(w.goal(RivalTier.gold), (540 * 4 / 7).ceil() * 4);
      final last = week(start: DateTime(2026, 12, 20, 23, 59));
      expect(last.goal(RivalTier.bronze), 4, reason: '最少也要賣 1 份');
    });

    test('對手照時間增加，週末停在小贏的目標', () {
      final w = week();
      expect(w.rivalEarned(monday), 0);
      expect(w.rivalEarned(DateTime(2026, 12, 17, 12)), 720, reason: '過了一半');
      expect(w.rivalEarned(DateTime(2026, 12, 25)), 1440, reason: '過了週末不再增加');
      final late = week(start: DateTime(2026, 12, 17, 12));
      expect(late.rivalEarned(DateTime(2026, 12, 17, 12)), 0, reason: '從開始比的時候算起');
    });

    test('再賣幾份雞排到下一級', () {
      expect(week(earned: 0).portionsToNext(), 180, reason: '雖敗猶榮要 720，每份 4');
      expect(week(earned: 718).portionsToNext(), 1);
      expect(week(earned: 720).portionsToNext(), 180, reason: '下一級是小贏 1440');
      expect(week(earned: 2160).portionsToNext(), isNull);
    });

    test('每週輪流換對手', () {
      final ids = [for (var i = 0; i < 5; i++) week().copyAt(monday.add(Duration(days: 7 * i))).rival.id];
      expect(ids.toSet().length, rivals.length, reason: '四週輪完四位');
      expect(ids[4], ids[0], reason: '第五週回到第一位');
      expect(RivalWeek(weekStart: DateTime(2026, 1, 5), start: DateTime(2026, 1, 5), price: 3, earned: 0).rival.id,
          'uncle');
    });

    test('四位對手強度不同，珍奶妹最難；目標照對手算', () {
      expect({for (final r in rivals) r.id: r.portions}, {'uncle': 240, 'grandma': 360, 'squid': 320, 'boba': 420});
      final boba = week().copyAt(DateTime(2026, 12, 28));
      expect(boba.rival.id, 'boba');
      expect([for (final t in RivalTier.values) boba.goal(t)], [0, 210 * 4, 420 * 4, 630 * 4]);
    });

    test('攤前客人數跟著收入變多：沒收入 0 位、有就至少 1 位、大勝滿 8 位', () {
      expect([
        for (final c in [0, 1, 720, 1440, 2160, 9999]) RivalStalls.crowdOf(c, 2160)
      ], [
        0,
        1,
        3,
        5,
        8,
        8
      ]);
    });

    test('還剩多久', () {
      expect(week().left(DateTime(2026, 12, 20, 22)), const Duration(hours: 2));
      expect(week().left(DateTime(2026, 12, 22)), Duration.zero);
    });
  });

  group('隔壁攤每週擂台：存檔', () {
    late DateTime now;
    late SharedPreferences prefs;

    Future<ProgressStore> load(Map<String, Object> saved) async {
      // 擂台要攤車 Lv.10 才開放（另外測）；這裡當作已經開放
      SharedPreferences.setMockInitialValues({'stall_unlock_legacy': true, ...saved});
      prefs = await SharedPreferences.getInstance();
      return ProgressStore.load(clock: () => now);
    }

    /// 開張（Lv.1，每份 3 金幣）；食材清空，之後的收入只有 [earn] 放進去的。
    Future<ProgressStore> opened() async {
      final store = await load({});
      await store.addCoins(StallStats.openCost);
      await store.openStall();
      await prefs.setInt('stall_stock', 0);
      return store;
    }

    /// 攤位累積了 [coins] 的收入，領走。
    Future<int> earn(ProgressStore store, int coins, {bool doubled = false}) async {
      await prefs.setInt('stall_pending', coins);
      return store.collectStall(doubled: doubled);
    }

    setUp(() => now = DateTime(2026, 12, 14, 10)); // 週一早上

    test('還沒開張沒有擂台；開張就從那時開始比，單價記下來', () async {
      final store = await load({});
      await store.syncRival();
      expect(store.rivalWeek, isNull);

      await store.addCoins(StallStats.openCost);
      await store.openStall();
      final week = store.rivalWeek!;
      expect(week.weekStart, DateTime(2026, 12, 14));
      expect(week.start, now);
      expect(week.price, 3);
      expect(week.earned, 0);
      expect(week.share, lessThan(1), reason: '週一早上 10 點才開張，少了 10 小時');
    });

    test('領走的收入算進這週；看廣告多拿的不算；週中升級不改目標', () async {
      final store = await opened();
      await earn(store, 90);
      await earn(store, 60, doubled: true);
      expect(store.rivalWeek!.earned, 150);
      await store.addCoins(500);
      await store.upgradeStall();
      expect(store.rivalWeek!.price, 3, reason: '這週的目標用開始時的單價');
    });

    test('換週：上週的收入結算成結果，之後領的算新的一週；領獎拿金幣', () async {
      final store = await opened();
      await earn(store, 600);
      now = DateTime(2026, 12, 21, 9); // 下週一
      expect(store.rivalWeek, isNull, reason: '還沒換週');
      final coins = store.coins;
      await earn(store, 30);
      final result = store.rivalResult!;
      expect(result.weekStart, DateTime(2026, 12, 14));
      expect(result.earned, 600, reason: '跨週後才領的 30 算新的一週');
      expect(result.tier, RivalTier.bronze, reason: '週一 10 點才開張，打折後 600 夠雖敗猶榮');
      expect(store.rivalWeek!.earned, 30);

      expect(await store.claimRival(), 100);
      expect(store.coins, coins + 30 + 100);
      expect(store.rivalResult, isNull);
      expect(await store.claimRival(), 0, reason: '不能領兩次');
      expect(store.rivalChampion, isFalse);
    });

    test('大勝的話這週掛「夜市新霸主」，再下週就拿掉', () async {
      final store = await opened();
      await earn(store, 3000);
      now = DateTime(2026, 12, 21, 9);
      await store.syncRival();
      expect(store.rivalResult!.tier, RivalTier.gold);
      expect(await store.claimRival(), 500);
      expect(store.rivalChampion, isTrue);
      now = DateTime(2026, 12, 28, 9);
      expect(store.rivalChampion, isFalse);
    });

    test('整週沒做生意不跳結果；隔好幾週才回來只結算最後比的那週，沒領的結果不會被蓋掉', () async {
      final store = await opened();
      now = DateTime(2026, 12, 21, 9);
      await store.syncRival();
      expect(store.rivalResult, isNull, reason: '上週沒有收入');

      await earn(store, 1000);
      now = DateTime(2027, 1, 11, 9); // 三週後才回來
      await store.syncRival();
      expect(store.rivalResult!.weekStart, DateTime(2026, 12, 21));
      expect(store.rivalResult!.earned, 1000);
      expect(store.rivalWeek!.weekStart, DateTime(2027, 1, 11));

      await earn(store, 50);
      now = DateTime(2027, 1, 18, 9);
      await store.syncRival();
      expect(store.rivalResult!.weekStart, DateTime(2026, 12, 21), reason: '還沒領的先留著');
      expect(await store.claimRival(), 250);
      expect(store.rivalChampion, isFalse, reason: '不是上週的結果，不掛稱號');
    });

    test('重置進度會清掉擂台', () async {
      final store = await opened();
      await earn(store, 600);
      now = DateTime(2026, 12, 21, 9);
      await store.syncRival();
      await store.resetProgress();
      expect(store.rivalWeek, isNull);
      expect(store.rivalResult, isNull);
    });
  });
}

extension on RivalWeek {
  RivalWeek copyAt(DateTime monday) => RivalWeek(weekStart: monday, start: monday, price: price, earned: earned);
}
