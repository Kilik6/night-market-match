import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/balloon_game.dart';
import 'package:night_market_match/game/pinball_game.dart';
import 'package:night_market_match/game/pinball_shop.dart';
import 'package:night_market_match/game/ring_shop.dart';
import 'package:night_market_match/game/ring_toss_game.dart';

void main() {
  group('射氣球', () {
    test('金氣球只出現在跑最快的那排；每排都會動', () {
      var gold = 0;
      for (var seed = 0; seed < 40; seed++) {
        final g = BalloonGame(random: Random(seed));
        for (final b in g.balloons) {
          if (b.kind == BalloonKind.gold) {
            expect(b.row, BalloonGame.fastRow);
            gold++;
          }
        }
      }
      expect(gold, greaterThan(20), reason: '最快那排常常有金氣球');
      final fastest = BalloonGame.rowSpeeds.map((v) => v.abs()).reduce(max);
      expect(BalloonGame.rowSpeeds[BalloonGame.fastRow].abs(), fastest);
      expect(BalloonGame.rowSpeeds.every((v) => v != 0), isTrue);
    });

    test('射中氣球拿金幣、氣球破掉一陣子後補上', () {
      final g = BalloonGame(random: Random(1));
      final b = g.balloons.firstWhere((b) => b.row == 0)..kind = BalloonKind.red;
      expect(g.started, isFalse);
      expect(g.throwAt(g.centerOf(b)), isTrue);
      expect(g.started, isTrue);
      expect(g.dartsLeft, BalloonGame.dartsPerRound - 1);
      // 飛鏢還在飛
      expect(g.tick(0.01), isEmpty);
      final hits = <DartHit>[];
      // 第 0 排飄得慢，飛鏢飛很快，瞄準就中
      for (var i = 0; i < 60 && hits.isEmpty; i++) {
        hits.addAll(g.tick(0.01));
      }
      expect(hits, hasLength(1));
      if (b.row == 0) {
        expect(hits.single.balloon, same(b));
        expect(g.coins, b.kind.coins);
        expect(b.alive, isFalse);
        g.tick(BalloonGame.respawnSeconds + 0.01);
        expect(b.alive, isTrue);
      }
    });

    test('第 0 排飄得慢：瞄準一定射中；連中三支以上每支加成', () {
      final g = BalloonGame(random: Random(2));
      final row0 = g.balloons.where((b) => b.row == 0).toList();
      for (final b in row0) {
        b.kind = BalloonKind.red;
      }
      var expected = 0;
      for (final (i, b) in row0.take(4).indexed) {
        g.throwAt(g.centerOf(b));
        List<DartHit> hits = [];
        while (hits.isEmpty) {
          hits = g.tick(0.02);
        }
        expect(hits.single.balloon, same(b));
        expected += b.kind.coins + (i >= 2 ? BalloonGame.comboBonus : 0);
      }
      expect(g.coins, expected);
      expect(g.combo, 4);
      // 射空：連擊歸零
      g.throwAt(const Point(50, 125));
      while (g.flying.isNotEmpty) {
        g.tick(0.02);
      }
      expect(g.combo, 0);
      expect(g.bestCombo, 4);
    });

    test('黑氣球：扣金幣、連擊歸零，金幣不會扣到負的', () {
      final g = BalloonGame(random: Random(6));
      final row0 = g.balloons.where((b) => b.row == 0).toList();
      void shoot(Balloon b) {
        g.throwAt(g.centerOf(b));
        while (g.flying.isNotEmpty) {
          g.tick(0.02);
        }
      }

      row0[0].kind = BalloonKind.bomb;
      shoot(row0[0]);
      expect(g.coins, 0, reason: '沒金幣可扣');
      expect(g.bombs, 1);
      row0[1].kind = BalloonKind.red;
      row0[2].kind = BalloonKind.red;
      row0[3].kind = BalloonKind.bomb;
      shoot(row0[1]);
      shoot(row0[2]);
      expect(g.coins, 6);
      expect(g.combo, 2);
      shoot(row0[3]);
      expect(g.coins, 6 - min(6, BalloonGame.bombPenalty));
      expect(g.combo, 0);
      expect(g.hits, 2, reason: '黑氣球不算射破');
    });

    test('金氣球出現一下就飛走，飛走中射不到，之後補新的', () {
      final g = BalloonGame(random: Random(7));
      // 挑離左邊框最遠的那顆（最快那排往左飄），4 秒內不會繞到另一邊換色
      final gold = g.balloons
          .where((b) => b.row == BalloonGame.fastRow)
          .reduce((a, b) => g.centerOf(a).x > g.centerOf(b).x ? a : b)
        ..kind = BalloonKind.gold;
      g.throwAt(const Point(50, 125)); // 開始計時
      g.tick(BalloonGame.goldSeconds - 0.1);
      expect(gold.alive, isTrue);
      g.tick(0.2);
      expect(gold.alive, isFalse, reason: '飛走中');
      expect(gold.flyAway, greaterThan(0));
      g.tick(BalloonGame.flyAwaySeconds);
      expect(gold.flyAway, lessThanOrEqualTo(0));
      expect(gold.alive, isFalse, reason: '飛走後跟射破一樣要等補上');
      g.tick(BalloonGame.respawnSeconds + 0.01);
      expect(gold.alive, isTrue);
      expect(gold.age, lessThan(0.1));
    });

    test('越射越快：每射破 3 顆快 10%，有上限', () {
      final g = BalloonGame(random: Random(8));
      expect(g.speedUp, 1);
      g.hits = 3;
      expect(g.speedUp, closeTo(1.1, 1e-9));
      g.hits = 8;
      expect(g.speedUp, closeTo(1.2, 1e-9));
      g.hits = 100;
      expect(g.speedUp, BalloonGame.maxSpeedUp);
      // 速度變快，同樣時間飄得比較遠
      final slow = BalloonGame(random: Random(9))..started = true;
      final fast = BalloonGame(random: Random(9))
        ..started = true
        ..hits = 18;
      final b0 = slow.balloons.firstWhere((b) => b.row == 1 && b.slot == 2);
      final b1 = fast.balloons.firstWhere((b) => b.row == 1 && b.slot == 2);
      final x0 = slow.centerOf(b0).x;
      slow.tick(0.3);
      fast.tick(0.3);
      expect((fast.centerOf(b1).x - x0).abs(), greaterThan((slow.centerOf(b0).x - x0).abs()));
    });

    test('氣球兩邊都要整顆出框才繞到另一邊（往左飄的不會剩半顆就消失）', () {
      final g = BalloonGame(random: Random(10))..started = true;
      const edge = BalloonGame.radius;
      for (var r = 0; r < BalloonGame.rows; r++) {
        final b = g.balloons.firstWhere((b) => b.row == r);
        var prev = g.centerOf(b).x;
        for (var i = 0; i < 2000; i++) {
          g.tick(0.01);
          final x = g.centerOf(b).x;
          if ((x - prev).abs() > 50) {
            // 繞圈的那一格：前後兩個位置都在框外
            expect(prev < -edge || prev > BalloonGame.width + edge, isTrue, reason: '第 $r 排繞圈前 x=$prev');
            expect(x < -edge || x > BalloonGame.width + edge, isTrue, reason: '第 $r 排繞圈後 x=$x');
          }
          prev = x;
        }
      }
    });

    test('氣球繞到另一邊時重新抽顏色：一直不射，金、粉紅、黑後面還是會出現', () {
      final seen = <BalloonKind>{};
      var changed = 0;
      for (var seed = 40; seed < 46; seed++) {
        final g = BalloonGame(random: Random(seed))..started = true;
        final kinds = {for (final b in g.balloons) b: b.kind};
        // 一局 30 秒：看第 10～30 秒
        for (var i = 0; i < 299; i++) {
          g.tick(0.1);
          if (g.time > 10) seen.addAll(g.balloons.where((b) => b.alive).map((b) => b.kind));
        }
        for (final b in g.balloons) {
          if (b.kind != kinds[b]) changed++;
        }
      }
      expect(seen, containsAll([BalloonKind.gold, BalloonKind.star, BalloonKind.bomb]));
      expect(changed, greaterThan(30));
    });

    group('特別氣球', () {
      late BalloonGame g;
      late List<Balloon> row0;
      setUp(() {
        g = BalloonGame(random: Random(20));
        row0 = g.balloons.where((b) => b.row == 0).toList()..sort((a, b) => a.slot.compareTo(b.slot));
        for (final b in g.balloons) {
          b.kind = BalloonKind.red;
          b.hp = 1;
        }
      });
      List<DartHit> shoot(Point<double> at) {
        g.throwAt(at);
        final hits = <DartHit>[];
        while (g.flying.isNotEmpty) {
          hits.addAll(g.tick(0.01));
        }
        return hits;
      }

      test('冰凍：牆停住 2 秒，之後繼續飄', () {
        row0[2].kind = BalloonKind.freeze;
        shoot(g.centerOf(row0[2]));
        expect(g.frozen, greaterThan(1.9));
        final b = g.balloons.firstWhere((b) => b.row == 1 && b.slot == 2);
        final x0 = g.centerOf(b).x;
        g.tick(1.0);
        expect(g.centerOf(b).x, closeTo(x0, 1e-9));
        g.tick(1.5);
        expect(g.frozen, 0);
        g.tick(0.5);
        expect(g.centerOf(b).x, isNot(closeTo(x0, 0.5)));
      });

      test('煙火：左右兩顆一起破，黑氣球不會被炸到', () {
        row0[2].kind = BalloonKind.firework;
        row0[3].kind = BalloonKind.bomb;
        final hit = shoot(g.centerOf(row0[2])).single;
        expect(hit.chain, [row0[1]]);
        expect(row0[1].alive, isFalse);
        expect(row0[3].alive, isTrue);
        expect(g.hits, 2);
        expect(g.coins, 6);
      });

      test('×2：接下來 3 支飛鏢金幣兩倍', () {
        row0[1].kind = BalloonKind.double2;
        shoot(g.centerOf(row0[1]));
        expect(g.coins, 3);
        expect(g.doubleLeft, 3);
        expect(shoot(g.centerOf(row0[2])).single.coins, 6);
        shoot(const Point(50, 125)); // 射空也算一支
        expect(g.doubleLeft, 1);
        final last = shoot(g.centerOf(row0[3])).single;
        expect(last.coins, (3 + BalloonGame.comboBonus * 0) * 2);
        expect(last.doubled, isTrue);
        expect(g.doubleLeft, 0);
      });

      test('磁鐵：下一支飛鏢射空也會吸到最近、不是陷阱的氣球', () {
        row0[1].kind = BalloonKind.magnet;
        shoot(g.centerOf(row0[1]));
        expect(g.magnetReady, isTrue);
        for (final b in g.balloons.where((b) => b.row == 4)) {
          b.kind = BalloonKind.bomb;
        }
        final hit = shoot(const Point(50, 125)).single;
        expect(hit.balloon, isNotNull);
        expect(hit.balloon!.kind.trap, isFalse);
        expect(g.magnetReady, isFalse);
      });

      test('大氣球：第一下射裂，第二下才破', () {
        row0[2]
          ..kind = BalloonKind.big
          ..hp = 2;
        final first = shoot(g.centerOf(row0[2])).single;
        expect(first.cracked, isTrue);
        expect(row0[2].alive, isTrue);
        expect(g.coins, 0);
        final second = shoot(g.centerOf(row0[2])).single;
        expect(second.cracked, isFalse);
        expect(row0[2].alive, isFalse);
        expect(g.coins, BalloonKind.big.coins);
      });

      test('迷你氣球：比較難射中', () {
        row0[2].kind = BalloonKind.mini;
        final c = g.centerOf(row0[2]);
        final miss = shoot(Point(c.x + BalloonGame.hitRadius * 0.8, c.y));
        expect(miss.single.balloon, isNull, reason: '普通氣球會中，迷你的不會');
      });

      test('變色氣球：每秒換顏色，金色時射破拿比較多', () {
        final b = row0[2]..kind = BalloonKind.chameleon;
        final shown = <BalloonKind>{};
        for (var i = 0; i < 10; i++) {
          shown.add(g.shownKind(b));
          g.tick(0.5);
        }
        expect(shown, containsAll([BalloonKind.gold, BalloonKind.red]));
        while (g.shownKind(b) != BalloonKind.gold) {
          g.tick(0.05);
        }
        expect(g.coinsOf(b), BalloonGame.chameleonGold);
        while (g.shownKind(b) == BalloonKind.gold) {
          g.tick(0.05);
        }
        expect(g.coinsOf(b), BalloonKind.chameleon.coins);
      });

      test('墨汁：不扣金幣，連擊歸零，畫面遮 2 秒', () {
        row0[1].kind = BalloonKind.red;
        row0[2].kind = BalloonKind.ink;
        shoot(g.centerOf(row0[1]));
        shoot(g.centerOf(row0[2]));
        expect(g.coins, 3);
        expect(g.combo, 0);
        expect(g.inkLeft, greaterThan(1.9));
        g.tick(2.1);
        expect(g.inkLeft, 0);
      });
    });

    test('還沒開始（看說明時）氣球也在飄，但不開始倒數', () {
      final g = BalloonGame(random: Random(11));
      final b = g.balloons.firstWhere((b) => b.row == 1 && b.slot == 2);
      final x0 = g.centerOf(b).x;
      g.tick(0.5);
      expect(g.started, isFalse);
      expect(g.timeLeft, BalloonGame.roundSeconds);
      expect(g.centerOf(b).x, isNot(closeTo(x0, 0.5)));
    });

    test('星星氣球多一支飛鏢', () {
      final g = BalloonGame(random: Random(3));
      final b = g.balloons.firstWhere((b) => b.row == 0)..kind = BalloonKind.star;
      g.throwAt(g.centerOf(b));
      while (g.flying.isNotEmpty) {
        g.tick(0.02);
      }
      expect(g.dartsLeft, BalloonGame.dartsPerRound);
    });

    test('飛鏢射完、或時間到就結束', () {
      final g = BalloonGame(random: Random(4));
      for (var i = 0; i < BalloonGame.dartsPerRound; i++) {
        expect(g.throwAt(const Point(50, 125)), isTrue);
      }
      expect(g.throwAt(const Point(50, 125)), isFalse);
      while (!g.isEnded) {
        g.tick(0.05);
      }
      expect(g.coins, 0);

      final slow = BalloonGame(random: Random(5))..throwAt(const Point(50, 125));
      slow.tick(BalloonGame.roundSeconds + 1);
      expect(slow.isEnded, isTrue);
      expect(slow.timeLeft, 0);
    });
  });

  group('套圈圈', () {
    test('落在獎品上就套中，換金幣；同一個獎品不會套兩次', () {
      final g = RingTossGame(random: Random(1));
      final t = g.targets.firstWhere((t) => t.prize == RingPrize.middle);
      g.tossTo(t.at);
      expect(g.ringsLeft, RingTossGame.ringsPerRound - 1);
      final landed = g.tick(RingTossGame.flight + 0.01);
      expect(landed.single.target, same(t));
      expect(t.won, isTrue);
      expect(g.coins, RingPrize.middle.coins);
      g.tossTo(t.at);
      expect(g.tick(RingTossGame.flight + 0.01).single.target, isNull);
      expect(g.missed, hasLength(1));
    });

    test('超出套中範圍就沒中', () {
      final g = RingTossGame(random: Random(2));
      final t = g.targets.firstWhere((t) => t.prize == RingPrize.jackpot);
      g.tossTo(Point(t.at.x + RingPrize.jackpot.tolerance + 0.2, t.at.y));
      expect(g.tick(1).single.target, isNull);
      expect(g.coins, 0);
    });

    test('丟越大力越遠、往右斜就往右偏', () {
      final g = RingTossGame(random: Random(3));
      final soft = g.toss(0.2, 0)!;
      final hard = g.toss(0.9, 0)!;
      final right = g.toss(0.6, 0.4)!;
      expect(hard.y, lessThan(soft.y));
      expect(right.x, greaterThan(RingTossGame.origin.x + 10));
    });

    test('圈圈丟完、都落地就結束', () {
      final g = RingTossGame(random: Random(4));
      for (var i = 0; i < RingTossGame.ringsPerRound; i++) {
        expect(g.toss(0.5, 0), isNotNull);
      }
      expect(g.toss(0.5, 0), isNull);
      expect(g.isEnded, isFalse);
      g.tick(RingTossGame.flight + 0.01);
      expect(g.isEnded, isTrue);
    });
  });

  group('套圈圈道具裝備', () {
    test('圈圈袋、加購圈圈多給圈圈；大圈圈套中範圍變大', () {
      final g = RingTossGame(random: Random(1), bonusRings: 2);
      expect(g.ringsLeft, RingTossGame.ringsPerRound + 2);
      g.useItems(extraRings: RingItem.extraCount, toleranceScale: RingItem.bigScale);
      expect(g.ringsLeft, RingTossGame.ringsPerRound + 2 + RingItem.extraCount);
      expect(g.totalRings, g.ringsLeft);

      // 落在獎品旁邊一點（超過一般範圍、在大圈圈範圍內）
      final t = RingTossGame(random: Random(1)).targets.first;
      Point<double> off(RingTarget t) => Point(t.at.x + t.prize.tolerance * 1.15, t.at.y);
      final plain = RingTossGame(random: Random(1));
      plain.tossTo(off(plain.targets.first));
      plain.tick(RingTossGame.flight + 0.01);
      expect(plain.won, isEmpty, reason: '一般圈圈套不到');
      final big = RingTossGame(random: Random(1))..useItems(toleranceScale: RingItem.bigScale);
      big.tossTo(off(big.targets.first));
      big.tick(RingTossGame.flight + 0.01);
      expect(big.won.map((w) => w.at), [t.at], reason: '大圈圈套得到');
    });

    test('穩手護腕：亂偏變小，滿級丟同一個地方幾乎不偏', () {
      double spread(int level) {
        var worst = 0.0;
        for (var seed = 0; seed < 40; seed++) {
          final g = RingTossGame(random: Random(seed), wobbleScale: RingGear.wobbleScale(level));
          final to = g.toss(0.5, 0)!;
          final ideal = RingTossGame.origin.y - 0.5 * (RingTossGame.origin.y - RingTossGame.farthest);
          worst = max(worst, max((to.x - RingTossGame.origin.x).abs(), (to.y - ideal).abs()));
        }
        return worst;
      }

      expect(spread(3), lessThan(spread(0) * 0.3));
      expect(RingGear.ringBag.maxLevel, 2, reason: '一局只有 5 個，圈圈袋兩級就好');
      expect(ringSkins.map((s) => s.perkPercent), [0, 5, 8, 12]);
      expect(ringSkinById('nope').id, defaultRingSkinId);
    });
  });

  group('彈珠台', () {
    test('拉太小不發射；發射後一定會落定（不會卡住）', () {
      for (final power in [0.15, 0.3, 0.5, 0.7, 1.0]) {
        for (var seed = 0; seed < 40; seed++) {
          final g = PinballGame(random: Random(seed));
          expect(g.launch(PinballGame.minPower / 2), isFalse);
          expect(g.launch(power), isTrue);
          expect(g.launch(power), isFalse, reason: '發射口還被剛射出的彈珠擋著');
          PinballResult? r;
          var t = 0.0;
          while (r == null) {
            r = g.tick(1 / 60).firstOrNull;
            t += 1 / 60;
          }
          expect(t, lessThan(PinballGame.maxBallSeconds), reason: 'power $power seed $seed 卡在 ${r.at}');
          expect(g.score, r.points);
          if (!r.returned) expect(r.pocket != null || r.slot != null, isTrue);
        }
      }
    });

    test('滾回發射軌道的彈珠還你', () {
      final g = PinballGame(random: Random(1));
      g.drop(const Point(96, 100), const Point(0, 10));
      PinballResult? r;
      while (r == null) {
        r = g.tick(1 / 60).firstOrNull;
      }
      expect(r.returned, isTrue);
      expect(g.ballsLeft, PinballGame.ballsPerRound + 1);
    });

    test('十顆彈珠打完就結束，平均每顆有分', () {
      final g = PinballGame(random: Random(7));
      while (!g.isEnded) {
        if (!g.rolling) g.launch(0.6);
        g.tick(1 / 30);
      }
      expect(g.results.where((r) => !r.returned).length, PinballGame.ballsPerRound);
      expect(g.score, greaterThan(0));
    });

    test('不用等前一顆停下來：連續發射，好幾顆同時在台上滾，全部落定才結束', () {
      final g = PinballGame(random: Random(5));
      var most = 0;
      var t = 0.0;
      while (!g.isEnded) {
        if (g.canLaunch) expect(g.launch(0.3 + (t * 7 % 0.6)), isTrue);
        g.tick(1 / 60);
        t += 1 / 60;
        most = max(most, g.balls.length);
        if (g.ballsLeft == 0 && g.balls.isNotEmpty) expect(g.isEnded, isFalse, reason: '台上還有彈珠在滾');
        expect(t, lessThan(60), reason: '不會卡住');
      }
      expect(most, greaterThanOrEqualTo(4), reason: '同時有好幾顆在滾');
      expect(g.results.where((r) => !r.returned).length, PinballGame.ballsPerRound);
      expect(g.balls, isEmpty);
      expect(g.score, g.results.fold<int>(0, (a, r) => a + r.points));
    });

    test('滾動中的彈珠互相碰撞會彈開，不會重疊', () {
      final g = PinballGame(random: Random(2));
      final a = g.drop(const Point(40, 30), const Point(20, 0));
      final b = g.drop(const Point(50, 30), const Point(-20, 0));
      for (var i = 0; i < 20; i++) {
        g.tick(1 / 120);
        if (g.balls.length == 2) {
          expect(a.pos.distanceTo(b.pos), greaterThan(PinballGame.ballRadius * 2 - 0.3));
        }
      }
      expect(a.velocity.x, lessThan(0), reason: '撞到後往回彈');
      expect(b.velocity.x, greaterThan(0));
    });

    test('彈珠會順著上面的弧滾：拉越大力落得越左', () {
      double dropX(double power) {
        final xs = <double>[];
        for (var seed = 0; seed < 30; seed++) {
          final g = PinballGame(random: Random(seed));
          g.launch(power);
          while (g.balls.isNotEmpty) {
            g.tick(1 / 60);
            final b = g.balls.firstOrNull?.pos;
            if (b != null && b.y > 55 && b.x < PinballGame.laneX) {
              xs.add(b.x);
              break;
            }
          }
        }
        xs.sort();
        return xs[xs.length ~/ 2];
      }

      final weak = dropX(0.2), mid = dropX(0.6), full = dropX(1.0);
      expect(weak, greaterThan(70), reason: '拉一點點落在右邊');
      expect(mid, lessThan(weak));
      expect(full, lessThan(mid));
      expect(full, lessThan(30), reason: '拉滿要滾得到左半邊');
    });

    test('掉進格子的彈珠停在裡面，同一格會疊起來不重疊', () {
      final g = PinballGame(random: Random(3));
      for (var i = 0; i < 5; i++) {
        g.drop(const Point(45.5, 125), const Point(0, 20));
        PinballResult? r;
        while (r == null) {
          r = g.tick(1 / 60).firstOrNull;
        }
        expect(r.slot, 3, reason: '第 ${i + 1} 顆掉在 6 分那格');
      }
      expect(g.resting, hasLength(5));
      for (final q in g.resting) {
        expect(q.x, inInclusiveRange(39.0, 52.0), reason: '留在格子裡 $q');
        expect(q.y, greaterThan(PinballGame.slotTop - PinballGame.ballRadius * 2), reason: '停在格子裡 $q');
      }
      for (var i = 0; i < g.resting.length; i++) {
        for (var j = i + 1; j < g.resting.length; j++) {
          expect(g.resting[i].distanceTo(g.resting[j]), greaterThan(PinballGame.ballRadius * 2 - 0.3), reason: '不重疊');
        }
      }
      expect(g.resting.map((q) => q.y).reduce(min), lessThan(PinballGame.height - PinballGame.ballRadius * 3),
          reason: '有疊到第二層');
    });

    test('彈珠袋、加購彈珠多給彈珠；磁鐵洞口、大洞口讓洞變大，邊緣也吃得進去', () {
      final g = PinballGame(random: Random(1), bonusBalls: 2, pocketScale: PinballGear.pocketScale(3));
      expect(g.ballsLeft, PinballGame.ballsPerRound + 2);
      expect(g.totalBalls, PinballGame.ballsPerRound + 2);
      final k = PinballGame.pockets.first;
      expect(g.pocketRadius(k), closeTo(k.radius * 1.3, 1e-9));
      g.useItems(extraBalls: PinballItem.extraCount, pocketScale: PinballItem.bigScale);
      expect(g.ballsLeft, PinballGame.ballsPerRound + 2 + PinballItem.extraCount);
      expect(g.totalBalls, g.ballsLeft);
      expect(g.pocketRadius(k), closeTo(k.radius * 1.3 * 1.5, 1e-9));

      // 落在原本洞口外、大洞口裡的彈珠會被吃進去
      PinballResult? drop(PinballGame game) {
        game.drop(Point(k.at.x + k.radius * 1.2, k.at.y - 0.5), const Point(0, 5));
        return game.tick(1 / 240).firstOrNull;
      }

      expect(drop(PinballGame(random: Random(1)))?.pocket, isNull, reason: '一般洞口吃不到');
      final big = PinballGame(random: Random(1))..useItems(pocketScale: PinballItem.bigScale);
      expect(drop(big)?.pocket, k, reason: '大洞口吃得到');
      expect(big.inPocket[k], 1);
    });

    test('彈珠台裝備：費用、等級、效果說明', () {
      expect(PinballGear.ballBag.maxLevel, 2, reason: '一局只有 10 顆，彈珠袋兩級就好');
      expect(PinballGear.magnetPockets.maxLevel, 3);
      expect(PinballGear.pocketScale(0), 1);
      expect(marbleSkins.map((s) => s.perkPercent), [0, 5, 8, 12]);
      expect(marbleSkinById('nope').id, defaultMarbleSkinId);
    });

    test('釘子跟牆、隔板之間留得下一顆彈珠', () {
      for (final p in PinballGame.pins) {
        expect(PinballGame.laneX - p.x - PinballGame.pinRadius, greaterThan(PinballGame.ballRadius * 2), reason: '$p');
        expect(p.x - PinballGame.pinRadius, greaterThan(PinballGame.ballRadius * 2), reason: '$p');
      }
    });
  });
}
