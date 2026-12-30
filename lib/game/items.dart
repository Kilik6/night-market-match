import '../l10n/l10n.dart';

/// 道具：用金幣購買，帶進關卡使用，用一次少一個。每局每種限用一次。
/// 價格約是一關收入的一半（走透透一關最多 400 枚，看廣告翻倍）。
/// enum 的 name 會寫進存檔，上架後不要改。
enum ItemType {
  magnifier('🔍', 250),
  hourglass('⏳', 300),
  charm('🧧', 200),
  luckyCat('🐱', 600);

  const ItemType(this.emoji, this.price);

  final String emoji;
  String get label => switch (this) {
        ItemType.magnifier => l10n.item01,
        ItemType.hourglass => l10n.item03,
        ItemType.charm => l10n.item05,
        ItemType.luckyCat => l10n.item07,
      };
  String get description => switch (this) {
        ItemType.magnifier => l10n.item02,
        ItemType.hourglass => l10n.item04,
        ItemType.charm => l10n.item06,
        ItemType.luckyCat => l10n.item08,
      };
  final int price;
}

/// 撈金魚的道具：開局前選一個，第一次放下紙網時用掉。用了道具的那一局不送排行榜。
/// 價格比用了多賺的金幣（一局約 65）還高，是拿來衝紀錄的，不會變成刷金幣的方法。
/// enum 的 name 會寫進存檔，上架後不要改。
enum FishItem {
  /// 這一局多 1 支紙網。
  spareNet('🥅', 150),

  /// 這一局紙網比較耐用（耗損 × [GoldfishGame.thickWear]）。
  thickNet('🛡️', 120),

  /// 魚飼料：撒在第一次放下紙網的地方，[GoldfishGame.feedSeconds] 秒內魚會游過來、不怕紙網。
  feed('🍙', 120),

  /// 補網膠帶：這一局紙網第一次要破時補回 [GoldfishGame.patchPaper]。
  patch('🩹', 150),

  /// 招財燈：這一局稀有魚出現的機會 × [GoldfishGame.luckyRare]。
  luckyLamp('🏮', 200);

  const FishItem(this.emoji, this.price);

  final String emoji;
  final int price;
  String get label => switch (this) {
        FishItem.spareNet => l10n.item26,
        FishItem.thickNet => l10n.item28,
        FishItem.feed => l10n.fishItemFeed,
        FishItem.patch => l10n.fishItemPatch,
        FishItem.luckyLamp => l10n.fishItemLucky,
      };
  String get description => switch (this) {
        FishItem.spareNet => l10n.item27,
        FishItem.thickNet => l10n.item29,
        FishItem.feed => l10n.fishItemFeedDesc,
        FishItem.patch => l10n.fishItemPatchDesc,
        FishItem.luckyLamp => l10n.fishItemLuckyDesc,
      };

  /// 開局道具鈕下面的短名稱。
  String get shortLabel => switch (this) {
        FishItem.spareNet => l10n.fishItemShortSpare,
        FishItem.thickNet => l10n.item28,
        FishItem.feed => l10n.fishItemFeed,
        FishItem.patch => l10n.fishItemPatch,
        FishItem.luckyLamp => l10n.fishItemLucky,
      };

  /// 開局用掉時跳出來的字。
  String get usedText => switch (this) {
        FishItem.spareNet => l10n.fish28,
        FishItem.thickNet => l10n.fish29,
        FishItem.feed => l10n.fishItemFeedUsed,
        FishItem.patch => l10n.fishItemPatchUsed,
        FishItem.luckyLamp => l10n.fishItemLuckyUsed,
      };
}

/// 裝備：用金幣升級，效果永久有效。enum 的 name 會寫進存檔，上架後不要改。
enum GearType {
  hat('🧢', [2000, 4000, 7000], tourOnly: true),
  abacus('🧮', [2000, 4000, 7000]),
  cart('🛒', [3000, 8000], endlessOnly: true),
  glasses('👓', [2500, 5000, 8000]),
  lunchBag('🍱', [3000, 9000], endlessOnly: true),
  backpack('🎒', [2000, 4500, 8000], endlessOnly: true),
  favor('🧧', [2500, 6000], endlessOnly: true);

  const GearType(this.emoji, this.costs, {this.endlessOnly = false, this.tourOnly = false});

  final String emoji;

  String get label => switch (this) {
        GearType.hat => l10n.item09,
        GearType.abacus => l10n.item10,
        GearType.cart => l10n.item11,
        GearType.glasses => l10n.item12,
        GearType.lunchBag => l10n.item13,
        GearType.backpack => l10n.item14,
        GearType.favor => l10n.item15,
      };

  /// 只在夜市大胃王有效果。
  final bool endlessOnly;

  /// 只在夜市走透透有效果（大胃王沒有時間限制，加時間的裝備沒用）。
  final bool tourOnly;

  /// 商店和說明裡的限定標示。
  String get modeTag => endlessOnly ? l10n.item16 : (tourOnly ? l10n.item17 : '');

  /// 每一級的升級費用，長度就是最高等級。
  final List<int> costs;

  int get maxLevel => costs.length;

  /// 目前等級的效果說明。
  String effect(int level) => switch (this) {
        GearType.hat => l10n.item18(level * 2),
        GearType.abacus => l10n.item19(level * 10),
        GearType.cart => l10n.item20(5 + level),
        GearType.glasses => l10n.item21(GearEffects.previewBonusSeconds(level)),
        GearType.lunchBag => level >= 2 ? l10n.item22 : l10n.item23,
        GearType.backpack => l10n.item24(level * 10),
        GearType.favor => l10n.item25(GearEffects.bossHintCooldownCut(level)),
      };
}

/// 把裝備等級換算成遊戲數值。
abstract final class GearEffects {
  static int bonusSeconds(int hatLevel) => hatLevel * 2;
  static double coinMultiplier(int abacusLevel) => 1 + abacusLevel * 0.1;
  static int comboCap(int cartLevel) => 5 + cartLevel;

  /// 老花眼鏡：開局翻牌記憶多幾秒。
  static int previewBonusSeconds(int glassesLevel) => glassesLevel;

  /// 保溫便當袋 Lv.1 起：翻錯時連擊只少 1 段，不會歸零。
  static bool comboKeepOnMiss(int lunchBagLevel) => lunchBagLevel >= 1;

  /// 保溫便當袋 Lv.2：每局第一次翻錯完全不扣連擊。
  static bool firstMissForgiven(int lunchBagLevel) => lunchBagLevel >= 2;

  /// 大胃王背包：清桌獎勵倍率。
  static double clearBonusMultiplier(int backpackLevel) => 1 + backpackLevel * 0.1;

  /// 老闆的人情：老闆提示的冷卻少幾組。
  static int bossHintCooldownCut(int favorLevel) => favorLevel;
}
