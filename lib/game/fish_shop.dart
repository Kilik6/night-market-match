import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// 撈金魚攤賣的永久裝備和網框造型（一次性道具是 [FishItem]）。enum 的 name 和造型 id 會寫進存檔，上架後不要改。

/// 撈金魚的裝備：用金幣升級，永久有效。全部升滿一局大約多賺兩到四成，是長期目標。
enum FishGear {
  /// 輕巧網框：每級嚇跑魚的距離少 [calmStep]。
  calmFrame('🍃', [2000, 4500, 8000]),

  /// 大網框：每級網子大 [bigStep]。
  bigFrame('⭕', [3000, 7000, 12000]),

  /// 防水紙：每級紙網耗損少 [waterproofStep]。
  waterproof('📜', [2500, 5000, 9000]);

  const FishGear(this.emoji, this.costs);
  final String emoji;

  /// 每一級的升級費用，長度就是最高等級。
  final List<int> costs;
  int get maxLevel => costs.length;

  static const calmStep = 0.06;
  static const bigStep = 0.08;
  static const waterproofStep = 0.04;

  /// 輕巧網框 [level] 級時嚇跑距離的倍數。
  static double scareScale(int level) => 1 - calmStep * level;

  /// 大網框 [level] 級時網子半徑的倍數。
  static double netScale(int level) => 1 + bigStep * level;

  /// 防水紙 [level] 級時紙網耗損的倍數。
  static double wearScale(int level) => 1 - waterproofStep * level;

  String get label => switch (this) {
        FishGear.calmFrame => l10n.fishGearCalm,
        FishGear.bigFrame => l10n.fishGearBig,
        FishGear.waterproof => l10n.fishGearWaterproof,
      };

  /// [level] 級的效果說明。
  String effect(int level) => switch (this) {
        FishGear.calmFrame => l10n.fishGearCalmEffect((calmStep * level * 100).round()),
        FishGear.bigFrame => l10n.fishGearBigEffect((bigStep * level * 100).round()),
        FishGear.waterproof => l10n.fishGearWaterproofEffect((waterproofStep * level * 100).round()),
      };
}

/// 網框造型：裝備中的網框讓撈金魚賺的金幣多 [perkPercent]%（跟卡背的撈金魚加成疊加）。
class NetSkin {
  const NetSkin({
    required this.id,
    required this.price,
    required this.perkPercent,
    required this.rim,
    required this.ink,
    this.spots,
  });

  /// 存檔用的識別碼，上架後不要改。
  final String id;
  final int price;
  final int perkPercent;

  /// 網框和握把的顏色。
  final Color rim;

  /// 外圈描邊的顏色。
  final Color ink;

  /// 網框上的斑點（錦鯉框）。
  final Color? spots;

  String get name => switch (id) {
        'bamboo' => l10n.netSkinBamboo,
        'gold' => l10n.netSkinGold,
        'koi' => l10n.netSkinKoi,
        _ => l10n.netSkinClassic,
      };
}

const defaultNetSkinId = 'classic';

const netSkins = [
  NetSkin(id: defaultNetSkinId, price: 0, perkPercent: 0, rim: Color(0xFF3F8FD6), ink: Color(0xFF1D4E80)),
  NetSkin(id: 'bamboo', price: 1500, perkPercent: 5, rim: Color(0xFFC9A15A), ink: Color(0xFF6E4E22)),
  NetSkin(id: 'gold', price: 3000, perkPercent: 8, rim: Color(0xFFF2C230), ink: Color(0xFF9A6410)),
  NetSkin(
      id: 'koi',
      price: 5000,
      perkPercent: 12,
      rim: Color(0xFFFFFDF5),
      ink: Color(0xFFB0281E),
      spots: Color(0xFFE5473B)),
];

NetSkin netSkinById(String id) => netSkins.firstWhere((s) => s.id == id, orElse: () => netSkins.first);
