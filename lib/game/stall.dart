import 'dart:math';

/// 我的攤位的經營數值：攤車等級、招牌菜、食材、人氣和離線收入。
///
/// 人氣決定每小時來幾位客人；每位客人買一份，扣一份食材、收 [price] 金幣。
/// 食材賣完就沒有生意（人氣也掉到冷清），玩一局翻牌補 [restockPerGame] 份。
/// 離線收入最多累積 [maxHours] 小時，領走後重新累積。
class StallStats {
  const StallStats({required this.level, required this.dishes, required this.stock, this.popularityPenalty = 0});

  static const maxLevel = 10;
  static const maxDishes = 5;
  static const maxHours = 8;
  static const restockPerGame = 15;

  /// 開張費：新玩家先玩翻牌存到這麼多金幣，才能開自己的攤位。
  static const openCost = 200;

  /// 人氣到這裡算熱鬧，低於 [quietBelow] 算冷清。
  static const busyFrom = 60;
  static const quietBelow = 30;

  /// 食材賣完時人氣最多只剩這麼多。
  static const soldOutPopularity = 15;

  final int level;
  final int dishes;
  final int stock;

  /// 客人點餐沒做、走掉了，人氣暫時扣這麼多（見 StallOrderRules）。
  final int popularityPenalty;

  /// 不扣人氣時的樣子（算結算時沒扣分的那段時間）。
  StallStats get withoutPenalty => StallStats(level: level, dishes: dishes, stock: stock);

  /// 食材最多存幾份：攤車越大放越多。
  int get maxStock => 30 + 10 * level;

  /// 每份賣多少金幣：每升兩級多 1 枚（Lv.1 是 3、Lv.10 是 8）。
  int get price => 3 + level ~/ 2;

  /// 人氣 0～100：招牌菜越多、攤車越大越熱鬧；食材賣完就冷清。
  int get popularity {
    final base = max<int>(
        0, min<int>(100, 20 + 14 * min<int>(dishes, maxDishes) + 3 * min<int>(level, maxLevel)) - popularityPenalty);
    return stock > 0 ? base : min(base, soldOutPopularity);
  }

  bool get busy => popularity >= busyFrom;
  bool get quiet => popularity < quietBelow;

  /// 每小時來幾位客人。
  int get customersPerHour => 2 + popularity ~/ 10;

  /// 每小時收入（食材賣完就是 0）。
  int get incomePerHour => stock > 0 ? customersPerHour * price : 0;

  /// 升到下一級要花的金幣；已經滿級回傳 null。
  int? get upgradeCost => level >= maxLevel ? null : 500 * level;

  /// 再上架一道招牌菜要花的金幣；滿了回傳 null。第一道免費。
  int? get dishCost => dishes >= maxDishes ? null : 150 * dishes;

  /// 升一級後的每小時收入（給升級按鈕顯示）。
  int get incomeAfterUpgrade => StallStats(level: level + 1, dishes: dishes, stock: max(stock, 1), popularityPenalty: popularityPenalty).incomePerHour;
}

/// 一段時間的生意結算結果。
class StallSales {
  const StallSales({required this.minutes, required this.portions, required this.coins, required this.carry});

  /// 這次算進累積時間的分鐘數（扣掉已經存滿的部分）。
  final double minutes;

  /// 賣出幾份（扣多少食材）。
  final int portions;
  final int coins;

  /// 不滿一份的零頭，留到下次結算。
  final double carry;
}

/// 從上次結算到現在賣了多少：累積時間最多 [StallStats.maxHours]，賣的份數不超過食材。
///
/// [pausedMinutes] 是這段時間裡暫停營業（警察抓到）的分鐘數：不賣也不算進累積時間。
/// [boostedMinutes] 是網紅加持的分鐘數：客人加倍。
/// [penalizedMinutes] 是人氣被扣（客人點餐沒做）的分鐘數：這段時間照 [stats] 算，其他時間照不扣分的人氣算。
StallSales settleSales({
  required StallStats stats,
  required double elapsedMinutes,
  required double pendingMinutes,
  required double carry,
  double pausedMinutes = 0,
  double boostedMinutes = 0,
  double penalizedMinutes = 0,
}) {
  final room = max(0.0, StallStats.maxHours * 60 - pendingMinutes);
  final open = max(0.0, elapsedMinutes - max(0.0, pausedMinutes));
  final minutes = min(open, room);
  if (stats.stock <= 0) return StallSales(minutes: minutes, portions: 0, coins: 0, carry: 0);
  final boosted = min(max(0.0, boostedMinutes), minutes);
  final normal = stats.withoutPenalty.customersPerHour;
  final penalized = min(max(0.0, penalizedMinutes), minutes);
  final sales = (normal * (minutes - penalized + boosted) + stats.customersPerHour * penalized) / 60 + carry;
  final whole = sales.floor();
  final portions = min(whole, stats.stock);
  return StallSales(
    minutes: minutes,
    portions: portions,
    coins: portions * stats.price,
    carry: portions == whole ? sales - whole : 0,
  );
}
