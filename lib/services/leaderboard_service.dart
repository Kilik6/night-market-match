import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:games_services/games_services.dart' as gs;

/// 排行榜：夜市大胃王的最高分、每日挑戰的分數、撈金魚單局最高得分、攤位累計收入，
/// 以及射氣球、套圈圈、彈珠台的單局最高金幣。
enum Leaderboard { endless, daily, goldfish, stallIncome, balloons, rings, pinball }

/// 畫面只依賴這個介面。iPhone 用 Game Center（[GameCenterLeaderboardService]），
/// Android 等 Play 遊戲服務設定好再接。
abstract class LeaderboardService {
  /// 能不能用（false 時畫面不顯示排行榜按鈕）。
  bool get available;

  /// 送出分數（排行榜只會保留每個人的最高分）。不會丟出錯誤。
  Future<void> submit(Leaderboard board, int score);

  /// 打開系統的排行榜畫面。
  Future<void> show(Leaderboard board);

  /// 打開全部排行榜的列表（首頁的排行榜按鈕）。
  Future<void> showAll();
}

/// 還沒接上遊戲服務時用：不顯示排行榜，送出分數什麼都不做。
class NoLeaderboardService implements LeaderboardService {
  const NoLeaderboardService();

  @override
  bool get available => false;

  @override
  Future<void> submit(Leaderboard board, int score) async {}

  @override
  Future<void> show(Leaderboard board) async {}

  @override
  Future<void> showAll() async {}
}

/// App Store Connect 裡 Game Center 排行榜的代號，要和後台建立的完全一樣。
const gameCenterLeaderboardIds = {
  Leaderboard.endless: 'nightmarket.endless_best',
  // 每日挑戰是「週期性排行榜」，每天台灣時間 00:00 重新開始，和每日挑戰換牌的時間一致
  Leaderboard.daily: 'nightmarket.daily_challenge',
  Leaderboard.goldfish: 'nightmarket.goldfish_best',
  // 收入王：送的是累計總收入，只增不減，用一般「最高分」排行榜即可
  Leaderboard.stallIncome: 'nightmarket.stall_income',
  // 三個遊戲攤：單局最高金幣（沒用道具的局才送）
  Leaderboard.balloons: 'nightmarket.balloons_best',
  Leaderboard.rings: 'nightmarket.rings_best',
  Leaderboard.pinball: 'nightmarket.pinball_best',
};

/// 和 Game Center 溝通的部分，測試時可以換掉。
abstract class GameCenterBackend {
  /// 登入 Game Center。還沒登入時系統會跳出登入畫面；成功回傳 true。
  Future<bool> signIn();

  Future<void> submit(String id, int score);

  Future<void> show(String id, {required bool today});

  /// 打開全部排行榜的列表。
  Future<void> showAll();
}

class GamesServicesBackend implements GameCenterBackend {
  const GamesServicesBackend();

  @override
  Future<bool> signIn() async {
    await gs.GameAuth.signIn();
    return gs.GameAuth.isSignedIn;
  }

  @override
  Future<void> submit(String id, int score) =>
      gs.Leaderboards.submitScore(score: gs.Score(iOSLeaderboardID: id, value: score));

  @override
  Future<void> show(String id, {required bool today}) => gs.Leaderboards.showLeaderboards(
        iOSLeaderboardID: id,
        timeScope: today ? gs.TimeScope.today : gs.TimeScope.allTime,
      );

  @override
  Future<void> showAll() => gs.Leaderboards.showLeaderboards();
}

/// iPhone 的 Game Center 排行榜。
///
/// 開 App 時呼叫 [signIn]：已登入 Game Center 的玩家不會看到任何畫面，沒登入的才會跳出系統登入提示
/// （玩家按取消後，系統之後就不會再主動跳）。沒登入時送分數直接略過，不影響遊戲；
/// 按排行榜按鈕時才再請玩家登入，登入後補送手機裡記的最高分。
class GameCenterLeaderboardService implements LeaderboardService {
  GameCenterLeaderboardService({
    required this.bestScores,
    this.backend = const GamesServicesBackend(),
    this.ids = gameCenterLeaderboardIds,
  });

  final GameCenterBackend backend;
  final Map<Leaderboard, String> ids;

  /// 手機裡記的最高分（大胃王歷史最高、今天的每日挑戰、撈金魚最高得分、攤位累計收入），登入後補送。
  final Map<Leaderboard, int> Function() bestScores;

  bool _signedIn = false;
  Future<bool>? _signingIn;

  bool get signedIn => _signedIn;

  @override
  bool get available => true;

  /// 登入 Game Center；同時間只會跑一次。失敗（玩家取消、沒網路）回傳 false，不丟錯誤。
  Future<bool> signIn() {
    if (_signedIn) return Future.value(true);
    return _signingIn ??= _doSignIn().whenComplete(() => _signingIn = null);
  }

  Future<bool> _doSignIn() async {
    try {
      _signedIn = await backend.signIn();
    } catch (e) {
      debugPrint('Game Center sign-in failed: $e');
      _signedIn = false;
    }
    if (_signedIn) {
      for (final entry in bestScores().entries) {
        if (entry.value > 0) await submit(entry.key, entry.value);
      }
    }
    return _signedIn;
  }

  @override
  Future<void> submit(Leaderboard board, int score) async {
    if (!_signedIn) return;
    // 不等網路回應，結算畫面才不會卡住
    unawaited(Future.sync(() => backend.submit(ids[board]!, score)).catchError((Object e) {
      debugPrint('Game Center submit failed: $e');
    }));
  }

  @override
  Future<void> show(Leaderboard board) async {
    if (!await signIn()) return;
    try {
      await backend.show(ids[board]!, today: board == Leaderboard.daily);
    } catch (e) {
      debugPrint('Game Center show failed: $e');
    }
  }

  @override
  Future<void> showAll() async {
    if (!await signIn()) return;
    try {
      await backend.showAll();
    } catch (e) {
      debugPrint('Game Center show all failed: $e');
    }
  }
}
