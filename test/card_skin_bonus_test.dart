import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/card_skins.dart';
import 'package:night_market_match/services/economy.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<ProgressStore> load(Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    return ProgressStore.load();
  }

  test('收藏加成：每多一款卡背 +1%，預設紅燈籠不算，最多 +20%', () {
    expect([for (final n in [0, 1, 2, 5, 11, 20, 21, 22, 30]) SkinBonusRules.collection(n)],
        [0, 0, 1, 4, 10, 19, 20, 20, 20]);
  });

  test('除了預設的紅燈籠，每款卡背都有加成，效果說明照主題寫', () {
    for (final skin in cardSkins) {
      expect(skin.perkPercent > 0, skin.id != defaultSkinId, reason: skin.id);
    }
    expect(skinById('fortune').perkLabel, '走透透 +5%');
    expect(skinById('goldfish').perkLabel, '撈金魚 +10%');
    expect(skinById('ringtoss').perkLabel, '點餐小費 +10%');
    expect(skinById('lantern_fest').perkLabel, '所有金幣 +6%');
    expect(skinById(defaultSkinId).perkLabel, isNull);
  });

  test('只有預設卡背：沒有加成', () async {
    final store = await load({});
    expect(await store.addCoins(100, source: CoinSource.tour), 0);
    expect(store.coins, 100);
  });

  test('裝備中的卡背只加自己那種金幣，收藏加成每種玩出來的金幣都加', () async {
    // 擁有招財金、撈金魚（收藏 +2%），裝備招財金（走透透 +5%）
    final store = await load({
      'owned_skins': ['fortune', 'goldfish'],
      'equipped_skin': 'fortune',
    });
    expect(store.skinCollectionPercent, 2);
    expect(store.skinBonusPercent(CoinSource.tour), 7);
    expect(store.skinBonusPercent(CoinSource.goldfish), 2, reason: '沒裝備撈金魚卡背，只有收藏加成');
    expect(store.skinBonusPercent(CoinSource.stall), 2);
    expect(store.skinBonusPercent(CoinSource.checkIn), 0, reason: '簽到不是玩出來的金幣');
    expect(store.skinBonusPercent(CoinSource.coinPack), 0, reason: '儲值不加');

    expect(await store.addCoins(200, source: CoinSource.tour), 14, reason: '200 × 7%');
    expect(store.coins, 214);
    expect(await store.addCoins(30, source: CoinSource.goldfish), 0, reason: '30 × 2% 無條件捨去');
    expect(await store.addCoins(100, source: CoinSource.wheel), 0);
    expect(await store.addCoins(100), 0, reason: '沒標來源不加');
    expect(store.coins, 444);
  });

  test('夜市燈會：所有玩出來的金幣都加', () async {
    final store = await load({
      'owned_skins': ['lantern_fest'],
      'equipped_skin': 'lantern_fest',
    });
    for (final source in [
      CoinSource.tour,
      CoinSource.endless,
      CoinSource.dailyChallenge,
      CoinSource.goldfish,
      CoinSource.stall,
      CoinSource.stallOrder,
    ]) {
      expect(store.skinBonusPercent(source), 7, reason: '$source：燈會 6% + 收藏 1%');
    }
    expect(store.skinBonusPercent(CoinSource.mission), 0);
  });

  test('收藏加成最多 20%：全部卡背都有也一樣', () async {
    final store = await load({
      'owned_skins': [for (final s in cardSkins) s.id],
      'equipped_skin': 'mahjong',
    });
    expect(cardSkins.length - 1, greaterThan(SkinBonusRules.collectionCap), reason: '卡背比上限多，才測得到封頂');
    expect(store.skinCollectionPercent, 20);
    expect(store.skinBonusPercent(CoinSource.tour), 30, reason: '摸麻將走透透 10% + 收藏 20%');
  });
}
