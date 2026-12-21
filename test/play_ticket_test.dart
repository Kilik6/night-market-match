import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('遊戲券', () {
    late DateTime now;
    Future<ProgressStore> load(Map<String, Object> saved) async {
      SharedPreferences.setMockInitialValues(saved);
      return ProgressStore.load(clock: () => now);
    }

    setUp(() => now = DateTime(2026, 12, 21, 20));

    test('每天送 3 張，先用送的，用完就沒有；隔天再送', () async {
      final store = await load({});
      expect(store.playTickets, 3);
      for (var i = 0; i < 3; i++) {
        expect(await store.usePlayTicket(), isTrue);
      }
      expect(store.playTickets, 0);
      expect(await store.usePlayTicket(), isFalse);
      now = now.add(const Duration(days: 1));
      expect(store.playTickets, 3, reason: '隔天再送 3 張');
    });

    test('花 50 金幣買一張；金幣不夠買不了；買的不會過期，送的用完才用', () async {
      final store = await load({'coins': 120});
      expect(await store.buyPlayTicket(), isTrue);
      expect(await store.buyPlayTicket(), isTrue);
      expect(await store.buyPlayTicket(), isFalse, reason: '剩 20 金幣');
      expect(store.coins, 20);
      expect(store.boughtPlayTickets, 2);
      expect(store.playTickets, 5);
      await store.usePlayTicket();
      expect(store.boughtPlayTickets, 2, reason: '先用今天送的');
      now = now.add(const Duration(days: 3));
      expect(store.boughtPlayTickets, 2, reason: '買的不會過期');
    });

    test('看廣告換一張，每天最多 3 次', () async {
      final store = await load({});
      for (var i = 0; i < 3; i++) {
        expect(await store.addPlayTicketByAd(), isTrue);
      }
      expect(store.adPlayTicketsLeft, 0);
      expect(await store.addPlayTicketByAd(), isFalse);
      expect(store.boughtPlayTickets, 3);
      now = now.add(const Duration(days: 1));
      expect(store.adPlayTicketsLeft, 3);
    });
  });
}
