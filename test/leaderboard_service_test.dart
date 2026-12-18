import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/services/leaderboard_service.dart';

class FakeBackend implements GameCenterBackend {
  FakeBackend({this.signInResult = true});

  bool signInResult;
  Object? signInError;
  int signInCalls = 0;
  final submitted = <(String, int)>[];
  final shown = <(String, bool)>[];

  @override
  Future<bool> signIn() async {
    signInCalls++;
    if (signInError != null) throw signInError!;
    return signInResult;
  }

  @override
  Future<void> submit(String id, int score) async => submitted.add((id, score));

  @override
  Future<void> show(String id, {required bool today}) async => shown.add((id, today));

  int shownAll = 0;

  @override
  Future<void> showAll() async => shownAll++;
}

void main() {
  late FakeBackend backend;
  var bests = <Leaderboard, int>{};
  GameCenterLeaderboardService service() => GameCenterLeaderboardService(backend: backend, bestScores: () => bests);

  setUp(() {
    backend = FakeBackend();
    bests = {Leaderboard.endless: 1200, Leaderboard.daily: 0};
  });

  test('沒登入時送分數直接略過', () async {
    final s = service();
    await s.submit(Leaderboard.endless, 500);
    expect(backend.submitted, isEmpty);
    expect(s.available, isTrue);
  });

  test('登入後補送手機裡的最高分（0 分不送），之後的分數照常送', () async {
    final s = service();
    expect(await s.signIn(), isTrue);
    await pumpEventQueue();
    expect(backend.submitted, [('nightmarket.endless_best', 1200)]);
    await s.submit(Leaderboard.daily, 800);
    await pumpEventQueue();
    expect(backend.submitted.last, ('nightmarket.daily_challenge', 800));
  });

  test('撈金魚和收入王：登入後補送，打開的是歷史排行（不是今天）', () async {
    bests = {Leaderboard.goldfish: 76, Leaderboard.stallIncome: 3200};
    final s = service();
    await s.signIn();
    await pumpEventQueue();
    expect(backend.submitted, [('nightmarket.goldfish_best', 76), ('nightmarket.stall_income', 3200)]);
    await s.show(Leaderboard.goldfish);
    await s.show(Leaderboard.stallIncome);
    expect(backend.shown, [('nightmarket.goldfish_best', false), ('nightmarket.stall_income', false)]);
  });

  test('同時登入兩次只會叫系統一次', () async {
    final s = service();
    await Future.wait([s.signIn(), s.signIn()]);
    await s.signIn();
    expect(backend.signInCalls, 1);
  });

  test('登入失敗不丟錯誤，也不打開排行榜', () async {
    backend.signInError = Exception('cancelled');
    final s = service();
    expect(await s.signIn(), isFalse);
    await s.show(Leaderboard.endless);
    expect(backend.shown, isEmpty);
    expect(backend.signInCalls, 2); // 按排行榜時會再請玩家登入一次
  });

  test('打開排行榜：大胃王看全部時間，每日挑戰看今天', () async {
    final s = service();
    await s.show(Leaderboard.endless);
    await s.show(Leaderboard.daily);
    expect(backend.shown, [('nightmarket.endless_best', false), ('nightmarket.daily_challenge', true)]);
  });

  test('打開全部排行榜前會先登入，登入失敗就不打開', () async {
    final s = service();
    await s.showAll();
    expect(backend.shownAll, 1);

    backend = FakeBackend()..signInError = Exception('cancelled');
    await service().showAll();
    expect(backend.shownAll, 0);
  });

  test('送分數失敗不影響遊戲', () async {
    final s = GameCenterLeaderboardService(backend: _ThrowingBackend(), bestScores: () => {});
    await s.signIn();
    await s.submit(Leaderboard.endless, 10);
    await pumpEventQueue();
  });
}

class _ThrowingBackend extends FakeBackend {
  @override
  Future<void> submit(String id, int score) async => throw Exception('offline');
}
