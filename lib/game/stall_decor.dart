import '../l10n/l10n.dart';

/// 攤位可以裝潢的位置，每個位置同時只能擺一件。enum 的 name 會寫進存檔，上架後不要改。
enum DecorSlot {
  sign,
  lights,
  ornament;

  String get label => switch (this) {
        DecorSlot.sign => l10n.stall42,
        DecorSlot.lights => l10n.stall43,
        DecorSlot.ornament => l10n.stall44,
      };

  List<StallDecor> get items => [
        for (final d in StallDecor.values)
          if (d.slot == this) d
      ];
}

/// 攤位裝潢：用金幣買，永久擁有。每件加人氣上限 [bonus]（每個位置算買過加最多的那件，換裝潢不吃虧），
/// 同一套的擺在一起另有隱藏的搭配加成（[DecorSet]）。enum 的 name 會寫進存檔，上架後不要改。
/// 圖片由 tools/make_stall_decor.swift 產生。
enum StallDecor {
  signWood(DecorSlot.sign, 800, 'sign_wood', 3),
  signLightbox(DecorSlot.sign, 2000, 'sign_lightbox', 5),
  signNeon(DecorSlot.sign, 5000, 'sign_neon', 8),
  lightsFlags(DecorSlot.lights, 600, 'lights_flags', 2),
  lightsLantern(DecorSlot.lights, 1500, 'lights_lantern', 4),
  lightsStar(DecorSlot.lights, 2500, 'lights_star', 6),
  kumquat(DecorSlot.ornament, 1000, 'orn_kumquat', 3),
  luckyCat(DecorSlot.ornament, 3000, 'orn_cat', 6),
  gacha(DecorSlot.ornament, 6000, 'orn_gacha', 10),

  /// 2027 年 1 月賽季限定（大胃王本季 10 萬分），不能用金幣買。
  lightsNewYear(DecorSlot.lights, 0, 'lights_newyear', 5),

  /// 2027 年 2 月賽季限定（大胃王本季 10 萬分），不能用金幣買。
  lightsLanternFestival(DecorSlot.lights, 0, 'lights_lantern_festival', 5);

  const StallDecor(this.slot, this.price, this._file, this.bonus);

  final DecorSlot slot;
  final int price;
  final String _file;

  /// 人氣上限加多少（%）。
  final int bonus;

  /// 屬於哪一套搭配。
  DecorSet? get set => DecorSet.values.where((s) => s.pieces.contains(this)).firstOrNull;

  String get image => 'assets/decor/$_file.png';

  /// 能不能用金幣買（賽季限定的不行，價格是 0）。
  bool get buyable => price > 0;

  String get label => switch (this) {
        StallDecor.signWood => l10n.stall49,
        StallDecor.signLightbox => l10n.stall50,
        StallDecor.signNeon => l10n.stall51,
        StallDecor.lightsFlags => l10n.stall52,
        StallDecor.lightsLantern => l10n.stall53,
        StallDecor.lightsStar => l10n.stall54,
        StallDecor.kumquat => l10n.stall55,
        StallDecor.luckyCat => l10n.stall56,
        StallDecor.gacha => l10n.stall57,
        StallDecor.lightsNewYear => l10n.decorLightsNewYear,
        StallDecor.lightsLanternFestival => l10n.decorLightsLanternFestival,
      };
}

/// 隱藏的裝潢搭配：同一套的招牌、燈串、擺飾一起擺出來，人氣上限再加。
/// 玩家擺出其中兩件才會發現這一套（名字和成員才顯示）。enum 的 name 會寫進存檔，上架後不要改。
enum DecorSet {
  oldTown([StallDecor.signWood, StallDecor.lightsLantern, StallDecor.kumquat], 5),
  fortune([StallDecor.signLightbox, StallDecor.lightsFlags, StallDecor.luckyCat], 6),
  neon([StallDecor.signNeon, StallDecor.lightsStar, StallDecor.gacha], 8);

  const DecorSet(this.pieces, this.fullBonus);

  final List<StallDecor> pieces;

  /// 三件湊齊時，在兩件的加成之外再加多少。
  final int fullBonus;

  /// 擺出兩件的加成。
  static const pairBonus = 2;

  /// 擺出 [count] 件時加多少人氣上限。
  int bonusFor(int count) => count >= pieces.length ? pairBonus + fullBonus : (count >= 2 ? pairBonus : 0);

  String get label => switch (this) {
        DecorSet.oldTown => l10n.decorSetOldTown,
        DecorSet.fortune => l10n.decorSetFortune,
        DecorSet.neon => l10n.decorSetNeon,
      };
}

/// 裝潢加的人氣上限：每個位置算買過加最多的那件，再加正在擺出來的搭配。
int decorPopularityBonus(Set<StallDecor> owned, Set<StallDecor> shown) {
  var total = 0;
  for (final slot in DecorSlot.values) {
    final best = owned.where((d) => d.slot == slot).map((d) => d.bonus);
    if (best.isNotEmpty) total += best.reduce((a, b) => a > b ? a : b);
  }
  for (final set in DecorSet.values) {
    total += set.bonusFor(set.pieces.where(shown.contains).length);
  }
  return total;
}
