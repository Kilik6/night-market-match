import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/fish_shop.dart';
import 'package:night_market_match/game/goldfish_game.dart';
import 'package:night_market_match/game/items.dart';

/// 模擬玩家：[reaction] 秒才看一次畫面，[patient] 的人會等魚游進網子才撈，沒耐心的人追著魚跑。
/// 回傳（金幣、幾隻、幾秒）。
(int, int, double) play(int seed, {required double reaction, required bool patient, double height = 180}) {
  final g = GoldfishGame(random: Random(seed), height: height);
  final r = Random(seed + 999);
  const dt = 1 / 60;
  var wait = reaction;
  var waited = 0.0;
  while (!g.isEnded) {
    g.tick(dt);
    wait -= dt;
    final n = g.net;
    if (n == null) {
      if (wait > 0 || g.fish.isEmpty) continue;
      final f = g.fish[r.nextInt(g.fish.length)];
      // 放在魚的前面
      final ahead = patient ? 17.0 : 8.0;
      double off() => (r.nextDouble() - 0.5) * 12; // 手會偏
      g.dip(Point(f.at.x + cos(f.heading) * ahead + off(), f.at.y + sin(f.heading) * ahead + off()));
      waited = 0;
      wait = max(reaction, 0.4);
    } else {
      waited += dt;
      final near = g.fish.reduce((a, b) => a.at.distanceTo(n) < b.at.distanceTo(n) ? a : b);
      final d = near.at.distanceTo(n);
      final speed = patient ? 14.0 : 60.0;
      if (d > 5) {
        g.moveTo(Point(n.x + (near.at.x - n.x) / d * speed * dt, n.y + (near.at.y - n.y) / d * speed * dt));
      }
      if (wait <= 0) {
        wait = reaction;
        if (d < GoldfishGame.netRadius * 0.8 || waited > 3) {
          g.lift();
          wait = reaction + 0.9; // 找下一隻
        }
      }
    }
  }
  return (g.coins, g.caught.length, GoldfishGame.roundSeconds - g.timeLeft);
}

(double, double, double) average({required double reaction, required bool patient, double height = 180}) {
  var c = 0.0, f = 0.0, t = 0.0;
  const n = 300;
  for (var i = 0; i < n; i++) {
    final (a, b, s) = play(i, reaction: reaction, patient: patient, height: height);
    c += a / n;
    f += b / n;
    t += s / n;
  }
  return (c, f, t);
}

/// 只留一隻指定的魚，停在 [at] 不動。
GoldfishGame only(List<(FishKind, double)> fish) {
  final g = GoldfishGame(random: Random(1));
  g.fish.clear();
  for (final (i, (kind, x)) in fish.indexed) {
    g.fish.add(Goldfish(100 + i, kind, Point(x, 60), 0, 0)..untilTurn = 99);
  }
  return g;
}

void tickFor(GoldfishGame g, double seconds) {
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    g.tick(1 / 60);
  }
}

void main() {
  test('紙網放在魚前面，等牠游進來再撈就撈得到', () {
    final g = only([(FishKind.red, 30)]);
    g.dip(const Point(50, 60));
    expect(g.started, isTrue);
    tickFor(g, 1.5); // 每秒游 10，從 30 游到 45
    final r = g.lift();
    expect(r.caught.single.kind, FishKind.red);
    expect(r.coins, FishKind.red.coins);
    expect(r.tore, isFalse);
    expect(g.coins, FishKind.red.coins);
    expect(g.fish, isEmpty);
    tickFor(g, 2);
    expect(g.fish, hasLength(1), reason: '撈走的會再游進來一隻');
  });

  test('直接蓋在魚身上會把牠嚇跑，馬上撈也撈不到', () {
    final g = only([(FishKind.red, 50)]);
    g.dip(const Point(48, 60));
    g.tick(1 / 60);
    expect(g.lift().caught, isEmpty, reason: '剛入水還撈不起來');

    final h = only([(FishKind.red, 50)]);
    h.dip(const Point(48, 60));
    tickFor(h, 0.35);
    expect(h.lift().caught, isEmpty, reason: '水花把魚嚇跑了');
  });

  test('移動太快嚇跑魚，慢慢靠近不會', () {
    for (final (speed, scared) in [(90.0, true), (15.0, false)]) {
      final g = only([(FishKind.black, 60)]);
      g.dip(const Point(30, 60));
      for (var i = 0; i < 30; i++) {
        final n = g.net!;
        g.moveTo(Point(min(42, n.x + speed / 60), n.y));
        g.tick(1 / 60);
        if (g.fish.single.scared > 0) break;
      }
      expect(g.fish.single.scared > 0, scared, reason: '速度 $speed');
    }
  });

  test('一次撈多隻有加碼；紙撐不住時先撈到輕的，其他跑掉', () {
    final g = only([(FishKind.black, 49), (FishKind.red, 47), (FishKind.red, 46)]);
    g.net = const Point(50, 60);
    tickFor(g, 0.35);
    final r = g.lift();
    expect(r.caught, hasLength(3));
    expect(r.bonus, GoldfishGame.multiBonus * 2);
    expect(r.coins, 4 + 4 + 12 + r.bonus);

    final h = only([(FishKind.black, 49), (FishKind.red, 47)]);
    h.net = const Point(50, 60);
    tickFor(h, 0.35);
    h.paper = 0.2;
    final torn = h.lift();
    expect(torn.caught.single.kind, FishKind.red);
    expect(torn.tore, isTrue);
    expect(h.netsLeft, 2);
    expect(h.paper, 1, reason: '換一支新的');
  });

  test('紙泡在水裡會破；三支都破了就結束', () {
    final g = only([]);
    for (var i = 0; i < 3; i++) {
      expect(g.isEnded, isFalse);
      g.dip(const Point(50, 60));
      var tore = false;
      for (var k = 0; k < 60 * 20 && !tore; k++) {
        tore = g.tick(1 / 60);
      }
      expect(tore, isTrue);
      expect(g.netInWater, isFalse);
    }
    expect(g.netsLeft, 0);
    expect(g.isEnded, isTrue);
  });

  test('第一次放下紙網才倒數，60 秒結束；魚不會游出水盆', () {
    final g = GoldfishGame(random: Random(4), height: 90);
    tickFor(g, 30);
    expect(g.timeLeft, GoldfishGame.roundSeconds);
    for (final f in g.fish) {
      expect(f.at.x, inInclusiveRange(0, 100));
      expect(f.at.y, inInclusiveRange(0, 90));
    }
    g.dip(const Point(50, 45));
    g.lift();
    tickFor(g, 61);
    expect(g.isEnded, isTrue);
  });

  test('平衡：一局約 20～45 秒、45～100 枚金幣，耐心等魚的人賺比較多', () {
    for (final (reaction, height) in [(0.25, 180.0), (0.5, 180.0), (0.9, 180.0), (0.5, 110.0)]) {
      final calm = average(reaction: reaction, patient: true, height: height);
      final rush = average(reaction: reaction, patient: false, height: height);
      expect(calm.$1, greaterThan(rush.$1));
      for (final (coins, _, seconds) in [calm, rush]) {
        expect(coins, inInclusiveRange(40, 100));
        expect(seconds, inInclusiveRange(18, 45));
        expect(coins / seconds * 60, lessThan(200), reason: '不要比走透透好賺');
      }
    }
  });

  test('道具：備用紙網多 1 支；厚紙網耗損較少；一局只能用一個', () {
    final a = GoldfishGame(random: Random(1))..useItem(FishItem.spareNet);
    expect((a.netTotal, a.netsLeft), (4, 4));
    a.useItem(FishItem.thickNet);
    expect(a.wear, 1, reason: '一局只能用一個');

    double soak(GoldfishGame g) {
      g.fish.clear();
      g.dip(const Point(50, 50));
      for (var i = 0; i < 20; i++) {
        g.tick(0.1);
      }
      return 1 - g.paper;
    }

    final plain = soak(GoldfishGame(random: Random(1)));
    final thick = soak(GoldfishGame(random: Random(1))..useItem(FishItem.thickNet));
    expect(thick, closeTo(plain * GoldfishGame.thickWear, 1e-9));
  });

  test('道具：補網膠帶在紙網第一次要破時補回一半，第二次就真的破了', () {
    final g = GoldfishGame(random: Random(1))..useItem(FishItem.patch);
    g.fish.clear();
    g.dip(const Point(50, 50));
    var tears = 0;
    for (var i = 0; i < 400 && tears == 0; i++) {
      if (g.tick(0.1)) {
        tears++;
      } else if (g.patched == 1) {
        expect(g.netsLeft, GoldfishGame.netCount, reason: '補好了，沒有少一支');
      }
    }
    expect(g.patched, 1);
    expect(tears, 1);
    expect(g.netsLeft, GoldfishGame.netCount - 1);
  });

  test('道具：魚飼料讓魚游過來、不怕紙網，時間到就恢復', () {
    final g = GoldfishGame(random: Random(3), height: 180);
    const at = Point(50.0, 90.0);
    double spread() => g.fish.fold(0.0, (s, f) => s + f.at.distanceTo(at)) / g.fish.length;
    final before = spread();
    g
      ..dip(at)
      ..useItem(FishItem.feed);
    expect(g.fish.every((f) => f.scared == 0), isTrue, reason: '剛才被水花嚇到的也不怕了');
    // 紙網在水裡快速晃動也不會嚇跑
    for (var i = 0; i < 180; i++) {
      g.moveTo(Point(at.x + (i.isEven ? 3 : -3), at.y));
      g.tick(1 / 60);
    }
    expect(g.fish.every((f) => f.scared == 0), isTrue);
    expect(spread(), lessThan(before * 0.7), reason: '魚聚到飼料旁邊');
    g.lift();
    for (var i = 0; i < 6 * 60; i++) {
      g.tick(1 / 60);
    }
    expect(g.feedLeft, 0);
    g.dip(at);
    expect(g.fish.where((f) => f.at.distanceTo(at) <= 15).every((f) => f.scared > 0 || f.kind == FishKind.turtle), isTrue,
        reason: '飼料吃完又會被水花嚇到');
  });

  test('道具：招財燈讓稀有魚出現的機會加倍', () {
    final plain = GoldfishGame(random: Random(1), level: 7);
    final lamp = GoldfishGame(random: Random(1), level: 7)..useItem(FishItem.luckyLamp);
    for (final k in [FishKind.gold, FishKind.turtle, FishKind.koi]) {
      expect(lamp.rareChance(k), closeTo(plain.rareChance(k) * GoldfishGame.luckyRare, 1e-12));
    }
  });

  test('裝備：大網框網子變大、防水紙耗損變少、輕巧網框嚇跑距離變短', () {
    final plain = GoldfishGame(random: Random(1));
    final geared = GoldfishGame(
        random: Random(1), gear: {FishGear.bigFrame: 3, FishGear.waterproof: 2, FishGear.calmFrame: 3});
    expect(plain.netR, GoldfishGame.netRadius);
    expect(geared.netR, closeTo(GoldfishGame.netRadius * 1.24, 1e-9));
    expect(geared.wear, closeTo(0.92, 1e-9));
    geared.useItem(FishItem.thickNet);
    expect(geared.wear, closeTo(0.92 * GoldfishGame.thickWear, 1e-9), reason: '跟厚紙網疊加');

    // 離網子 24 的魚：沒裝備會被快速晃動嚇跑（嚇跑距離 26），輕巧網框 Lv.3（×0.82）不會
    bool scaresAt24(Map<FishGear, int> gear) {
      final g = GoldfishGame(random: Random(1), height: 180, gear: gear);
      g.fish
        ..clear()
        ..add(Goldfish(99, FishKind.red, const Point(74, 90), 0, 0));
      g.dip(const Point(50, 90));
      g.fish.single.at = const Point(74, 90);
      for (var i = 0; i < 10; i++) {
        g.moveTo(Point(i.isEven ? 49 : 51, 90));
        g.fish.single.at = const Point(74, 90);
        g.tick(1 / 60);
      }
      return g.fish.single.scared > 0;
    }

    expect(scaresAt24(const {}), isTrue);
    expect(scaresAt24(const {FishGear.calmFrame: 3}), isFalse);
  });

  test('裝備費用與效果說明', () {
    expect(FishGear.calmFrame.costs, [2000, 4500, 8000]);
    expect(FishGear.bigFrame.costs, [3000, 7000, 12000]);
    expect(FishGear.waterproof.costs, [2500, 5000, 9000]);
    expect([for (final s in netSkins) (s.id, s.price, s.perkPercent)],
        [('classic', 0, 0), ('bamboo', 1500, 5), ('gold', 3000, 8), ('koi', 5000, 12)]);
    expect(netSkinById('nope').id, defaultNetSkinId);
  });

  group('撈金魚攤等級與新魚', () {
    test('累計撈到的魚數決定等級', () {
      expect([for (final n in [0, 29, 30, 79, 80, 150, 249, 250, 400, 599, 600, 5000]) FishStallLevels.levelFor(n)],
          [1, 1, 2, 2, 3, 4, 4, 5, 6, 6, 7, 7]);
      expect(FishStallLevels.nextAt(1), 30);
      expect(FishStallLevels.nextAt(7), isNull);
      expect(FishStallLevels.newAt(3), [FishKind.pearl]);
      expect(FishStallLevels.newAt(1), isEmpty, reason: '一開始就有的魚不算新出現');
    });

    // 跑一段時間，記下出現過哪些魚
    Set<FishKind> seen(int level) {
      final kinds = <FishKind>{};
      for (var seed = 0; seed < 20; seed++) {
        final g = GoldfishGame(random: Random(seed), height: 180, level: level);
        for (var t = 0; t < 600; t++) {
          // 一直撈走一隻，讓新的魚游進來
          if (t % 20 == 0 && g.fish.isNotEmpty) {
            g.fish.removeAt(0);
            g.lift(); // 沒放網子：什麼都不會發生
          }
          g.tick(1 / 10);
          kinds.addAll(g.fish.map((f) => f.kind));
          if (g.isEnded) break;
        }
      }
      return kinds;
    }

    test('攤位等級不夠的魚不會出現；等級夠了都會出現', () {
      final low = seen(1);
      expect(low.every((k) => k.level <= 1), isTrue, reason: '$low');
      expect(low, containsAll([FishKind.red, FishKind.calico, FishKind.black, FishKind.silver]));
      final high = seen(7);
      expect(high, containsAll([FishKind.pearl, FishKind.lionhead, FishKind.bubbleEye]));
    });

    test('水盆裡的魚比以前多：10～18 隻', () {
      expect(GoldfishGame(random: Random(1), height: 80).fishCount, 10);
      expect(GoldfishGame(random: Random(1), height: 180).fishCount, 16);
      expect(GoldfishGame(random: Random(1), height: 400).fishCount, 18);
    });
  });
}
