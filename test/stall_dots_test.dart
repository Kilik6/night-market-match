import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/rival.dart';
import 'package:night_market_match/game/stall_decor.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime now;
  late SharedPreferences prefs;

  Future<ProgressStore> load(Map<String, Object> saved) async {
    // 老玩家：裝潢、擂台都已經開放
    SharedPreferences.setMockInitialValues({
      'stall_unlock_legacy': true,
      'stall_last': now.toIso8601String(),
      'stall_menu': ['chicken_cutlet'],
      ...saved,
    });
    prefs = await SharedPreferences.getInstance();
    return ProgressStore.load(clock: () => now);
  }

  setUp(() => now = DateTime(2026, 12, 23, 20)); // 星期三

  test('裝潢紅點：有新買得起的才亮，看過就熄；之後又買得起新的再亮', () async {
    final store = await load({'coins': 0});
    expect(store.decorDot, isFalse);
    await store.addCoins(StallDecor.signWood.price);
    expect(store.decorDot, isTrue);
    await store.markDecorDotSeen();
    expect(store.decorDot, isFalse, reason: '看過了');
    await store.addCoins(StallDecor.signLightbox.price);
    expect(store.decorDot, isTrue, reason: '又多一件買得起');
  });

  test('裝潢紅點：擺出的搭配再一件就能揭曉，而且那件已經有了', () async {
    final store = await load({
      'coins': 0,
      'stall_decor': [StallDecor.signWood.name, StallDecor.lightsLantern.name],
      'stall_decor_on_sign': StallDecor.signWood.name,
    });
    expect(store.decorSetShown(DecorSet.oldTown), 1);
    expect(store.decorDot, isTrue, reason: '燈籠買過了，換上就揭曉古早味老攤');
    await store.markDecorDotSeen();
    expect(store.decorDot, isFalse);
  });

  test('擂台紅點：現在領收入就能拿下一面獎牌；領完就熄', () async {
    final store = await load({});
    await store.syncRival();
    final week = store.rivalWeek!;
    expect(store.rivalDot, isFalse);
    await prefs.setInt('stall_pending', week.goal(RivalTier.bronze));
    expect(store.rivalDot, isTrue);
    await store.collectStall();
    expect(store.rivalWeek!.tier, RivalTier.bronze);
    expect(store.rivalDot, isFalse, reason: '領完了，下一面還差很多');
  });

  test('擂台紅點：最後一天還沒拿到銅牌就亮，看過擂台就熄', () async {
    final store = await load({});
    await store.syncRival();
    expect(store.rivalDot, isFalse);
    now = DateTime(2026, 12, 27, 12); // 星期日中午
    expect(store.rivalDot, isTrue);
    await store.markRivalDotSeen();
    expect(store.rivalDot, isFalse);
  });

  test('新玩家還沒解鎖裝潢、擂台時不亮', () async {
    SharedPreferences.setMockInitialValues({
      'stall_unlock_checked': true,
      'stall_last': now.toIso8601String(),
      'stall_menu': ['chicken_cutlet'],
      'coins': 100000,
    });
    final store = await ProgressStore.load(clock: () => now);
    expect(store.decorDot, isFalse);
    expect(store.rivalDot, isFalse);
  });
}
