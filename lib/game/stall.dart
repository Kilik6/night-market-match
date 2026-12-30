import 'dart:math';

/// 我的攤位的經營數值：攤車等級、雞排口味、食材、人氣和離線收入。
///
/// 人氣決定每小時來幾位客人；每位客人買一份，扣一份食材、收 [price] 金幣。
/// 人氣是經營出來的（[heat]）：做點單會上升，每小時慢慢下降，最低到上限的一半；口味和攤車等級決定上限。
/// 食材賣完就沒有生意（人氣照常顯示，攤位另外寫食材賣光了），只有翻牌配對到雞排才補，每對補 [restockPerMatch] 份。
/// 離線收入最多累積 [maxHours] 小時，領走後重新累積。
class StallStats {
  const StallStats({required this.level, required this.dishes, required this.stock, this.heat, this.decorBonus = 0});

  static const maxLevel = 30;

  /// 原本的最高等級。過了這級以後售價、人氣上限漲得比較慢，升級也貴很多。
  static const classicMaxLevel = 10;
  static const maxDishes = 5;
  static const maxHours = 8;
  static const restockPerMatch = 2;

  /// 開張費：新玩家先玩翻牌存到這麼多金幣，才能開自己的攤位。
  static const openCost = 200;

  /// 人氣到這裡算熱鬧滾滾、熱鬧，低於 [quietBelow] 算冷清。
  static const packedFrom = 80;
  static const busyFrom = 60;
  static const quietBelow = 30;

  /// 人氣每小時掉多少（最低掉到 [popularityFloor]）。
  static const popularityDecayPerHour = 2;

  /// 人氣超過這裡算爆滿（裝潢、口味可以把上限推過 100%）。
  static const overflowFrom = 100;

  /// 人氣上限最高到這裡。
  static const maxPopularity = 200;

  final int level;

  /// 上架幾種雞排口味。
  final int dishes;
  final int stock;

  /// 存檔裡經營出來的人氣；還沒存過是 null，照舊的算法（口味和攤車）當起點。
  final double? heat;

  /// 裝潢（含搭配）加的人氣上限。
  final int decorBonus;

  /// 食材最多存幾份：攤車越大放越多。
  int get maxStock => 30 + 10 * level;

  /// 每份賣多少金幣：每升兩級多 1 枚（Lv.1 是 3、Lv.10 是 8、Lv.30 是 18）。
  int get price => 3 + min<int>(level, maxLevel) ~/ 2;

  /// 人氣最高到多少：口味越多、攤車越大、裝潢越好，上限越高，可以超過 100%（最高 [maxPopularity]）。
  int get popularityCap =>
      min<int>(maxPopularity, 40 + 10 * min<int>(dishes, maxDishes) + _levelPopularity + decorBonus);

  /// 攤車等級加的人氣上限：Lv.10 以前每級 +2，之後每級 +3（Lv.30 加 80；口味、裝潢全滿時 Lv.29 起碰到 [maxPopularity]）。
  int get _levelPopularity =>
      2 * min<int>(level, classicMaxLevel) + 3 * max<int>(0, min<int>(level, maxLevel) - classicMaxLevel);

  /// 太久沒顧攤，人氣最低掉到這裡（上限的一半）。
  int get popularityFloor => max(10, popularityCap ~/ 2);

  /// 改成經營人氣以前的算法，舊存檔和剛開張的起點。
  static double startPopularity(int level, int dishes) =>
      min<int>(100, 20 + 14 * min<int>(dishes, maxDishes) + 3 * min<int>(level, classicMaxLevel)).toDouble();

  /// 人氣 0～[popularityCap]，經營出來的，不看食材。
  int get popularity => (heat ?? startPopularity(level, dishes)).round().clamp(0, popularityCap);

  bool get packed => popularity >= packedFrom;

  /// 人氣衝破 100%。
  bool get overflowing => popularity > overflowFrom;
  bool get busy => popularity >= busyFrom;
  bool get quiet => popularity < quietBelow;

  bool get soldOut => stock <= 0;

  /// 剩 [left] 份食材時，大約再幾分鐘會賣光（照現在每小時的客人數）。
  int minutesUntilSoldOut(int left) => (left * 60 / customersPerHour).ceil();

  /// 食材剩不到這麼多分鐘的量，就提醒補貨。
  static const lowStockMinutes = 120;

  /// 攤位前沒什麼人：人氣冷清，或食材賣光了沒東西賣。
  bool get deserted => soldOut || quiet;

  /// 每小時來幾位客人。
  int get customersPerHour => 2 + popularity ~/ 10;

  /// 每小時收入（食材賣完就是 0）。
  int get incomePerHour => stock > 0 ? customersPerHour * price : 0;

  /// 升到下一級要花的金幣；已經滿級回傳 null。
  /// Lv.10 以前每級 500×等級；Lv.10→11 要 10000，之後每級再貴 2500（Lv.29→30 要 57500）。
  int? get upgradeCost => level >= maxLevel
      ? null
      : level < classicMaxLevel
          ? 500 * level
          : 10000 + 2500 * (level - classicMaxLevel);

  /// 再上架一種口味要花的金幣；滿了回傳 null。原味免費。
  int? get dishCost => dishes >= maxDishes ? null : 150 * dishes;

  /// 升一級後的每小時收入（給升級按鈕顯示）。
  int get incomeAfterUpgrade =>
      StallStats(level: level + 1, dishes: dishes, stock: max(stock, 1), heat: heat, decorBonus: decorBonus)
          .incomePerHour;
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
/// 食材賣光以後沒有生意，那段時間不算進累積時間（不然賣光放著，累積滿了收入卻是 0，補貨後也不會再賣）。
///
/// [pausedMinutes] 是這段時間裡暫停營業（警察抓到）的分鐘數：不賣也不算進累積時間。
/// [boostedMinutes] 是網紅加持的分鐘數：客人加倍。
StallSales settleSales({
  required StallStats stats,
  required double elapsedMinutes,
  required double pendingMinutes,
  required double carry,
  double pausedMinutes = 0,
  double boostedMinutes = 0,
}) {
  final room = max(0.0, StallStats.maxHours * 60 - pendingMinutes);
  final open = max(0.0, elapsedMinutes - max(0.0, pausedMinutes));
  final minutes = min(open, room);
  if (stats.stock <= 0) return const StallSales(minutes: 0, portions: 0, coins: 0, carry: 0);
  final boosted = min(max(0.0, boostedMinutes), minutes);
  final sales = stats.customersPerHour * (minutes + boosted) / 60 + carry;
  final whole = sales.floor();
  final portions = min(whole, stats.stock);
  // 中途賣光：只算到賣完那一刻（照賣出的比例）
  final soldOut = portions < whole;
  final used = soldOut && sales > carry ? minutes * ((portions - carry) / (sales - carry)).clamp(0.0, 1.0) : minutes;
  return StallSales(
    minutes: used,
    portions: portions,
    coins: portions * stats.price,
    carry: portions == whole ? sales - whole : 0,
  );
}
