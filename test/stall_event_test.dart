import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/stall.dart';
import 'package:night_market_match/game/stall_event.dart';
import 'package:night_market_match/game/stall_unlock.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 照順序回傳指定的亂數。
class SeqRandom implements Random {
  SeqRandom(this.values);
  final List<double> values;
  var _i = 0;

  @override
  double nextDouble() => values[_i++];

  @override
  int nextInt(int max) => (nextDouble() * max).floor();

  @override
  bool nextBool() => nextDouble() < 0.5;
}

void main() {
  group('突發事件：規則', () {
    test('一半機率發生；警察 30%、網紅 40%、觀光團 30%', () {
      expect(rollStallEvent(SeqRandom([0.5, 0]), pending: 100), isNull);
      expect(rollStallEvent(SeqRandom([0.49, 0.29]), pending: 100), StallEvent.police);
      expect(rollStallEvent(SeqRandom([0.1, 0.3]), pending: 100), StallEvent.influencer);
      expect(rollStallEvent(SeqRandom([0.1, 0.69]), pending: 100), StallEvent.influencer);
      expect(rollStallEvent(SeqRandom([0.1, 0.7]), pending: 100), StallEvent.tourGroup);
    });

    test('還沒領的收入太少不派警察，改成網紅', () {
      expect(rollStallEvent(SeqRandom([0.1, 0.1]), pending: 9), StallEvent.influencer);
      expect(rollStallEvent(SeqRandom([0.1, 0.1]), pending: 10), StallEvent.police);
    });

    test('沒收 20%（無條件捨去）', () {
      expect(confiscation(200), 40);
      expect(confiscation(24), 4);
      expect(confiscation(4), 0);
      expect(confiscation(-5), 0);
    });

    test('兩段時間重疊幾分鐘', () {
      final t = DateTime(2026, 12, 18, 20);
      expect(
          overlapMinutes(
              t, t.add(const Duration(hours: 2)), t.add(const Duration(minutes: 30)), t.add(const Duration(hours: 3))),
          90);
      expect(overlapMinutes(t, t.add(const Duration(hours: 1)), null, null), 0);
      expect(
          overlapMinutes(
              t, t.add(const Duration(hours: 1)), t.add(const Duration(hours: 2)), t.add(const Duration(hours: 3))),
          0);
    });

    test('結算：暫停的時間不賣也不算累積；加持的時間客人加倍', () {
      const stats = StallStats(level: 1, dishes: 1, stock: 100); // 每小時 5 位、每份 3
      final paused = settleSales(stats: stats, elapsedMinutes: 120, pendingMinutes: 0, carry: 0, pausedMinutes: 60);
      expect(paused.minutes, 60);
      expect(paused.coins, 15);
      final boosted = settleSales(stats: stats, elapsedMinutes: 120, pendingMinutes: 0, carry: 0, boostedMinutes: 60);
      expect(boosted.minutes, 120);
      expect(boosted.coins, 45, reason: '一小時 5 位 + 一小時 10 位');
    });
  });

  group('突發事件：存檔', () {
    late DateTime now;
    late SharedPreferences prefs;

    Future<ProgressStore> load(Map<String, Object> saved) async {
      SharedPreferences.setMockInitialValues(saved);
      prefs = await SharedPreferences.getInstance();
      return ProgressStore.load(clock: () => now);
    }

    /// 開張 4 天的攤位（Lv.1，每份 3），食材 [stock] 份、還沒領 [pending]。
    Future<ProgressStore> veteran({int pending = 100, int stock = 40}) => load({
          'stall_last': now.toIso8601String(),
          'stall_opened_at': now.subtract(const Duration(days: 4)).toIso8601String(),
          'stall_menu': ['chicken_cutlet'],
          'stall_stock': stock,
          'stall_pending': pending,
        });

    final always = [0.0, 0.0, 0.0, 0.0];

    setUp(() => now = DateTime(2026, 12, 18, 20));

    test('新玩家攤車 Lv.4 才有突發事件（一升級就有，不用等天數）；更新前開過攤位的老玩家直接有', () async {
      final fresh = await load({});
      await fresh.addCoins(StallStats.openCost);
      await fresh.openStall();
      expect(fresh.stallFeatureOpen(StallFeature.events), isFalse);
      expect(await fresh.rollDailyStallEvent(SeqRandom(always)), isNull);
      await prefs.setInt('stall_level', StallFeature.events.level);
      expect(await fresh.rollDailyStallEvent(SeqRandom(always)), isNotNull, reason: '剛開張也可以，不用等 3 天');

      final legacy = await load({
        'stall_last': now.toIso8601String(),
        'stall_menu': ['chicken_cutlet']
      });
      for (final f in StallFeature.values) {
        expect(legacy.stallFeatureOpen(f), isTrue, reason: '老玩家 ${f.name} 不會被鎖');
        expect(legacy.stallFeatureSeen(f), isTrue, reason: '老玩家不跳 NEW');
      }
      expect(await legacy.rollDailyStallEvent(SeqRandom(always)), isNotNull);

      // 新玩家之後開攤位，不會被當成老玩家
      final later = await load({'stall_unlock_checked': true});
      await later.addCoins(StallStats.openCost);
      await later.openStall();
      final again = await ProgressStore.load(clock: () => now);
      expect(again.stallFeatureOpen(StallFeature.decor), isFalse);
    });

    test('每天只抽一次，沒抽中也算', () async {
      final store = await veteran();
      expect(await store.rollDailyStallEvent(SeqRandom([0.9])), isNull, reason: '沒抽中');
      expect(await store.rollDailyStallEvent(SeqRandom(always)), isNull, reason: '今天抽過了');
      now = now.add(const Duration(days: 1));
      expect((await store.rollDailyStallEvent(SeqRandom(always)))!.event, StallEvent.police);
    });

    test('網紅加持或暫停營業還在時不抽、不算今天抽過，結束後再抽（不會兩個事件疊在一起）', () async {
      // 晚上 23:00 遇到網紅，加持到隔天 01:00
      now = DateTime(2026, 12, 18, 23);
      final store = await veteran();
      expect((await store.rollDailyStallEvent(SeqRandom([0.1, 0.5])))!.event, StallEvent.influencer);
      now = DateTime(2026, 12, 19, 0, 30);
      expect(store.stallBoostUntil, isNotNull);
      expect(await store.rollDailyStallEvent(SeqRandom(always), force: StallEvent.tourGroup), isNull,
          reason: '過了午夜但加持還在');
      expect(prefs.getString('stall_event_day'), '2026-12-18', reason: '還沒算今天抽過');
      now = DateTime(2026, 12, 19, 1, 1);
      expect((await store.rollDailyStallEvent(SeqRandom(always), force: StallEvent.tourGroup))!.event,
          StallEvent.tourGroup,
          reason: '加持結束，今天的事件照抽');

      // 暫停營業期間也一樣
      now = DateTime(2026, 12, 20, 23, 30);
      expect((await store.rollDailyStallEvent(SeqRandom(always)))!.event, StallEvent.police);
      await store.policeCaught();
      now = DateTime(2026, 12, 21, 0, 10);
      expect(await store.rollDailyStallEvent(SeqRandom(always)), isNull, reason: '還在暫停營業');
      now = DateTime(2026, 12, 21, 0, 31);
      expect(await store.rollDailyStallEvent(SeqRandom(always)), isNotNull, reason: '暫停結束再抽');
    });

    test('debug 指定事件：跳過機率，但每天一次照樣檢查', () async {
      final store = await veteran(pending: 0);
      final forced = await store.rollDailyStallEvent(SeqRandom([0.99]), force: StallEvent.police);
      expect(forced!.event, StallEvent.police, reason: '還沒領的收入少也照派');
      expect(await store.rollDailyStallEvent(SeqRandom([0.0]), force: StallEvent.police), isNull);
    });

    test('警察抓到：沒收 20%，暫停營業 1 小時不賣，之後恢復', () async {
      final store = await veteran(pending: 200);
      expect((await store.rollDailyStallEvent(SeqRandom([0.1, 0.1])))!.event, StallEvent.police);
      expect(await store.policeCaught(), 40);
      expect(store.stallPending, 160);
      expect(store.stallPausedUntil, now.add(const Duration(hours: 1)));
      now = now.add(const Duration(minutes: 59));
      expect(store.stallPendingPreview, 160, reason: '暫停中沒有收入');
      now = now.add(const Duration(minutes: 61)); // 抓到後 2 小時
      expect(store.stallPausedUntil, isNull);
      expect(store.stallPendingPreview, 160 + 15, reason: '恢復後一小時 5 位 × 3');
    });

    test('躲過警察：不扣錢，拿機靈獎 10 金幣', () async {
      final store = await veteran(pending: 200);
      await store.rollDailyStallEvent(SeqRandom([0.1, 0.1]));
      await store.policeEscaped();
      expect(store.coins, 10);
      expect(store.stallPending, 200);
      expect(store.stallPausedUntil, isNull);
    });

    test('網紅：接下來 2 小時客人加倍', () async {
      final store = await veteran(pending: 0);
      expect((await store.rollDailyStallEvent(SeqRandom([0.1, 0.5])))!.event, StallEvent.influencer);
      expect(store.stallBoostUntil, now.add(const Duration(hours: 2)));
      now = now.add(const Duration(hours: 3));
      expect(store.stallPendingPreview, 60 + 15, reason: '前 2 小時一小時 10 位、第 3 小時 5 位，每份 3');
      expect(store.stallBoostUntil, isNull);
    });

    test('觀光團：馬上賣 10 份；食材不夠就賣剩下的', () async {
      final store = await veteran(pending: 0);
      final tour = await store.rollDailyStallEvent(SeqRandom([0.1, 0.9]));
      expect(tour!.event, StallEvent.tourGroup);
      expect(tour.coins, 30);
      expect(store.stallPending, 30);
      expect(store.stallStock, 30);

      final few = await veteran(pending: 0, stock: 4);
      expect((await few.rollDailyStallEvent(SeqRandom([0.1, 0.9])))!.coins, 12);
      expect(few.stallStock, 0);
    });
  });
}
