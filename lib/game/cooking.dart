import 'dart:math';

import 'cutlet_flavor.dart';
import 'night_market_data.dart';
import 'stall.dart';
import '../l10n/l10n.dart';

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

/// 整張單的表現（好幾份合起來）：全部完美才算完美，平均有不錯就算不錯。
CookGrade orderGrade(List<CookGrade> grades) {
  if (grades.every((g) => g == CookGrade.perfect)) return CookGrade.perfect;
  final points = grades.fold(0, (sum, g) => sum + g.index);
  return points >= grades.length ? CookGrade.good : CookGrade.poor;
}

abstract final class StallOrderRules {
  /// 客人等多久，過了就走掉、人氣下降。
  static const lifetime = Duration(minutes: 30);

  /// 客人沒等到菜走掉：人氣扣多少。沒顧攤時一直有客人走掉，也只扣一次，做好下一張單才會再算。
  static const missPenalty = 5;

  /// 做好一份人氣加多少：完美 3、不錯 2、失手 1；整張單做完再加 [orderPopularity]。
  static int popularityGain(CookGrade grade) => grade.index + 1;
  static const orderPopularity = 2;

  /// 一批客人都走了以後，下一批多久後來：越熱鬧來得越快。
  static Duration gap(int popularity) => popularity >= StallStats.packedFrom
      ? const Duration(seconds: 30)
      : popularity >= StallStats.busyFrom
          ? const Duration(minutes: 1)
          : const Duration(minutes: 2);

  /// 一天最多幾張訂單。
  static const perDay = 200;

  /// 小費是攤位每份售價的幾倍。
  static int tipFactor(CookGrade grade) => switch (grade) {
        CookGrade.perfect => 10,
        CookGrade.good => 6,
        CookGrade.poor => 2,
      };

  static int tip(CookGrade grade, int price) => tipFactor(grade) * price;

  /// 一張單最多幾份。
  static const maxCount = 10;

  /// 現在的人氣一張單最多點幾份：冷清 2、普通 4、熱鬧 6、熱鬧滾滾 10。
  static int maxCountFor(int popularity) => popularity >= StallStats.packedFrom
      ? maxCount
      : popularity >= StallStats.busyFrom
          ? 6
          : popularity >= StallStats.quietBelow
              ? 4
              : 2;

  /// 這張單要幾份：1～[most] 隨機，份數多的比較少見。
  static int rollCount(Random random, int most) => 1 + min(random.nextInt(most), random.nextInt(most));

  /// 一批來幾位客人：冷清 1、普通 2、熱鬧 3、熱鬧滾滾 4～5。每位都會點一張單，拿到就走，下一位馬上接著點；
  /// 整批都走了，隔 [gap] 再來下一批。
  static const maxGroup = 5;
  static int groupSize(int popularity, Random random) => popularity >= StallStats.packedFrom
      ? 4 + random.nextInt(2)
      : popularity >= StallStats.busyFrom
          ? 3
          : popularity >= StallStats.quietBelow
              ? 2
              : 1;

  /// 同一批連續幾張都完美：第 2 張起小費多 10%，第 3 張起多 20%。
  static int streakBonusPercent(int streak) => streak >= 3 ? 20 : (streak == 2 ? 10 : 0);

  /// 每份的成本：金幣是售價的 2 倍（失手的小費剛好打平），另外用掉攤位食材 1 份。
  static const costFactor = 2;
  static const stockCost = 1;
  static int cost(int price, [int count = 1]) => costFactor * price * count;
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

/// 一張點餐單：客人要什麼、等到什麼時候。
class StallOrder {
  const StallOrder({required this.foodId, required this.until, this.flavors = const []});

  final String foodId;
  final DateTime until;

  /// 每一份雞排要的口味，一份炸一次；其他菜是空的（只點一份）。
  final List<CutletFlavor> flavors;

  /// 要幾份（1～[StallOrderRules.maxCount]）。
  int get count => max(1, flavors.length);

  /// 全部同一種口味時是那個口味；混著點或不是雞排是 null。
  CutletFlavor? get flavor => flavors.toSet().length == 1 ? flavors.first : null;

  /// 每種口味各幾份。
  Map<CutletFlavor, int> get byFlavor =>
      {for (final f in flavors.toSet()) f: flavors.where((x) => x == f).length};

  /// 「兩份」這樣的寫法。
  String get portions => l10n.portions('$count');

  /// 客人點的菜名，例如「香辣雞排」；混著點就是「雞排」。
  String get name => flavor?.dishName ?? foods.firstWhere((f) => f.id == foodId).name;

  /// 菜名加份數，例如「香辣雞排 ×3」；一份就只有菜名。
  String get nameWithCount => count > 1 ? '$name ×$count' : name;

  /// 客人開口說的話：兩種口味會分開講，三種以上太長了只說總共幾份（卡片上有明細）。
  String get speech => byFlavor.length == 2
      ? l10n.orderMixed([for (final MapEntry(:key, :value) in byFlavor.entries) '${key.label}${l10n.portions('$value')}'].join('、'))
      : l10n.cook04(portions, name);

  CookDish get dish => cookDishFor(foodId)!;

  Duration left(DateTime now) => until.isAfter(now) ? until.difference(now) : Duration.zero;
}
