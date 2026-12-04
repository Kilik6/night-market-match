import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'progress_store.dart';

/// 跳出評分提示的時機（都是玩家心情好的時候）。
enum ReviewMoment {
  /// 夜市大胃王打破自己的最高紀錄。
  endlessRecord,

  /// 夜市走透透某一攤第一次拿到三顆星。
  threeStars,

  /// 連續簽到第 7 天。
  checkInStreak,
}

/// 系統的評分視窗，測試時可以換掉。
abstract class ReviewService {
  /// 系統能不能跳評分視窗。
  Future<bool> isAvailable();

  /// 請系統跳評分視窗。系統會自己決定要不要真的顯示（Apple 每年最多 3 次）。
  Future<void> requestReview();
}

/// Apple／Google 官方的 App 內評分視窗。
class InAppReviewService implements ReviewService {
  const InAppReviewService();

  @override
  Future<bool> isAvailable() => InAppReview.instance.isAvailable();

  @override
  Future<void> requestReview() => InAppReview.instance.requestReview();
}

/// 決定什麼時候請玩家評分。
///
/// - 只在 [ReviewMoment] 這些時機問，而且呼叫的地方要確保剛剛沒有播廣告、沒有輸掉。
/// - 安裝（第一次開到這個版本）後至少 [minDays] 天，玩過至少 [minRounds] 局。
/// - 每個 App 版本最多問一次。
/// - 不先問「喜不喜歡」再決定要不要導去評分，也不拿獎勵換評分（Apple、Google 都不允許）。
class ReviewPrompter {
  ReviewPrompter({
    required this.store,
    this.service = const InAppReviewService(),
    Future<String> Function()? appVersion,
  }) : _appVersion = appVersion ?? _platformVersion;

  static const minDays = 3;
  static const minRounds = 5;

  final ProgressStore store;
  final ReviewService service;
  final Future<String> Function() _appVersion;

  static Future<String> _platformVersion() async => (await PackageInfo.fromPlatform()).version;

  /// 開 App 時呼叫，記下第一次開的時間。
  void markSeen() => store.reviewFirstSeen;

  /// 玩過的局數：大胃王的輪數加上走透透過了幾攤。
  int get roundsPlayed => store.endlessRounds + store.levelsCleared;

  /// 條件都符合就請系統跳評分視窗，回傳有沒有請求。不會丟出錯誤。
  Future<bool> maybeAsk(ReviewMoment moment) async {
    try {
      final days = store.now.difference(store.reviewFirstSeen).inDays;
      if (days < minDays || roundsPlayed < minRounds) return false;
      final version = await _appVersion();
      if (store.reviewAskedVersion == version) return false;
      if (!await service.isAvailable()) return false;
      await store.setReviewAskedVersion(version);
      await service.requestReview();
      return true;
    } catch (e) {
      debugPrint('評分提示失敗（$moment）：$e');
      return false;
    }
  }
}
