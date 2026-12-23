import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/game/game_booth.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('撈金魚攤開幕', () {
    Future<ProgressStore> load(Map<String, Object> saved) async {
      SharedPreferences.setMockInitialValues(saved);
      return ProgressStore.load();
    }

    Map<String, Object> cleared(int n) => {for (var i = 0; i < n; i++) 'stars_$i': 1};

    test('新玩家：走透透過到第 4 攤才開幕，開幕前算得出還差幾攤', () async {
      expect(GameBooth.goldfish.level, 4);
      for (final (n, left) in [(0, 4), (2, 2), (3, 1)]) {
        final store = await load(cleared(n));
        expect(store.boothOpen(GameBooth.goldfish), isFalse, reason: '過了 $n 攤');
        expect(store.boothLevelsLeft(GameBooth.goldfish), left);
        expect(store.boothOpeningPending(GameBooth.goldfish), isFalse);
        expect(store.boothFreePlay(GameBooth.goldfish), isFalse, reason: '還沒開幕不送免費');
      }
    });

    test('過到第 4 攤：開幕、要播一次動畫、送一次免費；播過、用過就沒了', () async {
      final store = await load(cleared(4));
      expect(store.boothOpen(GameBooth.goldfish), isTrue);
      expect(store.boothLevelsLeft(GameBooth.goldfish), 0);
      expect(store.boothOpeningPending(GameBooth.goldfish), isTrue);
      expect(store.boothFreePlay(GameBooth.goldfish), isTrue);

      await store.markBoothOpened(GameBooth.goldfish);
      expect(store.boothOpeningPending(GameBooth.goldfish), isFalse);
      expect(store.boothFreePlay(GameBooth.goldfish), isTrue, reason: '動畫播完還沒玩，免費留著');

      await store.useBoothFreePlay(GameBooth.goldfish);
      expect(store.boothFreePlay(GameBooth.goldfish), isFalse);
      expect(store.boothOpen(GameBooth.goldfish), isTrue);
    });

    test('更新前就玩過撈金魚的老玩家：直接開放，不播動畫、不送免費', () async {
      for (final saved in [
        {'fish_rounds': 3},
        {'fish_best': 5},
        {'fish_best_score': 80},
        {...cleared(6), 'fish_rounds': 1},
      ]) {
        final store = await load(saved);
        expect(store.boothOpen(GameBooth.goldfish), isTrue, reason: '$saved');
        expect(store.boothOpeningPending(GameBooth.goldfish), isFalse, reason: '$saved');
        expect(store.boothFreePlay(GameBooth.goldfish), isFalse, reason: '$saved');
      }
    });
  });
}
