import 'dart:math';

/// 套圈圈的獎品：越後排越小、越難套，金幣越多。[tolerance] 是圈圈落點離獎品中心多近才算套中。
enum RingPrize {
  near(coins: 12, tolerance: 4.6),
  middle(coins: 25, tolerance: 3.9),
  far(coins: 45, tolerance: 3.3),
  jackpot(coins: 100, tolerance: 2.6);

  const RingPrize({required this.coins, required this.tolerance});
  final int coins;
  final double tolerance;
}

/// 場上的一個獎品。
class RingTarget {
  RingTarget(this.prize, this.at, this.look);

  final RingPrize prize;
  final Point<double> at;

  /// 畫哪一種獎品（純外觀）。
  final int look;

  bool won = false;
}

/// 丟出去的圈圈：從底下 [RingTossGame.origin] 飛到 [to]，[t] 是飛了幾秒。
class FlyingRing {
  FlyingRing(this.to);

  final Point<double> to;
  double t = 0;

  double get progress => (t / RingTossGame.flight).clamp(0.0, 1.0);
}

/// 一個圈圈落地的結果。
typedef RingLanding = ({Point<double> at, RingTarget? target});

/// 套圈圈：往上滑把圈圈丟出去，滑越快丟越遠、往左右斜就往左右偏。圈圈落在獎品上就套中，換獎品的金幣。
/// 一局 [ringsPerRound] 個圈圈。
///
/// 座標：場地寬 [width]、深 [depth]，上面（y 小）是後排；圈圈從底下中間 [origin] 丟出去。
class RingTossGame {
  /// [bonusRings] 是圈圈袋多給的圈圈；[wobbleScale] 是穩手護腕讓亂偏變小的倍數。
  RingTossGame({Random? random, int bonusRings = 0, this.wobbleScale = 1})
      : _random = random ?? Random(),
        ringsLeft = ringsPerRound + bonusRings,
        totalRings = ringsPerRound + bonusRings {
    var look = _random.nextInt(10);
    void row(RingPrize prize, double y, List<double> xs) {
      for (final x in xs) {
        targets.add(RingTarget(prize, Point(x, y), look++ % 10));
      }
    }

    row(RingPrize.jackpot, 16, [50]);
    row(RingPrize.far, 32, [20, 40, 60, 80]);
    row(RingPrize.middle, 54, [12, 31, 50, 69, 88]);
    row(RingPrize.near, 78, [16, 38, 62, 84]);
  }

  static const width = 100.0;
  static const depth = 120.0;
  static const ringsPerRound = 5;
  static const origin = Point(width / 2, depth - 4);

  /// 圈圈飛多久（秒）。
  static const flight = 0.7;

  /// 最遠丟到哪（y）。
  static const farthest = 6.0;

  /// 落點會亂偏多少（手會抖）。
  static const wobble = 1.2;

  final Random _random;
  final List<RingTarget> targets = [];
  final List<FlyingRing> flying = [];

  /// 沒套中、掉在地上的圈圈。
  final List<Point<double>> missed = [];

  bool started = false;
  int ringsLeft;

  /// 這局總共有幾個圈圈（含裝備和道具多給的）。
  int totalRings;

  final double wobbleScale;

  /// 套中範圍的倍數（大圈圈道具）。
  double toleranceScale = 1;
  int coins = 0;
  bool _ended = false;

  bool get isEnded => _ended;

  List<RingTarget> get won => [
        for (final t in targets)
          if (t.won) t
      ];

  /// 丟一個圈圈：[power] 0～1 是丟多遠，[aim] 是往左右斜多少（每往前 1 單位往右偏幾單位，負的往左）。
  /// 回傳圈圈會落在哪（沒圈圈了回傳 null）。
  Point<double>? toss(double power, double aim) {
    if (_ended || ringsLeft <= 0) return null;
    started = true;
    ringsLeft--;
    final p = power.clamp(0.0, 1.0);
    final y = origin.y - p * (origin.y - farthest);
    final forward = origin.y - y;
    final x = origin.x + aim.clamp(-1.2, 1.2) * forward;
    final to = Point(
      (x + (_random.nextDouble() * 2 - 1) * wobble * wobbleScale).clamp(0.0, width),
      (y + (_random.nextDouble() * 2 - 1) * wobble * wobbleScale).clamp(0.0, depth),
    );
    flying.add(FlyingRing(to));
    return to;
  }

  /// 往 [to] 丟（測試、或已經算好落點時用；不會亂偏）。
  void tossTo(Point<double> to) {
    if (_ended || ringsLeft <= 0) return;
    started = true;
    ringsLeft--;
    flying.add(FlyingRing(to));
  }

  /// 過了 [dt] 秒；回傳這段時間落地的圈圈。
  List<RingLanding> tick(double dt) {
    if (_ended) return const [];
    final landed = <RingLanding>[];
    for (var i = flying.length - 1; i >= 0; i--) {
      final r = flying[i]..t += dt;
      if (r.t < flight) continue;
      flying.removeAt(i);
      landed.add(_land(r.to));
    }
    if (started && ringsLeft == 0 && flying.isEmpty) _ended = true;
    return landed;
  }

  RingLanding _land(Point<double> at) {
    RingTarget? hit;
    var best = double.infinity;
    for (final t in targets) {
      if (t.won) continue;
      final d = t.at.distanceTo(at);
      if (d <= t.prize.tolerance * toleranceScale && d < best) {
        best = d;
        hit = t;
      }
    }
    if (hit == null) {
      missed.add(at);
      return (at: at, target: null);
    }
    hit.won = true;
    coins += hit.prize.coins;
    return (at: at, target: hit);
  }

  /// 開局用道具：多 [extraRings] 個圈圈；[toleranceScale] 讓套中範圍變大（大圈圈）。
  void useItems({int extraRings = 0, double? toleranceScale}) {
    ringsLeft += extraRings;
    totalRings += extraRings;
    if (toleranceScale != null) this.toleranceScale = toleranceScale;
  }

  /// 提早結束（按返回鍵時）。
  void finish() => _ended = true;
}
