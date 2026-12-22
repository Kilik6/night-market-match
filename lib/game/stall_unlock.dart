import '../l10n/l10n.dart';

/// 攤位的功能照攤車等級慢慢開放，剛好在攤車換外觀（Lv.4、7、10）的時候解鎖。
/// 更新前就開過攤位的老玩家全部直接開放（[ProgressStore] 第一次載入時記下）。
/// enum 的 name 會寫進存檔，上架後不要改。
enum StallFeature {
  /// 突發事件：網紅、觀光團、警察。
  events(4),

  /// 裝潢：招牌、燈串、擺飾，加人氣上限。
  decor(7),

  /// 擂台：每週和對手比賣出份數。
  rival(10);

  const StallFeature(this.level);

  /// 攤車幾級解鎖。
  final int level;

  String get label => switch (this) {
        StallFeature.events => l10n.unlockEvents,
        StallFeature.decor => l10n.stallTabDecor,
        StallFeature.rival => l10n.stallTabRival,
      };

  /// 升到 [level] 這一級時解鎖的功能。
  static StallFeature? unlockedAt(int level) => values.where((f) => f.level == level).firstOrNull;

  /// [level] 之後下一個要解鎖的功能；全部解鎖了是 null。
  static StallFeature? nextAfter(int level) => values.where((f) => f.level > level).firstOrNull;
}
