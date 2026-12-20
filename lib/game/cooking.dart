import 'dart:math';

/// 客人點餐要玩家親手做的菜：每種菜兩個步驟，各自評分。
enum CookDish {
  /// 炸雞排：下鍋炸到金黃起鍋 → 撒胡椒粉。
  cutlet,

  /// 飲料：按住倒到刻度線 → 封膜搖一搖。
  drink,
}

/// 招牌菜（[Food.id]）對應要做哪一種菜；還沒有做菜玩法的回傳 null。
CookDish? cookDishFor(String foodId) => switch (foodId) {
      'chicken_cutlet' => CookDish.cutlet,
      'bubble_tea' || 'papaya_milk' => CookDish.drink,
      _ => null,
    };

/// 每一步的評分，也是整道菜的評分。
enum CookGrade { poor, good, perfect }

/// 兩步合起來：都完美才算完美；至少一步做得不錯（或一步完美）算不錯；其他算失手。
CookGrade overallGrade(CookGrade a, CookGrade b) {
  final points = a.index + b.index;
  if (points == 4) return CookGrade.perfect;
  return points >= 2 ? CookGrade.good : CookGrade.poor;
}

abstract final class StallOrderRules {
  /// 客人等多久，過了就走掉、人氣下降。
  static const lifetime = Duration(minutes: 30);

  /// 客人沒等到菜走掉：人氣扣多少、扣多久（從客人走掉時算起）。
  /// 期間又走掉一位就再扣一次、重新計時，最多扣到 [missPenaltyMax]。
  static const missPenalty = 10;
  static const missPenaltyMax = 30;
  static const missDuration = Duration(hours: 2);

  /// 做完或過期後，下一位點餐的客人多久後出現。
  static const gap = Duration(minutes: 2);

  /// 一天最多幾張訂單。
  static const perDay = 200;

  /// 小費是攤位每份售價的幾倍。
  static int tipFactor(CookGrade grade) => switch (grade) {
        CookGrade.perfect => 10,
        CookGrade.good => 6,
        CookGrade.poor => 2,
      };

  static int tip(CookGrade grade, int price) => tipFactor(grade) * price;

  /// 做一道菜的成本：金幣是每份售價的 2 倍（失手的小費剛好打平），另外用掉攤位食材 1 份。
  static const costFactor = 2;
  static const stockCost = 1;
  static int cost(int price) => costFactor * price;
}

/// 炸雞排：熟度隨油炸時間從 0 往上加，1 以上就焦了。
abstract final class FryRules {
  /// 從下鍋到全焦（熟度 1）要幾秒。
  static const secondsToBurn = 5.0;

  /// 金黃酥脆（完美）的熟度區間。
  static const perfectFrom = 0.70;
  static const perfectTo = 0.84;

  /// 還能吃（不錯）的熟度區間。
  static const goodFrom = 0.55;
  static const goodTo = 0.95;

  static double doneness(double seconds) => max(0, seconds) / secondsToBurn;

  static CookGrade grade(double doneness) {
    if (doneness >= perfectFrom && doneness <= perfectTo) return CookGrade.perfect;
    if (doneness >= goodFrom && doneness <= goodTo) return CookGrade.good;
    return CookGrade.poor;
  }
}

/// 撒胡椒粉：胡椒罐在雞排上方左右擺，點下去時罐子在雞排正上方才算撒中。
abstract final class PepperRules {
  /// 一共撒幾下。
  static const shakes = 3;

  /// 擺一個來回要幾秒。
  static const period = 1.3;

  /// 罐子位置 -1～1，絕對值在這以內算在雞排上方。
  static const hitWithin = 0.35;

  /// 第 [seconds] 秒時罐子的位置（-1 最左、1 最右）。
  static double position(double seconds) => sin(seconds / period * 2 * pi);

  static bool hit(double position) => position.abs() <= hitWithin;

  /// 撒中幾下：全中完美、中 2 下不錯。
  static CookGrade grade(int hits) => hits >= shakes
      ? CookGrade.perfect
      : hits >= shakes - 1
          ? CookGrade.good
          : CookGrade.poor;
}

/// 倒飲料：按住倒、放開停，只能倒一次；水位 1 就滿出來了。
abstract final class PourRules {
  /// 倒滿一整杯（水位 1）要幾秒。
  static const secondsToFull = 2.6;

  /// 刻度線的位置。
  static const line = 0.8;

  /// 離刻度線多近算完美、算不錯。
  static const perfectWithin = 0.035;
  static const goodWithin = 0.09;

  static double level(double seconds) => max(0, seconds) / secondsToFull;

  static CookGrade grade(double level) {
    if (level >= 1) return CookGrade.poor; // 滿出來
    final off = (level - line).abs();
    if (off <= perfectWithin) return CookGrade.perfect;
    return off <= goodWithin ? CookGrade.good : CookGrade.poor;
  }
}

/// 搖飲料：連續點杯子把搖晃量表集滿；量表會慢慢掉，越快集滿越好。
abstract final class ShakeRules {
  /// 每點一下加多少。
  static const perTap = 0.1;

  /// 每秒掉多少。
  static const decayPerSecond = 0.18;

  /// 幾秒內集滿算完美、算不錯。
  static const perfectWithin = 2.5;
  static const goodWithin = 4.5;

  static CookGrade grade(double seconds) => seconds <= perfectWithin
      ? CookGrade.perfect
      : seconds <= goodWithin
          ? CookGrade.good
          : CookGrade.poor;
}

/// 一張點餐單：客人要哪一道招牌菜、等到什麼時候。
class StallOrder {
  const StallOrder({required this.foodId, required this.until});

  final String foodId;
  final DateTime until;

  CookDish get dish => cookDishFor(foodId)!;

  Duration left(DateTime now) => until.isAfter(now) ? until.difference(now) : Duration.zero;
}
