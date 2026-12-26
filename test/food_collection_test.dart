import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/achievements.dart';
import 'package:night_market_match/game/card_skins.dart';
import 'package:night_market_match/game/collections.dart';
import 'package:night_market_match/game/endless_game.dart';
import 'package:night_market_match/game/matching_game.dart';
import 'package:night_market_match/game/night_market_data.dart';

void main() {
  test('圖鑑共 30 種小吃：20 種一般、6 種稀有、4 種季節限定，代號不重複、都有圖', () {
    expect(foods.length, 20);
    expect(rareFoods.length, 6);
    expect(seasonalFoods.length, 4);
    expect(allFoods.map((f) => f.id).toSet().length, 30);
    expect(allFoods.every((f) => f.image != null), isTrue);
    expect(rareFoods.every((f) => f.isRare && f.season == null), isTrue);
    expect(seasonalFoods.every((f) => f.isSeasonal && f.season != null), isTrue);
    expect(foodById('mooncake').name, '月餅');
  });

  test('季節限定只在期間內出現，跨年的湯圓也算得對', () {
    final tangyuan = foodById('tangyuan');
    expect(tangyuan.availableOn(DateTime(2026, 12, 1)), isTrue);
    expect(tangyuan.availableOn(DateTime(2027, 1, 15)), isTrue);
    expect(tangyuan.availableOn(DateTime(2027, 2, 28)), isTrue);
    expect(tangyuan.availableOn(DateTime(2027, 3, 1)), isFalse);
    expect(tangyuan.availableOn(DateTime(2026, 11, 30)), isFalse);
    final mooncake = foodById('mooncake');
    expect(mooncake.availableOn(DateTime(2026, 9, 25)), isTrue);
    expect(mooncake.availableOn(DateTime(2026, 10, 16)), isFalse);
    expect(foodById('stinky_tofu').availableOn(DateTime(2026, 6, 1)), isTrue, reason: '稀有小吃一直都會出現');

    final winter = specialFoodsOn(DateTime(2026, 12, 26)).map((f) => f.id);
    expect(winter, containsAll(['stinky_tofu', 'tangyuan']));
    expect(winter, isNot(contains('aiyu')));
  });

  test('走透透：混進一組稀有小吃，配到這一攤金幣多一成', () {
    final game = MatchingGame(
      level: levels[3],
      random: Random(1),
      specials: [foodById('douhua')],
      specialChance: 1,
    );
    expect(game.special, foodById('douhua'));
    expect(game.cards.where((f) => f.id == 'douhua').length, 2);
    expect(game.cards.toSet().length, levels[3].pairs, reason: '組數不變，換掉其中一組');
    expect(game.specialBonus(100), 10);
    expect(game.specialBonus(0), 0, reason: '重玩沒拿到金幣就沒有加成');

    final plain = MatchingGame(level: levels[3], random: Random(1));
    expect(plain.special, isNull);
    expect(plain.specialBonus(100), 0);
  });

  test('走透透：沒混進來時洗牌結果跟原本一樣（不影響固定種子）', () {
    final a = MatchingGame(level: levels[3], random: Random(7));
    final b = MatchingGame(level: levels[3], random: Random(7), specials: rareFoods, specialChance: 0);
    expect(b.cards, a.cards);
  });

  test('大胃王：會端上稀有小吃，配到過結算金幣多一成', () {
    final game = EndlessGame(random: Random(3), specials: [foodById('gua_bao')], specialChance: 1);
    expect(game.slots.whereType<Food>().where((f) => f.id == 'gua_bao').length, 2,
        reason: '同一道小吃桌上只會有一組');
    final before = game.coinsSoFar;
    game.specialsMatched = 1;
    expect(game.coinsSoFar, (before * 1.1).round());
  });

  test('收集 30 種有成就，送「夜市美食家」卡背；里程碑每 5 種一個', () {
    final a = achievements.firstWhere((a) => a.id == 'foods30');
    expect(a.target, allFoods.length);
    expect(skinById(a.skinId!).name, '夜市美食家');
    expect(foodMilestones.map((m) => m.count), [5, 10, 15, 20, 25, 30]);
  });

  group('大胃王：稀有小吃的效果', () {
    // 桌上擺好：位置 0、1 是稀有小吃，2～9 是四組一般小吃
    EndlessGame board(String rareId) {
      final g = EndlessGame(random: Random(5));
      final rare = foodById(rareId);
      g.slots = List.filled(EndlessGame.capacity, null);
      g.isOpen = List.filled(EndlessGame.capacity, false);
      g.slots[0] = g.slots[1] = rare;
      for (var k = 0; k < 4; k++) {
        g.slots[2 + k * 2] = g.slots[3 + k * 2] = foods[k];
      }
      g.endPreview();
      return g;
    }

    void matchRare(EndlessGame g) {
      g.pick(0);
      g.pick(1);
    }

    test('每種稀有小吃都有效果，一般和季節限定沒有', () {
      for (final f in rareFoods) {
        expect(EndlessGame.rareEffectOf(f), isNotNull, reason: f.id);
      }
      expect(EndlessGame.rareEffectOf(foods.first), isNull);
      expect(EndlessGame.rareEffectOf(seasonalFoods.first), isNull);
    });

    test('臭豆腐：亮出桌上一組對子', () {
      final g = board('stinky_tofu');
      matchRare(g);
      expect(g.lastRareEffect, RareEffect.hint);
      expect(g.rareHint, hasLength(2));
      expect(g.slots[g.rareHint[0]], g.slots[g.rareHint[1]]);
    });

    test('蚵仔麵線：桌上收掉 2 組，不加分', () {
      final g = board('oyster_vermicelli');
      final before = g.cardCount;
      matchRare(g);
      final points = g.lastPoints;
      expect(g.score, points);
      expect(g.cardCount, lessThanOrEqualTo(before - 2 - 4 + 2), reason: '收掉 2 組（老闆可能剛好上一組菜）');
    });

    test('胡椒餅：下一組分數 ×2，用完就沒了', () {
      final g = board('pepper_bun');
      matchRare(g);
      expect(g.doubleNextPending, isTrue);
      final combo = g.combo;
      g.pick(2);
      g.pick(3);
      expect(g.lastPoints, EndlessGame.pointsPerMatch * combo * 2);
      expect(g.doubleNextPending, isFalse);
    });

    test('車輪餅：自動吃掉一組，照連擊加分', () {
      final g = board('wheel_cake');
      matchRare(g);
      expect(g.lastAutoPoints, greaterThan(0));
      expect(g.score, g.lastPoints + g.lastAutoPoints);
      expect(g.matches, 2);
    });

    test('豆花：接下來幾翻老闆不上菜', () {
      final g = board('douhua');
      matchRare(g);
      expect(g.slowServeLeft, EndlessGame.rareSlowTurns - 1, reason: '這一翻也算');
      final progress = g.serveProgress;
      g.pick(2);
      g.pick(3);
      expect(g.serveProgress, progress, reason: '上菜進度不累積');
    });

    test('刈包：連擊護盾，下一次翻錯不斷連擊', () {
      final g = board('gua_bao');
      matchRare(g);
      final combo = g.combo;
      g.pick(2);
      g.pick(4);
      g.hideMismatched();
      expect(g.combo, combo);
    });
  });

  group('走透透：每個夜市一道招牌小吃', () {
    test('18 攤都有招牌，都是一般小吃', () {
      expect(levels.every((l) => l.signatureFood != null && !l.signatureFood!.isRare && !l.signatureFood!.isSeasonal),
          isTrue);
      expect(levels[10].signatureFood!.name, '蚵仔煎', reason: '寧夏夜市');
      expect(marketsWithSignature(foodById('oyster_omelette')).map((l) => l.name), ['寧夏夜市']);
    });

    test('招牌一定上桌（換掉一組，組數不變），而且跟稀有小吃不會互相蓋掉', () {
      for (var seed = 0; seed < 30; seed++) {
        for (final level in levels) {
          final g = MatchingGame(level: level, random: Random(seed), specials: rareFoods, specialChance: 1);
          expect(g.cards.where((f) => f.id == level.signature).length, 2, reason: '${level.name} seed $seed');
          expect(g.cards.toSet().length, level.pairs);
        }
      }
    });

    test('第一組就配到招牌：金幣多兩成；第二組才配到沒有', () {
      final level = levels[3];
      final first = MatchingGame(level: level, random: Random(2));
      first.endPreview();
      final sig = [for (var i = 0; i < first.cards.length; i++) if (first.cards[i].id == level.signature) i];
      first.pick(sig[0]);
      first.pick(sig[1]);
      expect(first.signatureFirst, isTrue);
      expect(first.signatureBonus(100), 20);

      final later = MatchingGame(level: level, random: Random(2));
      later.endPreview();
      final other = later.cards.firstWhere((f) => f.id != level.signature);
      final idx = [for (var i = 0; i < later.cards.length; i++) if (later.cards[i] == other) i];
      later.pick(idx[0]);
      later.pick(idx[1]);
      final sig2 = [for (var i = 0; i < later.cards.length; i++) if (later.cards[i].id == level.signature) i];
      later.pick(sig2[0]);
      later.pick(sig2[1]);
      expect(later.signatureFirst, isFalse);
      expect(later.signatureBonus(100), 0);
    });
  });
}
