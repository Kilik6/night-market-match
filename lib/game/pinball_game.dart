import 'dart:math';

/// 台灣古早彈珠台：往下拉發射桿再放開，彈珠從右邊的軌道射上去、沿著上面的弧往左滾，
/// 掉下來一路撞釘子，落進洞或底下的格子就得分（分數就是金幣）。一局 [PinballGame.ballsPerRound] 顆彈珠。
///
/// 座標：台面寬 [PinballGame.width]、高 [PinballGame.height]，左上角是 (0, 0)，y 往下。
/// 右邊 x > [PinballGame.laneX] 是發射軌道。

/// 台面上的洞：彈珠中心掉進 [radius] 以內就被吃進去，得 [points] 分。
class PinballPocket {
  const PinballPocket(this.at, this.points, {this.radius = 3.2});
  final Point<double> at;
  final int points;
  final double radius;
}

/// 一顆彈珠跑完的結果：[points] 得幾分；[pocket] 掉進哪個洞，沒有就是落在第 [slot] 格（從左算）。
/// [returned] 是力氣太小、滾回發射軌道（不扣彈珠）。
typedef PinballResult = ({int points, PinballPocket? pocket, int? slot, bool returned, Point<double> at});

class PinballGame {
  /// [bonusBalls] 是彈珠袋多給的彈珠；[pocketScale] 是磁鐵洞口讓洞變大的倍數。
  PinballGame({Random? random, int bonusBalls = 0, this.pocketScale = 1})
      : _random = random ?? Random(),
        ballsLeft = ballsPerRound + bonusBalls,
        totalBalls = ballsPerRound + bonusBalls;

  static const width = 100.0;
  static const height = 160.0;
  static const ballsPerRound = 10;
  static const ballRadius = 2.2;
  static const pinRadius = 1.1;

  /// 發射軌道左邊的隔板（x），從 [laneTop] 往下到底。
  static const laneX = 91.0;
  static const laneTop = 56.0;

  /// 上面的弧：圓心、半徑（y 小於圓心時，彈珠被擋在圓裡面）。
  static const arcCenter = Point(width / 2, 50.0);
  static const arcRadius = width / 2;

  static const gravity = 200.0;

  /// 發射桿拉一點點、拉滿時的初速；拉太小（< [minPower]）不發射。
  static const minSpeed = 216.0;
  static const maxSpeed = 266.0;
  static const minPower = 0.12;

  /// 底下的格子：隔板的 x 和每一格的分數。
  static const slotTop = 138.0;
  static const slotEdges = [0.0, 13.0, 26.0, 39.0, 52.0, 65.0, 78.0, laneX];
  static const slotPoints = [3, 2, 4, 9, 4, 2, 3];

  static const pockets = [
    PinballPocket(Point(22, 84), 15, radius: 2.0),
    PinballPocket(Point(68, 84), 15, radius: 2.0),
    PinballPocket(Point(45, 108), 30, radius: 1.7),
  ];

  /// 一顆彈珠最多跑幾秒（卡住就直接算落在最近的格子）。
  static const maxBallSeconds = 14.0;

  /// 釘子：交錯排，避開洞口和發射軌道。
  static final List<Point<double>> pins = () {
    final out = <Point<double>>[];
    for (var r = 0; r < 7; r++) {
      final y = 66.0 + r * 10;
      for (var x = r.isEven ? 6.0 : 11.0; x < laneX - 6; x += 10) {
        final p = Point(x, y);
        if (pockets.any((k) => k.at.distanceTo(p) < k.radius + 3.6)) continue;
        out.add(p);
      }
    }
    return out;
  }();

  final Random _random;

  bool started = false;
  int ballsLeft;

  /// 這局總共有幾顆彈珠（含裝備和道具多給的；滾回軌道還你的不算）。
  int totalBalls;

  /// 台面上的洞變大幾倍（磁鐵洞口、大洞口道具）。
  double pocketScale;

  /// [k] 這個洞現在吃進彈珠的半徑。
  double pocketRadius(PinballPocket k) => k.radius * pocketScale;

  /// 開局用道具：多 [extraBalls] 顆彈珠；[pocketScale] 再乘上去讓洞變大（大洞口）。
  void useItems({int extraBalls = 0, double pocketScale = 1}) {
    ballsLeft += extraBalls;
    totalBalls += extraBalls;
    this.pocketScale *= pocketScale;
  }
  int score = 0;
  bool _ended = false;

  /// 跑道上的彈珠（null 是還沒發射）。
  Point<double>? ball;
  Point<double> velocity = const Point(0, 0);
  double _ballTime = 0;

  /// 每顆彈珠的結果（畫格子亮燈、結算用）。
  final List<PinballResult> results = [];

  /// 掉進底下格子、停在裡面的彈珠（會一顆顆堆起來，後面的彈珠會撞到它們）。
  final List<Point<double>> resting = [];

  /// 掉進台面洞裡的彈珠各幾顆（畫在洞裡）。
  final Map<PinballPocket, int> inPocket = {};

  /// 彈珠在格子裡幾乎不動多久了。
  double _still = 0;

  bool get isEnded => _ended;
  bool get rolling => ball != null;

  /// 發射彈珠：[power] 0～1 是發射桿拉多少。正在滾、沒彈珠或拉太小回傳 false。
  bool launch(double power) {
    if (_ended || ball != null || ballsLeft <= 0 || power < minPower) return false;
    started = true;
    ballsLeft--;
    final p = power.clamp(0.0, 1.0);
    ball = const Point((laneX + width) / 2, height - ballRadius - 1);
    // 一點點亂數：同樣的力道每次落點都不太一樣
    velocity = Point(0, -(minSpeed + (maxSpeed - minSpeed) * p) * (1 + (_random.nextDouble() - 0.5) * 0.006));
    _ballTime = 0;
    _still = 0;
    return true;
  }

  /// 過了 [dt] 秒；彈珠落定就回傳結果。
  PinballResult? tick(double dt) {
    if (_ended || ball == null) return null;
    var left = dt;
    while (left > 0) {
      final step = min(left, 1 / 240);
      left -= step;
      final r = _step(step);
      if (r != null) return r;
    }
    return null;
  }

  PinballResult? _step(double dt) {
    _ballTime += dt;
    var p = ball!;
    var v = Point(velocity.x, velocity.y + gravity * dt);
    p = Point(p.x + v.x * dt, p.y + v.y * dt);
    const r = ballRadius;

    // 上面的弧
    if (p.y < arcCenter.y) {
      final d = p.distanceTo(arcCenter);
      if (d > arcRadius - r) {
        final n = Point((p.x - arcCenter.x) / d, (p.y - arcCenter.y) / d);
        p = Point(arcCenter.x + n.x * (arcRadius - r), arcCenter.y + n.y * (arcRadius - r));
        // 彈珠在圓裡面，牆面朝內的法線是 -n：往外的速度被擋掉，沿著弧的速度留著（順著弧滾過去）
        v = _bounce(v, Point(-n.x, -n.y), 0.25);
      }
    }
    // 左右牆
    if (p.x < r) {
      p = Point(r, p.y);
      v = Point(-v.x * 0.5, v.y);
    }
    if (p.x > width - r) {
      p = Point(width - r, p.y);
      v = Point(-v.x * 0.5, v.y);
    }
    // 發射軌道的隔板
    if (p.y > laneTop - r) {
      final inLane = ball!.x > laneX;
      if (inLane && p.x < laneX + r) {
        p = Point(laneX + r, p.y);
        v = Point(v.x.abs() * 0.4, v.y);
      } else if (!inLane && p.x > laneX - r) {
        p = Point(laneX - r, p.y);
        v = Point(-v.x.abs() * 0.4, v.y);
      }
    }
    // 釘子
    for (final pin in pins) {
      final d = p.distanceTo(pin);
      if (d < r + pinRadius && d > 0) {
        final n = Point((p.x - pin.x) / d, (p.y - pin.y) / d);
        p = Point(pin.x + n.x * (r + pinRadius), pin.y + n.y * (r + pinRadius));
        v = _bounce(v, n, 0.5);
        // 正好停在釘子頂上時輕輕推一下，不會卡住
        if (v.x.abs() < 4) v = Point(v.x + (_random.nextBool() ? 6 : -6), v.y);
      }
    }
    // 底下格子的隔板（上端是圓頭）
    for (final x in slotEdges.skip(1).take(slotEdges.length - 2)) {
      if (p.y > slotTop) {
        if ((p.x - x).abs() < r + 0.6) {
          p = Point(p.x < x ? x - r - 0.6 : x + r + 0.6, p.y);
          v = Point(-v.x * 0.3, v.y);
        }
      } else {
        final cap = Point(x, slotTop);
        final d = p.distanceTo(cap);
        if (d < r + 0.8 && d > 0) {
          final n = Point((p.x - cap.x) / d, (p.y - cap.y) / d);
          p = Point(cap.x + n.x * (r + 0.8), cap.y + n.y * (r + 0.8));
          v = _bounce(v, n, 0.4);
          if (v.x.abs() < 4) v = Point(v.x + (_random.nextBool() ? 6 : -6), v.y);
        }
      }
    }
    // 格子裡已經停住的彈珠：當成圓釘子，撞到就疊在上面
    for (final q in resting) {
      final d = p.distanceTo(q);
      if (d < r * 2 && d > 0) {
        final n = Point((p.x - q.x) / d, (p.y - q.y) / d);
        p = Point(q.x + n.x * r * 2, q.y + n.y * r * 2);
        v = _bounce(v, n, 0.15);
        // 正好疊在正上方時往旁邊滑一點，才會排成兩顆一排
        if (n.y < -0.97 && v.x.abs() < 3) v = Point(v.x + (_random.nextBool() ? 4 : -4), v.y);
      }
    }
    // 格子的底板（發射軌道下面另外算：滾回去還你）
    if (p.x < laneX && p.y > height - r) {
      p = Point(p.x, height - r);
      v = Point(v.x * 0.6, -v.y.abs() * 0.15);
    }
    ball = p;
    velocity = v;

    // 掉進洞
    if (p.x < laneX) {
      for (final k in pockets) {
        if (p.distanceTo(k.at) < pocketRadius(k)) {
          inPocket[k] = (inPocket[k] ?? 0) + 1;
          return _settle(points: k.points, pocket: k);
        }
      }
    }
    // 滾回發射軌道最下面：力氣不夠，彈珠還你
    if (p.x > laneX && p.y >= height - r - 0.5) {
      ballsLeft++;
      return _settle(points: 0, returned: true);
    }
    // 掉進底下的格子：等它在格子裡停穩（落到底板或疊在別的彈珠上）才算分，彈珠留在格子裡
    if (p.y > slotTop) {
      final speed = sqrt(v.x * v.x + v.y * v.y);
      _still = speed < 14 ? _still + dt : 0;
      if (_still > 0.12) return _settleInSlot(p);
    }
    if (_ballTime > maxBallSeconds) return _settleInSlot(Point(min(p.x, laneX - r), p.y));
    return null;
  }

  static int _slotOf(double x) {
    for (var i = slotEdges.length - 2; i >= 0; i--) {
      if (x >= slotEdges[i]) return i;
    }
    return 0;
  }

  /// 撞到法線 [n] 的面：法線方向反彈（乘 [e]），切線方向留著。
  static Point<double> _bounce(Point<double> v, Point<double> n, double e) {
    final dot = v.x * n.x + v.y * n.y;
    if (dot >= 0) return v; // 已經在離開了
    return Point(v.x - (1 + e) * dot * n.x, v.y - (1 + e) * dot * n.y);
  }

  PinballResult _settleInSlot(Point<double> p) {
    final slot = _slotOf(p.x);
    resting.add(p);
    return _settle(points: slotPoints[slot], slot: slot);
  }

  PinballResult _settle({required int points, PinballPocket? pocket, int? slot, bool returned = false}) {
    final at = ball!;
    ball = null;
    velocity = const Point(0, 0);
    score += points;
    final r = (points: points, pocket: pocket, slot: slot, returned: returned, at: at);
    results.add(r);
    if (ballsLeft == 0) _ended = true;
    return r;
  }

  /// 提早結束（按返回鍵時）。
  void finish() {
    ball = null;
    _ended = true;
  }
}
