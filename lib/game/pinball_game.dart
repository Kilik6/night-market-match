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

/// 台面上正在滾的一顆彈珠。
class PinballBall {
  PinballBall(this.pos, this.velocity);
  Point<double> pos;
  Point<double> velocity;

  /// 射出去多久了（卡住太久就直接算落點）。
  double time = 0;

  /// 在格子裡幾乎不動多久了。
  double still = 0;
}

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

  /// 台面上正在滾的彈珠（可以好幾顆同時在滾）。
  final List<PinballBall> balls = [];

  /// 每顆彈珠的結果（畫格子亮燈、結算用）。
  final List<PinballResult> results = [];

  /// 掉進底下格子、停在裡面的彈珠（會一顆顆堆起來，後面的彈珠會撞到它們）。
  final List<Point<double>> resting = [];

  /// 掉進台面洞裡的彈珠各幾顆（畫在洞裡）。
  final Map<PinballPocket, int> inPocket = {};

  bool get isEnded => _ended;
  bool get rolling => balls.isNotEmpty;

  /// 發射口：彈珠從這裡射上去。
  static const launchAt = Point((laneX + width) / 2, height - ballRadius - 1);

  /// 發射軌道下面還有彈珠擋著（剛射出去、或滾回來的）就先不能射。
  bool get _laneBusy => balls.any((b) => b.pos.x > laneX && b.pos.distanceTo(launchAt) < ballRadius * 4);

  /// 現在可以拉發射桿嗎：還有彈珠、發射口沒被擋住（不用等台面上的彈珠停下來）。
  bool get canLaunch => !_ended && ballsLeft > 0 && !_laneBusy;

  /// 發射彈珠：[power] 0～1 是發射桿拉多少。不能發射或拉太小回傳 false。
  bool launch(double power) {
    if (!canLaunch || power < minPower) return false;
    started = true;
    ballsLeft--;
    final p = power.clamp(0.0, 1.0);
    // 一點點亂數：同樣的力道每次落點都不太一樣
    balls.add(PinballBall(
        launchAt, Point(0, -(minSpeed + (maxSpeed - minSpeed) * p) * (1 + (_random.nextDouble() - 0.5) * 0.006))));
    return true;
  }

  /// 直接在 [at] 放一顆往 [velocity] 滾的彈珠（測試用，不扣彈珠）。
  PinballBall drop(Point<double> at, Point<double> velocity) {
    started = true;
    final b = PinballBall(at, velocity);
    balls.add(b);
    return b;
  }

  /// 過了 [dt] 秒；回傳這段時間落定的彈珠。
  List<PinballResult> tick(double dt) {
    if (_ended || balls.isEmpty) return const [];
    final out = <PinballResult>[];
    var left = dt;
    while (left > 0 && balls.isNotEmpty) {
      final step = min(left, 1 / 240);
      left -= step;
      for (final b in [...balls]) {
        final r = _step(b, step);
        if (r != null) out.add(r);
      }
      _collideBalls();
    }
    return out;
  }

  /// 滾動中的彈珠互相碰撞：推開、沿著連線交換速度（有點損耗）。
  void _collideBalls() {
    const r2 = ballRadius * 2;
    for (var i = 0; i < balls.length; i++) {
      for (var j = i + 1; j < balls.length; j++) {
        final a = balls[i], b = balls[j];
        final d = a.pos.distanceTo(b.pos);
        if (d >= r2 || d == 0) continue;
        final n = Point((b.pos.x - a.pos.x) / d, (b.pos.y - a.pos.y) / d);
        final push = (r2 - d) / 2;
        a.pos = Point(a.pos.x - n.x * push, a.pos.y - n.y * push);
        b.pos = Point(b.pos.x + n.x * push, b.pos.y + n.y * push);
        final rel = (a.velocity.x - b.velocity.x) * n.x + (a.velocity.y - b.velocity.y) * n.y;
        if (rel <= 0) continue; // 已經在分開
        final k = rel * (1 + 0.6) / 2;
        a.velocity = Point(a.velocity.x - k * n.x, a.velocity.y - k * n.y);
        b.velocity = Point(b.velocity.x + k * n.x, b.velocity.y + k * n.y);
      }
    }
  }

  PinballResult? _step(PinballBall ball, double dt) {
    ball.time += dt;
    var p = ball.pos;
    final velocity = ball.velocity;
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
      final inLane = ball.pos.x > laneX;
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
    ball.pos = p;
    ball.velocity = v;

    // 掉進洞
    if (p.x < laneX) {
      for (final k in pockets) {
        if (p.distanceTo(k.at) < pocketRadius(k)) {
          inPocket[k] = (inPocket[k] ?? 0) + 1;
          return _settle(ball, points: k.points, pocket: k);
        }
      }
    }
    // 滾回發射軌道最下面：力氣不夠，彈珠還你
    if (p.x > laneX && p.y >= height - r - 0.5) {
      ballsLeft++;
      return _settle(ball, points: 0, returned: true);
    }
    // 掉進底下的格子：等它在格子裡停穩（落到底板或疊在別的彈珠上）才算分，彈珠留在格子裡
    if (p.y > slotTop) {
      final speed = sqrt(v.x * v.x + v.y * v.y);
      ball.still = speed < 14 ? ball.still + dt : 0;
      if (ball.still > 0.12) return _settleInSlot(ball, p);
    }
    if (ball.time > maxBallSeconds) return _settleInSlot(ball, Point(min(p.x, laneX - r), p.y));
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

  PinballResult _settleInSlot(PinballBall ball, Point<double> p) {
    final slot = _slotOf(p.x);
    resting.add(p);
    return _settle(ball, points: slotPoints[slot], slot: slot);
  }

  PinballResult _settle(PinballBall ball,
      {required int points, PinballPocket? pocket, int? slot, bool returned = false}) {
    balls.remove(ball);
    score += points;
    final r = (points: points, pocket: pocket, slot: slot, returned: returned, at: ball.pos);
    results.add(r);
    // 最後一顆射出去、台面上的都停了才結束
    if (ballsLeft == 0 && balls.isEmpty) _ended = true;
    return r;
  }

  /// 提早結束（按返回鍵時）。
  void finish() {
    balls.clear();
    _ended = true;
  }
}
