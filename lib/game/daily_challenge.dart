import 'endless_game.dart';
import 'matching_game.dart' show MatchingGame;
import '../l10n/l10n.dart';

/// 每日挑戰：一天只能玩一次，每個人同一盤牌、同樣 [dailyTurnLimit] 翻，翻完就結束，比的是誰算得準。
/// 為了公平，不能用裝備加成（算盤只加金幣，照樣有效）、道具和偷看。

/// 每日挑戰有幾翻（翻兩張算一翻）。一翻約 2～3 秒，加上翻牌記憶，一輪約 2～3 分鐘。
const dailyTurnLimit = 40;

/// 每天輪替的特殊規則。
enum DailyRule {
  comboRush('🔥'),
  quickEye('⚡'),
  clearFeast('🎆'),
  noBoss('🏖️'),
  feverDay('😋');

  const DailyRule(this.emoji);

  final String emoji;

  String get label => switch (this) {
        DailyRule.comboRush => l10n.challenge01,
        DailyRule.quickEye => l10n.challenge03,
        DailyRule.clearFeast => l10n.challenge05,
        DailyRule.noBoss => l10n.challenge07,
        DailyRule.feverDay => l10n.challenge09,
      };

  String get description => switch (this) {
        DailyRule.comboRush => l10n.challenge02,
        DailyRule.quickEye => l10n.challenge04,
        DailyRule.clearFeast => l10n.challenge06,
        DailyRule.noBoss => l10n.challenge08,
        DailyRule.feverDay => l10n.challenge10,
      };

  String get title => '$emoji $label';

  /// 連擊上限。
  int get comboCap => this == comboRush ? MatchingGame.defaultComboCap * 2 : MatchingGame.defaultComboCap;

  /// 全部吃光的獎勵倍率。
  double get clearBonusMultiplier => this == clearFeast ? 3 : 1;

  /// 連續配對幾組進入大胃王時間。
  int get feverAt => this == feverDay ? 3 : EndlessGame.feverAt;

  bool get bossHints => this != noBoss;

  /// 每一波翻開讓玩家記的秒數；null 表示照一般的規則。
  int? get previewSeconds => this == quickEye ? 1 : null;
}

/// 某一天的規則：照日期輪流，每個人同一天拿到同一條。
DailyRule dailyRuleFor(DateTime day) {
  final days = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(2026)).inDays;
  return DailyRule.values[days % DailyRule.values.length];
}

/// 連續挑戰天數的成就門檻（成就頁領獎，30 天送限定卡背）。
const dailyStreakTargets = [3, 7, 14, 30];
