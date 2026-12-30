import 'dart:math';

import 'stall_customers.dart';

/// 街上可以停下來看看的地方。
enum StreetSpot { mineLeft, mineRight, cards, cardsRight, fish, champion, coins, balloons, rings, pinball }

/// 某個人逛一趟夜市街：從街頭或街尾走進來，停幾個地方，再走出去。
class StreetVisit {
  const StreetVisit({
    required this.id,
    required this.who,
    required this.lane,
    required this.speed,
    required this.fromLeft,
    required this.toLeft,
    required this.spots,
    required this.turns,
    this.startX,
  });

  final int id;
  final StallCustomer who;

  /// 走第幾條走道（[StreetCrowd.lanes]）。
  final int lane;
  final double speed;
  final bool fromLeft, toLeft;
  final List<StreetSpot> spots;

  /// 每個停留點是第幾次有人去（換台詞用）。
  final List<int> turns;

  /// 一開始就在街上的人從哪裡出現；null 是從街外走進來。
  final double? startX;
  double get laneY => StreetCrowd.lanes[lane];
}

/// 夜市街上有哪些人在逛：會來買雞排的 20 位輪流出現，隨機進來、隨機離開。
class StreetCrowd {
  StreetCrowd(this._random);
  final Random _random;

  /// 街上同時大約幾個人。
  static const size = 7;

  /// 走道（腳踩的位置）：分散開來，才不會整排擠在一起。
  static const lanes = [506.0, 548.0, 514.0, 556.0, 524.0, 540.0, 500.0, 562.0];

  final visits = <StreetVisit>[];

  /// 剛離開的幾位先不要馬上又走進來。
  final _recent = <String>[];
  final _turns = <StreetSpot, int>{};
  int _nextId = 0;
  double _nextAt = 0;

  StreetVisit? of(String image) => visits.where((v) => v.who.image == image).firstOrNull;

  /// 一進夜市街：人已經散在整條街上。
  void fill(double width, {required Set<String> busy, List<StallCustomer> soon = const []}) {
    for (var i = 0; i < size; i++) {
      final x = width * (i + 0.3 + _random.nextDouble() * 0.4) / size;
      _add(busy: busy, soon: i == 1 ? soon : const [], startX: x);
    }
  }

  /// 有人走了就再放一位進來，隔幾秒才來一個。[away] 是去排隊或坐著吃的，不算在街上。
  /// [soon] 是快輪到他來買的，先讓他在街上逛。
  bool refill(double now, {required Set<String> busy, required Set<String> away, List<StallCustomer> soon = const []}) {
    final onStreet = visits.where((v) => !away.contains(v.who.image)).length;
    if (onStreet >= size) {
      _nextAt = now + 1 + _random.nextDouble() * 5;
      return false;
    }
    if (now < _nextAt) return false;
    _nextAt = now + 1.5 + _random.nextDouble() * 5;
    return _add(busy: busy, soon: soon);
  }

  void leave(StreetVisit visit) {
    if (!visits.remove(visit)) return;
    _recent.add(visit.who.image);
    if (_recent.length > 5) _recent.removeAt(0);
  }

  bool _add({required Set<String> busy, List<StallCustomer> soon = const [], double? startX}) {
    bool free(StallCustomer c) => !busy.contains(c.image) && of(c.image) == null;
    final all = [for (final g in StallCustomers.groups) ...g.where(free)];
    if (all.isEmpty) return false;
    final first = soon.where(free).firstOrNull;
    final fresh = all.where((c) => !_recent.contains(c.image)).toList();
    final from = fresh.isEmpty ? all : fresh;
    final who = first ?? from[_random.nextInt(from.length)];

    final used = {for (final v in visits) v.lane};
    final lane = [for (var i = 0; i < lanes.length; i++) i]
        .firstWhere((i) => !used.contains(i), orElse: () => _random.nextInt(lanes.length));
    final fromLeft = _random.nextBool();
    // 有人要去的地方先不去，才不會兩個人疊在同一個位置
    final taken = {for (final v in visits) ...v.spots};
    final open = [
      for (final s in StreetSpot.values)
        if (!taken.contains(s)) s
    ]..shuffle(_random);
    final spots = open.take(1 + _random.nextInt(2)).toList()
      ..sort((a, b) => fromLeft ? a.index - b.index : b.index - a.index);
    // 大多一路逛到底，有些停下來看看就往回走
    final toLeft = spots.isNotEmpty && _random.nextInt(4) == 0 ? fromLeft : !fromLeft;
    visits.add(StreetVisit(
      id: _nextId++,
      who: who,
      lane: lane,
      speed: 28.0 + _random.nextInt(15),
      fromLeft: fromLeft,
      toLeft: toLeft,
      spots: spots,
      turns: [for (final s in spots) _turns.update(s, (n) => n + 1, ifAbsent: () => 0)],
      startX: startX,
    ));
    return true;
  }
}
