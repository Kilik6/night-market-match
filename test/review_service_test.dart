import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:night_market_match/services/review_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeReviewService implements ReviewService {
  bool available = true;
  int requested = 0;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> requestReview() async => requested++;
}

void main() {
  late DateTime now;
  late FakeReviewService service;
  var version = '1.0.3';

  Future<ReviewPrompter> prompter(Map<String, Object> saved) async {
    SharedPreferences.setMockInitialValues(saved);
    final store = await ProgressStore.load(clock: () => now);
    return ReviewPrompter(store: store, service: service, appVersion: () async => version)..markSeen();
  }

  setUp(() {
    now = DateTime(2026, 12, 10, 20);
    service = FakeReviewService();
    version = '1.0.3';
  });

  test('第一次開 App 記下時間，不到 3 天不問', () async {
    final p = await prompter({'stat_endless_rounds': 10});
    expect(await p.maybeAsk(ReviewMoment.endlessRecord), isFalse);
    now = now.add(const Duration(days: 2, hours: 23));
    expect(await p.maybeAsk(ReviewMoment.endlessRecord), isFalse);
    now = now.add(const Duration(hours: 1));
    expect(await p.maybeAsk(ReviewMoment.endlessRecord), isTrue);
    expect(service.requested, 1);
  });

  test('玩不到 5 局不問（大胃王輪數＋走透透過關數）', () async {
    final old = DateTime(2026, 12, 1).toIso8601String();
    var p = await prompter({'review_first_seen': old, 'stat_endless_rounds': 2, 'stars_0': 1, 'stars_1': 1});
    expect(p.roundsPlayed, 4);
    expect(await p.maybeAsk(ReviewMoment.threeStars), isFalse);
    p = await prompter({'review_first_seen': old, 'stat_endless_rounds': 2, 'stars_0': 1, 'stars_1': 1, 'stars_2': 3});
    expect(await p.maybeAsk(ReviewMoment.threeStars), isTrue);
  });

  test('同一個版本只問一次，新版本可以再問', () async {
    final p = await prompter({'review_first_seen': DateTime(2026, 12, 1).toIso8601String(), 'stat_endless_rounds': 9});
    expect(await p.maybeAsk(ReviewMoment.endlessRecord), isTrue);
    expect(await p.maybeAsk(ReviewMoment.checkInStreak), isFalse);
    expect(service.requested, 1);
    version = '1.0.4';
    expect(await p.maybeAsk(ReviewMoment.checkInStreak), isTrue);
    expect(service.requested, 2);
  });

  test('系統不能評分時不問，也不算用掉這個版本的機會', () async {
    final p = await prompter({'review_first_seen': DateTime(2026, 12, 1).toIso8601String(), 'stat_endless_rounds': 9});
    service.available = false;
    expect(await p.maybeAsk(ReviewMoment.endlessRecord), isFalse);
    service.available = true;
    expect(await p.maybeAsk(ReviewMoment.endlessRecord), isTrue);
  });

  test('重置進度不會清掉評分紀錄', () async {
    final p = await prompter({'review_first_seen': DateTime(2026, 12, 1).toIso8601String(), 'stat_endless_rounds': 9});
    await p.maybeAsk(ReviewMoment.endlessRecord);
    await p.store.resetProgress();
    expect(p.store.reviewAskedVersion, '1.0.3');
    expect(p.store.reviewFirstSeen, DateTime(2026, 12, 1));
  });
}
