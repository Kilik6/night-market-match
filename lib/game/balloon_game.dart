import 'dart:math';

/// 道具的數值（跟 [BalloonItem] 一致；放這裡是為了遊戲規則不用依賴 l10n）。
abstract final class BalloonItemRules {
  static const scopeHitScale = 1.3;
}

/// 氣球的種類：[coins] 是射破換的金幣。
enum BalloonKind {
  red(3),
  blue(3),
  green(3),
  purple(4),

  /// 金氣球：只在最快那排，出現 [BalloonGame.goldSeconds] 秒就飛走。
  gold(12),

  /// 粉紅星星：多一支飛鏢。
  star(3),

  /// 黑氣球：別射，射到扣 [BalloonGame.bombPenalty] 金幣、連擊歸零。
  bomb(0),

  /// 冰凍：整面牆停住 [BalloonGame.freezeSeconds] 秒。
  freeze(3),

  /// 煙火：左右兩顆一起炸破（黑氣球、墨汁不會被炸到）。
  firework(3),

  /// ×2：接下來 [BalloonGame.doubleDarts] 支飛鏢金幣兩倍。
  double2(3),

  /// 磁鐵：下一支飛鏢自動吸到最近的氣球。
  magnet(3),

  /// 大氣球：比較大顆，要射兩下才破。
  big(10),

  /// 迷你氣球：只有一半大，還會左右抖。
  mini(8),

  /// 變色氣球：每秒換一個顏色，剛好是金色時射破拿 [BalloonGame.chameleonGold]。
  chameleon(3),

  /// 墨汁：射破噴墨，畫面一塊被遮住 [BalloonGame.inkSeconds] 秒（不扣金幣，連擊歸零）。
  ink(0);

  const BalloonKind(this.coins);
  final int coins;

  /// 有特別作用的（不是普通的紅藍綠紫）。
  bool get rare => index >= gold.index;

  /// 射到會吃虧的。
  bool get trap => this == bomb || this == ink;
}

/// 牆上的一顆氣球（在第 [row] 排的第 [slot] 格）。
class Balloon {
  Balloon(this.row, this.slot, this.kind);

  final int row;
  final int slot;
  BalloonKind kind;

  /// 射破了，還要幾秒才補上新的。
  double popped = 0;

  /// 這顆（目前的種類）出現多久了：金氣球出現 [BalloonGame.goldSeconds] 秒就飛走。
  double age = 0;

  /// 飛走中還剩幾秒（> 0 時往上飄走、射不到）。
  double flyAway = 0;

  /// 大氣球還要射幾下才破。
  int hp = 1;

  /// 繞了幾圈：每次整顆飄出框、從另一邊進來時重新抽顏色（不然沒被射的氣球整局都同一色，金、粉紅越射越少）。
  int lap = 0;

  bool get alive => popped <= 0 && flyAway <= 0;
}

/// 飛出去的飛鏢：從底下中間飛到 [to]，[t] 是飛了幾秒。
class Dart {
  Dart(this.to, this.flight);

  final Point<double> to;
  final double flight;
  double t = 0;

  double get progress => (t / flight).clamp(0.0, 1.0);
}

/// 一支飛鏢的結果。[kind] 是射中當下的樣子（變色氣球當時的顏色）；[chain] 是煙火一起炸破的；
/// [cracked] 是大氣球只射裂、還沒破；[doubled] 是這支有吃到 ×2。
typedef DartHit = ({
  Point<double> at,
  Balloon? balloon,
  BalloonKind? kind,
  int coins,
  bool extraDart,
  List<Balloon> chain,
  bool cracked,
  bool doubled,
});

/// 射氣球：牆上一排排氣球左右飄，點哪裡飛鏢就射到哪裡。一局 [dartsPerRound] 支飛鏢、[roundSeconds] 秒。
/// 連續射中三支以上，每支多 [comboBonus] 枚金幣；射破星星氣球多一支飛鏢。
/// 黑氣球別射（扣 [bombPenalty]、連擊歸零）；金氣球 [goldSeconds] 秒就飛走；每射破 [hitsPerSpeedUp] 顆整面牆變快。
/// 還有冰凍、煙火、×2、磁鐵、大、迷你、變色、墨汁氣球（見 [BalloonKind]）。
///
/// 座標：牆寬 [width]、高 [height]，左上角是 (0, 0)；飛鏢從底下中間 [launch] 射出去。
class BalloonGame {
  /// [bonusDarts] 是鏢袋多給的飛鏢；[flightScale] 是輕量飛鏢讓飛行時間變短的倍數。
  BalloonGame({Random? random, this.bonusDarts = 0, this.flightScale = 1.0})
      : _random = random ?? Random(),
        dartsLeft = dartsPerRound + bonusDarts {
    for (var r = 0; r < rows; r++) {
      for (var s = 0; s < perRow; s++) {
        final b = Balloon(r, s, _pickKind(r));
        if (b.kind == BalloonKind.big) b.hp = 2;
        balloons.add(b);
      }
    }
  }

  static const width = 100.0;
  static const height = 130.0;
  static const rows = 5;
  static const perRow = 5;
  static const dartsPerRound = 10;
  static const roundSeconds = 30.0;
  static const comboBonus = 2;

  /// 氣球半徑；飛鏢落點離氣球中心在 [hitRadius] 以內就算射中。
  static const radius = 6.5;
  static const hitRadius = 6.8;

  /// 射破後過幾秒補上新的。
  static const respawnSeconds = 2.5;

  /// 每排左右飄的速度（每秒幾單位，正的往右）。每排都會動，跑得快的要射在前面一點。
  /// 調過：原本最上排不動、一排 6 顆幾乎沒空隙，瞄哪顆中哪顆，認真玩一局平均約 100 金幣（券價才 50）；
  /// 改成一排 5 顆、全部會動、金氣球只出現在最快的 [fastRow]，模擬命中率約六成時平均約 50。
  static const rowSpeeds = [4.0, -10.0, 13.0, -17.0, 9.0];

  /// 跑最快的那一排：金氣球只會出現在這排。
  static const fastRow = 3;

  /// 射到黑氣球扣幾枚金幣（扣到 0 為止）。
  static const bombPenalty = 5;

  /// 金氣球出現幾秒後飛走；飛走的動畫幾秒。
  static const goldSeconds = 4.0;
  static const flyAwaySeconds = 0.6;

  /// 越射越快：每射破 [hitsPerSpeedUp] 顆，整面牆快 [speedStep]（最多快到 [maxSpeedUp] 倍）。
  static const hitsPerSpeedUp = 3;
  static const speedStep = 0.1;
  static const maxSpeedUp = 1.6;

  /// 冰凍幾秒；×2 管幾支飛鏢；墨汁遮幾秒、遮多大；變色氣球金色時給多少。
  static const freezeSeconds = 2.0;
  static const doubleDarts = 3;
  static const inkSeconds = 2.0;
  static const inkRadius = 22.0;
  static const chameleonGold = 12;

  /// 變色氣球輪流變的顏色（每秒換一個）。
  static const chameleonColors = [
    BalloonKind.red,
    BalloonKind.blue,
    BalloonKind.gold,
    BalloonKind.green,
    BalloonKind.purple,
  ];

  static const launch = Point(width / 2, height + 6);

  /// 同一排氣球的間距（多一格，從一邊飄出去另一邊才飄進來）。
  static const spacing = (width + 2 * radius + 4) / perRow;

  final Random _random;
  final List<Balloon> balloons = [];
  final List<Dart> flying = [];

  double time = 0;
  bool started = false;
  int dartsLeft;
  final int bonusDarts;
  final double flightScale;

  /// 準星：命中範圍倍數（沒用是 1）。
  double hitScale = 1;
  bool get scopeOn => hitScale > 1;

  /// 開局用道具：多幾支飛鏢、要不要準星。
  void useItems({int extraDarts = 0, bool scope = false}) {
    dartsLeft += extraDarts;
    if (scope) hitScale = BalloonItemRules.scopeHitScale;
  }

  int coins = 0;
  int hits = 0;

  /// 射到幾顆黑氣球。
  int bombs = 0;

  /// 冰凍還剩幾秒（> 0 時牆不動）。
  double frozen = 0;

  /// ×2 還剩幾支飛鏢。
  int doubleLeft = 0;

  /// 下一支飛鏢會被磁鐵吸過去。
  bool magnetReady = false;

  /// 墨汁還剩幾秒、噴在哪裡。
  double inkLeft = 0;
  Point<double> inkAt = const Point(0, 0);
  int combo = 0;
  int bestCombo = 0;
  final Map<BalloonKind, int> popped = {};
  bool _ended = false;

  double get timeLeft => started ? max(0.0, roundSeconds - time) : roundSeconds;

  bool get isEnded => _ended;

  /// 氣球上下晃用的時鐘（一進來就在動，不管開始了沒）。
  double _wobble = 0;

  /// 每一排目前飄了多遠（速度會變，所以用累加的）。
  final List<double> _drift = List.filled(rows, 0);

  /// 目前的速度倍數：每射破 [hitsPerSpeedUp] 顆快一點。
  double get speedUp => min(maxSpeedUp, 1 + speedStep * (hits ~/ hitsPerSpeedUp));

  /// 一排氣球的高度（中心 y）。
  static double rowY(int row) => 16 + row * 20.0;

  /// [b] 現在的中心位置（會左右飄、上下晃）。
  Point<double> centerOf(Balloon b) {
    // 每顆在 [-radius-2, width+radius+2) 之間繞圈：兩邊都整顆出框才繞到另一邊（不會剩半顆就消失）
    final span = spacing * perRow;
    final x = (b.slot * spacing + spacing / 2 + _drift[b.row]) % span;
    final bob = sin(_wobble * 2.2 + b.slot * 1.7 + b.row) * 1.2;
    // 迷你氣球左右抖
    final jitter = b.kind == BalloonKind.mini ? sin(_wobble * 5 + b.slot) * 3.5 : 0.0;
    // 飛走中的金氣球往上飄
    final rise = b.flyAway > 0 ? (1 - b.flyAway / flyAwaySeconds) * 34 : 0.0;
    return Point(x - radius - 2 + jitter, rowY(b.row) + bob - rise);
  }

  /// [b] 的大小倍數（大氣球大、迷你小）。
  static double sizeOf(BalloonKind kind) => switch (kind) {
        BalloonKind.big => 1.3,
        BalloonKind.mini => 0.6,
        _ => 1.0,
      };

  /// [b] 現在看起來的樣子：變色氣球每秒換一個顏色，其他就是本來的種類。
  BalloonKind shownKind(Balloon b) => b.kind == BalloonKind.chameleon
      ? chameleonColors[((_wobble + b.slot * 0.4 + b.row * 0.7).floor()) % chameleonColors.length]
      : b.kind;

  /// 射破 [b] 換的金幣（不含連擊加成、×2）。
  int coinsOf(Balloon b) =>
      b.kind == BalloonKind.chameleon && shownKind(b) == BalloonKind.gold ? chameleonGold : b.kind.coins;

  BalloonKind _pickKind(int row) {
    final roll = _random.nextDouble();
    // 金氣球只在最快那排（那排約三成是金的，畫面上平均一兩顆）
    if (row == fastRow && roll < 0.3) return BalloonKind.gold;
    final r = row == fastRow ? (roll - 0.3) / 0.7 : roll;
    // 陷阱（黑 7%、墨汁 3%）、好處（各 2～4%），剩下的是普通的紅藍綠紫
    const table = [
      (BalloonKind.bomb, 0.07),
      (BalloonKind.ink, 0.03),
      (BalloonKind.star, 0.04),
      (BalloonKind.freeze, 0.02),
      (BalloonKind.firework, 0.025),
      (BalloonKind.double2, 0.02),
      (BalloonKind.magnet, 0.02),
      (BalloonKind.big, 0.035),
      (BalloonKind.mini, 0.035),
      (BalloonKind.chameleon, 0.03),
      (BalloonKind.purple, 0.16),
    ];
    var acc = 0.0;
    for (final (kind, p) in table) {
      acc += p;
      if (r < acc) return kind;
    }
    return const [BalloonKind.red, BalloonKind.blue, BalloonKind.green][_random.nextInt(3)];
  }

  /// 往 [at] 射一支飛鏢；沒飛鏢或結束了回傳 false。第一支飛鏢射出去才開始倒數。
  bool throwAt(Point<double> at) {
    if (_ended || dartsLeft <= 0) return false;
    started = true;
    dartsLeft--;
    final d = at.distanceTo(launch);
    flying.add(Dart(Point(at.x.clamp(0, width), at.y.clamp(0, height)), (0.1 + d / 700) * flightScale));
    return true;
  }

  /// 過了 [dt] 秒；回傳這段時間落地的飛鏢。
  List<DartHit> tick(double dt) {
    if (_ended) return const [];
    // 還沒開始（看說明的時候）氣球也照樣飄；倒數、金氣球計時等第一支飛鏢射出去才算
    if (started) time += dt;
    _wobble += dt;
    if (frozen > 0) {
      frozen = max(0, frozen - dt);
    } else {
      for (var r = 0; r < rows; r++) {
        _drift[r] += rowSpeeds[r] * speedUp * dt;
      }
    }
    if (inkLeft > 0) inkLeft = max(0, inkLeft - dt);
    for (final b in balloons) {
      final lap = ((b.slot * spacing + spacing / 2 + _drift[b.row]) / (spacing * perRow)).floor();
      if (lap == b.lap) continue;
      b.lap = lap;
      // 在框外繞到另一邊：換一個新顏色（射破、飛走中的等補上時才抽）
      if (b.popped <= 0 && b.flyAway <= 0) {
        _reroll(b);
      }
    }
    for (final b in balloons) {
      if (b.flyAway > 0) {
        b.flyAway -= dt;
        if (b.flyAway <= 0) b.popped = respawnSeconds;
      } else if (b.popped > 0) {
        b.popped -= dt;
        if (b.popped <= 0) _reroll(b);
      } else if (started && frozen <= 0) {
        // 冰凍時金氣球也不會飛走
        b.age += dt;
        // 金氣球一下就飛走
        if (b.kind == BalloonKind.gold && b.age >= goldSeconds) b.flyAway = flyAwaySeconds;
      }
    }
    final landed = <DartHit>[];
    for (var i = flying.length - 1; i >= 0; i--) {
      final d = flying[i]..t += dt;
      if (d.t < d.flight) continue;
      flying.removeAt(i);
      landed.add(_land(d.to));
    }
    if (started && (timeLeft <= 0 || (dartsLeft == 0 && flying.isEmpty))) _ended = true;
    return landed;
  }

  void _reroll(Balloon b) {
    b.kind = _pickKind(b.row);
    b.age = 0;
    b.hp = b.kind == BalloonKind.big ? 2 : 1;
  }

  DartHit _land(Point<double> at) {
    Balloon? hit;
    if (magnetReady) {
      // 磁鐵：吸到離落點最近、不是陷阱的氣球
      magnetReady = false;
      var best = double.infinity;
      for (final b in balloons) {
        if (!b.alive || b.kind.trap) continue;
        final d = centerOf(b).distanceTo(at);
        if (d < best) {
          best = d;
          hit = b;
        }
      }
      if (hit != null) at = centerOf(hit);
    } else {
      var best = double.infinity;
      for (final b in balloons) {
        if (!b.alive) continue;
        // 照大小算：大氣球好射、迷你難射
        final d = centerOf(b).distanceTo(at) / sizeOf(b.kind);
        if (d <= hitRadius * hitScale && d < best) {
          best = d;
          hit = b;
        }
      }
    }
    final doubled = doubleLeft > 0;
    if (doubled) doubleLeft--;
    DartHit result(Balloon? b, int gain,
            {BalloonKind? kind, bool extra = false, List<Balloon> chain = const [], bool cracked = false}) =>
        (
          at: at,
          balloon: b,
          kind: kind ?? b?.kind,
          coins: gain,
          extraDart: extra,
          chain: chain,
          cracked: cracked,
          doubled: doubled && gain > 0,
        );
    if (hit == null) {
      combo = 0;
      return result(null, 0);
    }
    final kind = hit.kind;
    if (kind == BalloonKind.bomb) {
      // 黑氣球：扣金幣、連擊歸零
      bombs++;
      combo = 0;
      final loss = min(coins, bombPenalty);
      coins -= loss;
      _count(kind);
      hit.popped = respawnSeconds;
      return result(hit, -loss);
    }
    if (kind == BalloonKind.ink) {
      // 墨汁：噴一塊墨遮住畫面，連擊歸零
      combo = 0;
      inkLeft = inkSeconds;
      inkAt = at;
      _count(kind);
      hit.popped = respawnSeconds;
      return result(hit, 0);
    }
    if (hit.hp > 1) {
      // 大氣球第一下：射裂，還沒破（連擊照算）
      hit.hp--;
      combo++;
      bestCombo = max(bestCombo, combo);
      return result(hit, 0, cracked: true);
    }
    final shown = shownKind(hit);
    var gain = _pop(hit, doubled);
    var extra = false;
    switch (kind) {
      case BalloonKind.star:
        extra = true;
        dartsLeft++;
      case BalloonKind.freeze:
        frozen = freezeSeconds;
      case BalloonKind.double2:
        doubleLeft = doubleDarts;
      case BalloonKind.magnet:
        magnetReady = true;
      default:
    }
    final chain = <Balloon>[];
    if (kind == BalloonKind.firework) {
      // 煙火：同一排左右兩格一起炸
      for (final s in [(hit.slot + perRow - 1) % perRow, (hit.slot + 1) % perRow]) {
        final n = balloons.firstWhere((b) => b.row == hit!.row && b.slot == s);
        if (!n.alive || n.kind.trap) continue;
        if (n.kind == BalloonKind.star) {
          extra = true;
          dartsLeft++;
        }
        gain += _pop(n, doubled);
        chain.add(n);
      }
    }
    return result(hit, gain, kind: shown, extra: extra, chain: chain);
  }

  /// 射破 [b]：連擊、加成、×2，回傳拿到的金幣。
  int _pop(Balloon b, bool doubled) {
    hits++;
    combo++;
    bestCombo = max(bestCombo, combo);
    _count(b.kind);
    var gain = coinsOf(b) + (combo >= 3 ? comboBonus : 0);
    if (doubled) gain *= 2;
    coins += gain;
    b.popped = respawnSeconds;
    return gain;
  }

  void _count(BalloonKind kind) => popped[kind] = (popped[kind] ?? 0) + 1;

  /// 提早結束（按返回鍵時）。
  void finish() => _ended = true;
}
