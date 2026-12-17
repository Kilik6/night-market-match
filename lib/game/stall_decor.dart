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

/// 攤位裝潢：用金幣買，永久擁有，只有美觀、不影響收入。enum 的 name 會寫進存檔，上架後不要改。
/// 圖片由 tools/make_stall_decor.swift 產生。
enum StallDecor {
  signWood(DecorSlot.sign, 800, 'sign_wood'),
  signLightbox(DecorSlot.sign, 2000, 'sign_lightbox'),
  signNeon(DecorSlot.sign, 5000, 'sign_neon'),
  lightsFlags(DecorSlot.lights, 600, 'lights_flags'),
  lightsLantern(DecorSlot.lights, 1500, 'lights_lantern'),
  lightsStar(DecorSlot.lights, 2500, 'lights_star'),
  kumquat(DecorSlot.ornament, 1000, 'orn_kumquat'),
  luckyCat(DecorSlot.ornament, 3000, 'orn_cat'),
  gacha(DecorSlot.ornament, 6000, 'orn_gacha');

  const StallDecor(this.slot, this.price, this._file);

  final DecorSlot slot;
  final int price;
  final String _file;

  String get image => 'assets/decor/$_file.png';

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
      };
}
