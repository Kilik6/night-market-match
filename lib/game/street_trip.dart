import 'dart:math';
import 'dart:ui';

/// 某一刻走到哪裡、什麼樣子。
typedef TripStep = ({Offset at, bool facingLeft, bool walking, bool noticing, bool done});

/// 客人在夜市街上走的一段路（插畫座標，腳踩的位置）：
/// 逛街的人沿著走道走 → 看到攤位停一下 → 走上前；或吃完離開攤位，走回走道上繼續逛。
/// 從頭到尾都是用走的，不淡入淡出。
class StreetTrip {
  StreetTrip._(this.start, this.laneY, this.laneScale, {this.drift = 0});

  /// 從 [from]（正在逛街的位置）走到攤位前的 [to]。[within] 是走道那段最多走幾秒，太遠就走快一點。
  factory StreetTrip.toStall({
    required double start,
    required Offset from,
    required Offset to,
    required double laneY,
    double laneScale = 1,
    double within = 7,
  }) {
    final trip = StreetTrip._(start, laneY, laneScale);
    final dir = to.dx >= from.dx ? 1.0 : -1.0;
    final dist = (to.dx - from.dx).abs();
    final pace = max(speed, dist / within);
    var here = from;
    void go(Offset next, double pace) {
      trip._add(here, next, (next - here).distance / pace);
      here = next;
    }

    if (dist > _turn) {
      // 人在別的攤位前面：先走回走道上
      if ((from.dy - laneY).abs() > 2) go(Offset(from.dx + dir * min(40, dist - _turn), laneY), pace);
      go(Offset(to.dx - dir * _turn, laneY), pace);
    }
    trip._add(here, here, noticeSeconds, facingLeft: dir < 0, noticing: true);
    if (to.dy < counterY) go(Offset(to.dx, counterY), speed);
    go(to, speed);
    return trip;
  }

  /// 離開攤位前的 [from]：有 [to] 就走回那裡（原本散步到一半的地方），沒有就往左或往右一直走出畫面。
  factory StreetTrip.leave({
    required double start,
    required Offset from,
    required double laneY,
    double laneScale = 1,
    Offset? to,
    bool toLeft = false,
  }) {
    final dir = to == null ? (toLeft ? -1.0 : 1.0) : (to.dx >= from.dx ? 1.0 : -1.0);
    final trip = StreetTrip._(start, laneY, laneScale, drift: to == null ? dir * speed : 0);
    var here = from;
    void go(Offset next) {
      trip._add(here, next, (next - here).distance / speed);
      here = next;
    }

    if (from.dy < counterY) go(Offset(from.dx, counterY));
    if (to == null) {
      if (here.dy != laneY) go(Offset(here.dx + dir * _turn, laneY));
    } else {
      if ((to.dx - here.dx).abs() > _turn * 2) {
        if (here.dy != laneY) go(Offset(here.dx + dir * _turn, laneY));
        if (to.dy != laneY) go(Offset(to.dx - dir * 40, laneY));
      }
      go(to);
    }
    // 已經站在走道上、又是直接走出畫面：一段路都不用走，補一段原地的，at() 才有終點可以接著往外走
    if (trip._legs.isEmpty) trip._add(from, from, 0, facingLeft: dir < 0);
    return trip;
  }

  /// 直接走過去（隊伍往前補）。
  factory StreetTrip.straight({required double start, required Offset from, required Offset to}) =>
      StreetTrip._(start, counterY + 1, counterScale).._add(from, to, (to - from).distance / speed);

  /// 櫃台前腳踩的位置；站在那裡離得比較遠，人小一點。
  static const counterY = 418.0;
  static const counterScale = 0.85;

  /// 逛街的速度（每秒，以圖寬 1728 計）。
  static const speed = 48.0;

  /// 看到攤位停下來多久。
  static const noticeSeconds = 1.1;

  /// 離攤位多遠時轉進去。
  static const _turn = 60.0;

  final double start;

  /// 走道上腳踩的位置、在那裡的大小。
  final double laneY;
  final double laneScale;

  /// 走完以後還繼續往前走的速度（0 是停在終點）。
  final double drift;
  final _legs = <({Offset from, Offset to, double seconds, bool left, bool noticing})>[];

  void _add(Offset from, Offset to, double seconds, {bool? facingLeft, bool noticing = false}) {
    final left = facingLeft ?? (to.dx == from.dx ? (_legs.isEmpty ? drift < 0 : _legs.last.left) : to.dx < from.dx);
    _legs.add((from: from, to: to, seconds: seconds, left: left, noticing: noticing));
  }

  double get seconds => _legs.fold(0.0, (t, l) => t + l.seconds);

  TripStep at(double now) {
    var t = max(0.0, now - start);
    for (final l in _legs) {
      if (t < l.seconds) {
        return (
          at: Offset.lerp(l.from, l.to, t / l.seconds)!,
          facingLeft: l.left,
          walking: l.from != l.to,
          noticing: l.noticing,
          done: false
        );
      }
      t -= l.seconds;
    }
    final end = _legs.last;
    return (
      at: end.to + Offset(drift * t, 0),
      facingLeft: drift == 0 ? end.left : drift < 0,
      walking: drift != 0,
      noticing: false,
      done: true
    );
  }

  /// 腳在 [y] 時的大小：走道上是 [laneScale]，越靠近櫃台越小。
  /// [atCounter]：櫃台前再縮多少（多層樓的店面畫得比較小，客人跟著縮，才不會人大店小）。
  double scaleAt(double y, {double atCounter = 1}) =>
      counterScale * atCounter +
      (laneScale - counterScale * atCounter) * ((y - counterY) / (laneY - counterY)).clamp(0.0, 1.0);
}
