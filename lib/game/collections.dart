import 'items.dart';

/// 圖鑑裡金幣攤的收藏品：累計賺過的金幣（不含儲值）到 [target] 就收錄。[id] 會寫進測試和圖檔名，上架後不要改。
/// 圖是從夜市街插畫的金幣攤裁下來的（assets/collect/）。
class CoinTreasure {
  const CoinTreasure(this.id, this.target);

  final String id;
  final int target;

  String get image => 'assets/collect/$id.png';
}

const coinTreasures = [
  CoinTreasure('coin_scatter', 1000),
  CoinTreasure('coin_silver', 5000),
  CoinTreasure('coin_stack', 20000),
  CoinTreasure('coin_bag', 50000),
  CoinTreasure('coin_bars', 100000),
  CoinTreasure('coin_chest', 300000),
];

/// 小吃圖鑑的收集里程碑：收錄到 [count] 種可以領一次獎勵（金幣，可能再加一個道具）。[count] 寫進存檔，上架後不要改。
class FoodMilestone {
  const FoodMilestone(this.count, this.coins, [this.item]);

  final int count;
  final int coins;
  final ItemType? item;
}

const foodMilestones = [
  FoodMilestone(5, 50),
  FoodMilestone(10, 80, ItemType.magnifier),
  FoodMilestone(15, 120),
  FoodMilestone(20, 150, ItemType.hourglass),
  FoodMilestone(25, 200, ItemType.charm),
  FoodMilestone(30, 300, ItemType.luckyCat),
];

/// 加上千分位逗號：300000 → 300,000。
String withCommas(int n) {
  final s = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}
