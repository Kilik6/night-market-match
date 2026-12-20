import 'dart:math';

import 'stall.dart';

/// 隔壁攤每週擂台：每週一換一位隔壁攤老闆，比這週領走的攤位收入。
///
/// 目標用「賣出幾份」訂，再乘上那週開始時的單價，所以攤車幾級難度都差不多。
/// 對手的進度照時間往前走，週末停在 [RivalTier.silver] 的目標；輸了不扣任何東西。
class Rival {
  const Rival(this.id, this.portions);

  /// 名字、台詞的 l10n 和人物、攤車圖（`assets/street/rival_<id>.png`、`rival_<id>_stall.png`）都用 id 對應。
  final String id;

  /// 一整週賣幾份，越多越難贏：賣得比他多是小贏，一半是雖敗猶榮，1.5 倍是大勝。
  final int portions;
}

const rivals = [
  Rival('uncle', 240),
  Rival('grandma', 360),
  Rival('squid', 320),
  Rival('boba', 420),
];

enum RivalTier { none, bronze, silver, gold }

class RivalWeek {
  const RivalWeek({required this.weekStart, required this.start, required this.price, required this.earned});

  /// 每一級要賣幾份（整週），照這週對手的實力算。
  int portions(RivalTier tier) => switch (tier) {
        RivalTier.none => 0,
        RivalTier.bronze => (rival.portions / 2).ceil(),
        RivalTier.silver => rival.portions,
        RivalTier.gold => (rival.portions * 1.5).ceil(),
      };

  /// 每一級的獎勵金幣。
  static const rewards = {RivalTier.none: 0, RivalTier.bronze: 100, RivalTier.silver: 250, RivalTier.gold: 500};

  /// 第一週的週一（對手輪替從這週算起）。
  static final _firstMonday = DateTime.utc(2026, 1, 5);

  /// 這週的週一 00:00（本地時間）。
  final DateTime weekStart;

  /// 這週從什麼時候開始算（週中才開張、或隔了幾天才回來，就從那時算，目標按剩下的時間打折）。
  final DateTime start;

  /// 這週開始時的每份單價（週中升級也不改目標）。
  final int price;

  /// 這週領走的攤位收入（不含看廣告多拿的那一份）。
  final int earned;

  /// [t] 那週的週一 00:00。
  static DateTime mondayOf(DateTime t) => DateTime(t.year, t.month, t.day - (t.weekday - 1));

  /// 下週一 00:00（用日期加 7 天，遇到日光節約時間也是午夜）。
  DateTime get weekEnd => DateTime(weekStart.year, weekStart.month, weekStart.day + 7);

  /// 第幾週（輪替對手用）。
  int get index => DateTime.utc(weekStart.year, weekStart.month, weekStart.day).difference(_firstMonday).inDays ~/ 7;

  Rival get rival => rivals[index % rivals.length];

  /// 這週能比的時間佔整週的比例（整週是 1）。
  double get share {
    final total = weekEnd.difference(weekStart).inSeconds;
    final left = weekEnd.difference(start.isBefore(weekStart) ? weekStart : start).inSeconds;
    return total <= 0 ? 1 : (left / total).clamp(0.0, 1.0);
  }

  /// 拿到 [tier] 要領走多少金幣（至少賣 1 份）。
  int goal(RivalTier tier) {
    if (tier == RivalTier.none) return 0;
    return max(1, (portions(tier) * share).ceil()) * price;
  }

  /// 目前達到哪一級。
  RivalTier get tier {
    for (final t in [RivalTier.gold, RivalTier.silver, RivalTier.bronze]) {
      if (earned >= goal(t)) return t;
    }
    return RivalTier.none;
  }

  int get reward => rewards[tier]!;

  /// 下一個還沒達到的等級；已經大勝回傳 null。
  RivalTier? get nextTier => switch (tier) {
        RivalTier.none => RivalTier.bronze,
        RivalTier.bronze => RivalTier.silver,
        RivalTier.silver => RivalTier.gold,
        RivalTier.gold => null,
      };

  /// 對手到 [now] 為止的收入：從開始到週末照時間增加，最後停在 [RivalTier.silver] 的目標。
  int rivalEarned(DateTime now) {
    final from = start.isBefore(weekStart) ? weekStart : start;
    final total = weekEnd.difference(from).inSeconds;
    final done = total <= 0 ? 1.0 : (now.difference(from).inSeconds / total).clamp(0.0, 1.0);
    return (goal(RivalTier.silver) * done).round();
  }

  /// 到下一級還要翻幾局（每局補 [StallStats.restockPerGame] 份）；已經大勝回傳 null。
  int? gamesToNext() {
    final next = nextTier;
    if (next == null) return null;
    final perGame = StallStats.restockPerGame * price;
    return max(1, ((goal(next) - earned) / perGame).ceil());
  }

  /// 這週還剩多久。
  Duration left(DateTime now) {
    final d = weekEnd.difference(now);
    return d.isNegative ? Duration.zero : d;
  }
}
