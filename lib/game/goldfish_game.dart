import 'dart:math';
import 'items.dart';

/// 金魚的種類：[coins] 是撈到換的金幣，[weight] 是撈起來時紙網會耗掉多少（1 是全新的紙），
/// [dart] 是受驚時衝多快，[size] 是身體半長（水盆寬 100）。
enum FishKind {
  red(coins: 4, weight: 0.10, swim: 10, dart: 56, size: 5.2),
  calico(coins: 7, weight: 0.17, swim: 13, dart: 62, size: 5.8),
  black(coins: 12, weight: 0.30, swim: 7, dart: 50, size: 7.0),
  gold(coins: 40, weight: 0.36, swim: 20, dart: 80, size: 6.2);

  const FishKind(
      {required this.coins, required this.weight, required this.swim, required this.dart, required this.size});

  final int coins;
  final double weight;
  final double swim;
  final double dart;
  final double size;
}

/// 水盆裡的一隻金魚。
class Goldfish {
  Goldfish(this.id, this.kind, this.at, this.heading, this.phase);

  final int id;
  final FishKind kind;
  Point<double> at;

  /// 游的方向（弧度）。
  double heading;

  /// 尾巴擺動的相位。
  double phase;

  /// 想轉去的方向，過一陣子換一次。
  double goal = 0;
  double untilTurn = 0;

  /// 受驚衝刺還剩幾秒。
  double scared = 0;

  double get speed => scared > 0 ? kind.dart : kind.swim;
}

/// 撈起來的結果。
class ScoopResult {
  const ScoopResult({this.caught = const [], this.bonus = 0, this.tore = false});

  final List<Goldfish> caught;

  /// 一次撈到兩隻以上的加碼金幣。
  final int bonus;

  /// 紙網這次破了。
  final bool tore;

  int get coins => caught.fold(bonus, (sum, f) => sum + f.kind.coins);
}

/// 撈金魚的規則，跟畫面無關。座標：水盆寬固定 100，高 [height] 依畫面比例。
///
/// 按住是把紙網放進水裡，放開是撈起來。紙泡在水裡會變薄，移動得越多薄得越快；
/// 撈起來時依魚的重量再耗一些，撐不住就破，魚也跑掉。
class GoldfishGame {
  GoldfishGame({required this.random, this.height = 130}) {
    _fill();
  }

  static const width = 100.0;
  static const netCount = 3;
  static const roundSeconds = 60.0;

  /// 紙網的半徑。魚的中心在裡面就撈得到。
  static const netRadius = 11.0;

  /// 紙網入水後要過這麼久才撈得到東西，所以不能對著魚一直快點。
  static const settleSeconds = 0.3;

  /// 泡在水裡每秒耗掉的紙。
  static const soakPerSecond = 0.06;

  /// 在水裡每移動 1 單位耗掉的紙。
  static const dragPerUnit = 0.0022;

  /// 撈起來什麼都沒有也會耗一點。
  static const emptyLift = 0.04;

  /// 紙網移動快過這個速度（單位／秒）附近的魚就會嚇跑。
  static const calmSpeed = 32.0;
  static const _scareRadius = 26.0;
  static const _splashRadius = 15.0;

  /// 厚紙網：紙的耗損乘上這個數字。
  static const thickWear = 0.6;

  static const multiBonus = 3;
  static const _goldChance = 0.07;

  final Random random;
  double height;

  final List<Goldfish> fish = [];
  final List<Goldfish> caught = [];
  int _nextId = 0;
  final List<double> _respawn = [];

  /// 第一次放下紙網才開始倒數。
  bool started = false;
  double timeLeft = roundSeconds;

  /// 這一局總共有幾支紙網（用了備用紙網會多 1 支）。
  int netTotal = netCount;

  /// 還沒破的紙網（含手上這支）。
  int netsLeft = netCount;

  /// 紙的耗損倍率，厚紙網比較小。
  double wear = 1;

  /// 這一局用的道具。
  FishItem? item;

  /// 用道具（開局時）：備用紙網多 1 支，厚紙網比較耐用。一局只能用一個。
  void useItem(FishItem it) {
    if (item != null || isEnded) return;
    item = it;
    switch (it) {
      case FishItem.spareNet:
        netTotal++;
        netsLeft++;
      case FishItem.thickNet:
        wear = thickWear;
    }
  }

  /// 手上這支紙還剩多少，1 是全新、0 是破了。
  double paper = 1;
  Point<double>? net;
  double _inWater = 0;
  double _moved = 0;

  /// 紙網最近的移動速度（單位／秒）。
  double netSpeed = 0;

  int coins = 0;
  bool isEnded = false;

  bool get netInWater => net != null;
  bool get netReady => _inWater >= settleSeconds;

  /// 水盆裡要有幾隻：越高的水盆越多，疏密才一樣。
  int get fishCount => (height / 14).round().clamp(7, 14);

  void _fill() {
    while (fish.length < fishCount) {
      fish.add(_newFish(anywhere: true));
    }
  }

  /// 水盆的高度變了（第一次排版、轉向），魚的位置跟著縮放。
  void resize(double to) {
    if (to <= 0 || (to - height).abs() < 0.01) return;
    for (final f in fish) {
      f.at = Point(f.at.x, f.at.y * to / height);
    }
    height = to;
    if (!started) _fill();
  }

  Goldfish _newFish({bool anywhere = false}) {
    final kind = !anywhere && random.nextDouble() < _goldChance && !fish.any((f) => f.kind == FishKind.gold)
        ? FishKind.gold
        : switch (random.nextDouble()) { < 0.58 => FishKind.red, < 0.84 => FishKind.calico, _ => FishKind.black };
    final Point<double> at;
    if (anywhere) {
      at = Point(12 + random.nextDouble() * (width - 24), 12 + random.nextDouble() * (height - 24));
    } else {
      // 從左右兩邊游進來
      at = Point(random.nextBool() ? -8 : width + 8, 12 + random.nextDouble() * (height - 24));
    }
    final heading = anywhere ? random.nextDouble() * 2 * pi : (at.x < 0 ? 0.0 : pi);
    return Goldfish(_nextId++, kind, at, heading, random.nextDouble() * 2 * pi)
      ..goal = heading
      ..untilTurn = 1 + random.nextDouble() * 2;
  }

  Point<double> _clampNet(Point<double> p) =>
      Point(p.x.clamp(netRadius * 0.6, width - netRadius * 0.6), p.y.clamp(netRadius * 0.6, height - netRadius * 0.6));

  /// 放下紙網。水花會嚇到正下方的魚。
  void dip(Point<double> at) {
    if (isEnded || netsLeft == 0 || net != null) return;
    started = true;
    net = _clampNet(at);
    _inWater = 0;
    _moved = 0;
    netSpeed = 0;
    _scare(_splashRadius);
  }

  void moveTo(Point<double> at) {
    final from = net;
    if (from == null) return;
    final to = _clampNet(at);
    _moved += from.distanceTo(to);
    net = to;
  }

  void _scare(double radius) {
    final n = net!;
    for (final f in fish) {
      if (f.at.distanceTo(n) > radius) continue;
      f
        ..scared = 0.5
        ..goal = atan2(f.at.y - n.y, f.at.x - n.x)
        ..heading = atan2(f.at.y - n.y, f.at.x - n.x)
        ..untilTurn = 0.8;
    }
  }

  /// 時間前進 [dt] 秒。回傳 true 表示紙網在水裡泡破了。
  bool tick(double dt) {
    if (isEnded) return false;
    for (final f in fish) {
      _swim(f, dt);
    }
    for (var i = _respawn.length - 1; i >= 0; i--) {
      _respawn[i] -= dt;
      if (_respawn[i] <= 0) {
        _respawn.removeAt(i);
        fish.add(_newFish());
      }
    }
    var tore = false;
    if (net != null) {
      _inWater += dt;
      // 平滑一點，手指抖一下不算快
      netSpeed += (_moved / dt - netSpeed) * min(1, dt * 12);
      paper -= (soakPerSecond * dt + dragPerUnit * _moved) * wear;
      _moved = 0;
      if (netSpeed > calmSpeed) _scare(_scareRadius);
      if (paper <= 0) {
        _tear();
        tore = true;
      }
    }
    if (started) {
      timeLeft = max(0, timeLeft - dt);
      if (timeLeft == 0) _end();
    }
    return tore;
  }

  void _swim(Goldfish f, double dt) {
    f.phase += dt * (f.scared > 0 ? 26 : 7);
    f.scared = max(0, f.scared - dt);
    f.untilTurn -= dt;
    if (f.untilTurn <= 0) {
      f.goal = f.heading + (random.nextDouble() - 0.5) * 2.4;
      f.untilTurn = 1.2 + random.nextDouble() * 2.6;
    }
    // 快碰到盆邊就轉回中間
    const edge = 11.0;
    if (f.at.x < edge || f.at.x > width - edge || f.at.y < edge || f.at.y > height - edge) {
      f.goal = atan2(height / 2 - f.at.y, width / 2 - f.at.x);
    }
    var diff = (f.goal - f.heading) % (2 * pi);
    if (diff > pi) diff -= 2 * pi;
    final turn = (f.scared > 0 ? 7.0 : 2.2) * dt;
    f.heading += diff.clamp(-turn, turn);
    final x = f.at.x + cos(f.heading) * f.speed * dt;
    final y = f.at.y + sin(f.heading) * f.speed * dt;
    // 受驚也不會衝出盆外；剛游進來的可以還在外面
    f.at = Point(
      f.at.x < 4 || f.at.x > width - 4 ? x : x.clamp(4, width - 4),
      y.clamp(4, height - 4),
    );
  }

  /// 撈起來。先撈輕的，紙撐不住就破，剩下的魚跑掉。
  ScoopResult lift() {
    final n = net;
    if (n == null) return const ScoopResult();
    final ready = netReady;
    net = null;
    if (!ready) {
      paper -= emptyLift * wear;
      final tore = paper <= 0;
      if (tore) _tear();
      return ScoopResult(tore: tore);
    }
    final inside = [
      for (final f in fish)
        if (f.at.distanceTo(n) <= netRadius) f
    ]..sort((a, b) => a.kind.weight.compareTo(b.kind.weight));
    if (inside.isEmpty) paper -= emptyLift * wear;
    final got = <Goldfish>[];
    for (final f in inside) {
      paper -= f.kind.weight * wear;
      if (paper <= 0) break;
      got.add(f);
    }
    final bonus = got.length > 1 ? (got.length - 1) * multiBonus : 0;
    for (final f in got) {
      fish.remove(f);
      _respawn.add(0.8 + random.nextDouble());
    }
    caught.addAll(got);
    final tore = paper <= 0;
    final result = ScoopResult(caught: got, bonus: bonus, tore: tore);
    coins += result.coins;
    if (tore) _tear();
    return result;
  }

  void _tear() {
    net = null;
    netsLeft--;
    paper = netsLeft > 0 ? 1 : 0;
    if (netsLeft == 0) _end();
  }

  void _end() {
    net = null;
    isEnded = true;
  }

  /// 玩到一半離開：照目前撈到的結算。
  void finish() => _end();
}
