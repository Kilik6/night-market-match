import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/card_skins.dart';
import 'package:night_market_match/game/items.dart';
import 'package:night_market_match/game/season.dart';
import 'package:night_market_match/game/stall_decor.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => ScoreSeason.debugSeasons = null);

  Future<ProgressStore> storeAt(DateTime now, [Map<String, Object> saved = const {}]) async {
    SharedPreferences.setMockInitialValues({'tutorial_done': true, ...saved});
    return ProgressStore.load(clock: () => now);
  }

  test('賽季用台灣時間換月：台灣 1/1 00:00 就是 1 月賽季，不管手機時區', () {
    expect(seasonIdAt(DateTime.utc(2026, 12, 31, 15, 59)), '2026-12');
    expect(seasonIdAt(DateTime.utc(2026, 12, 31, 16)), '2027-01');
    expect(seasonIdAt(DateTime.utc(2027, 1, 31, 16)), '2027-02');
    final jan = ScoreSeason.all.firstWhere((s) => s.id == '2027-01');
    expect(jan.endsAt, DateTime.utc(2027, 1, 31, 16), reason: '台灣 2/1 00:00 結束');
    expect(jan.title, '1 月新春賽季');
    expect(ScoreSeason.at(DateTime.utc(2027, 1, 15)), jan);
    expect(ScoreSeason.at(DateTime.utc(2026, 12, 27)), isNull, reason: '第一季從 2027 年 1 月開始');
  });

  test('1 月限定卡背、燈串不能用金幣買', () {
    final jan = ScoreSeason.all.firstWhere((s) => s.id == '2027-01');
    final skin = skinById(jan.skinId);
    expect(skin.id, jan.skinId);
    expect(skin.seasonOnly, isTrue);
    expect(skin.buyable, isFalse);
    expect(jan.decor.buyable, isFalse);
    expect(jan.decor.slot, DecorSlot.lights);
    expect(ScoreSeason.ofSkin(jan.skinId), jan);
    expect(ScoreSeason.ofDecor(jan.decor), jan);
  });

  test('大胃王打到門檻馬上發獎，每個門檻只發一次；分數低的不會蓋掉本季最高', () async {
    final store = await storeAt(DateTime.utc(2027, 1, 15));
    final jan = store.season!;
    expect(store.seasonBest(jan), 0);
    expect(store.nextSeasonTier(jan), SeasonTier.tickets);

    await store.recordEndlessScore(12000);
    expect(store.seasonBest(jan), 12000);
    expect(store.seasonClaimed(jan), {SeasonTier.tickets});
    expect(store.boughtPlayTickets, SeasonTier.ticketCount);
    expect(store.nextSeasonTier(jan), SeasonTier.items);

    // 喝酸梅湯後同一局會再記一次，不能重複發
    await store.recordEndlessScore(12000);
    await store.recordEndlessScore(3000);
    expect(store.seasonBest(jan), 12000);
    expect(store.boughtPlayTickets, SeasonTier.ticketCount);

    // 一局直接跳過好幾個門檻：全部一起發
    await store.recordEndlessScore(250000);
    expect(store.seasonClaimed(jan), SeasonTier.values.toSet());
    for (final item in SeasonTier.rewardItems) {
      expect(store.itemCount(item), SeasonTier.itemCount);
    }
    expect(store.itemCount(ItemType.luckyCat), 0);
    expect(store.ownedDecor, contains(jan.decor));
    expect(store.ownedSkins, contains(jan.skinId));
    expect(store.nextSeasonTier(jan), isNull);
    expect(store.boughtPlayTickets, SeasonTier.ticketCount, reason: '遊戲券只在 1 萬分那次發');
  });

  test('賽季分數跟歷史最高分各記各的：歷史最高分不會被歸零，賽季也不會拿以前的紀錄', () async {
    final store = await storeAt(DateTime.utc(2027, 1, 2), {'endless_best_score': 300000});
    final jan = store.season!;
    expect(store.seasonBest(jan), 0);
    await store.recordEndlessScore(60000);
    expect(store.endlessBest, 300000);
    expect(store.seasonBest(jan), 60000);
    expect(store.seasonClaimed(jan), {SeasonTier.tickets, SeasonTier.items});
  });

  test('沒有賽季的月份：不記分、不發獎，也不跳開季公告', () async {
    final store = await storeAt(DateTime.utc(2026, 12, 27));
    expect(store.season, isNull);
    await store.recordEndlessScore(500000);
    expect(store.boughtPlayTickets, 0);
    expect(store.seasonIntroPending, isFalse);
  });

  test('開季公告每季只跳一次', () async {
    final store = await storeAt(DateTime.utc(2027, 1, 3));
    expect(store.seasonIntroPending, isTrue);
    await store.markSeasonIntroSeen();
    expect(store.seasonIntroPending, isFalse);
  });

  test('賽季限定燈串不會讓裝潢分頁亮紅點（不能買）', () async {
    // 能買的裝潢都買了，只剩買不到的限定燈串
    final store = await storeAt(DateTime.utc(2027, 1, 3), {
      'coins': 99999,
      'stall_unlock_legacy': true,
      'stall_decor': [for (final d in StallDecor.values) if (d.buyable) d.name],
    });
    expect(store.ownedDecor, isNot(contains(StallDecor.lightsNewYear)));
    expect(store.decorDot, isFalse);
  });
}
