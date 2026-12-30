import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'balloon_game.dart';

/// 射氣球攤賣的東西：一次性道具、永久裝備、飛鏢造型。enum 的 name 和造型 id 會寫進存檔，上架後不要改。

/// 射氣球的道具：開局前選（可以兩種一起用），射出第一支飛鏢時用掉。
/// 價格比用了多賺的金幣（一局一般約 50）還高，是拿來衝紀錄、玩得爽的，不會變成刷金幣的方法。
/// 沒有的話一局可以看一次廣告領一個（跟撈金魚一樣）。
enum BalloonItem {
  /// 這局多 [extraDarts] 支飛鏢。
  extraDarts('🎯', 150),

  /// 準星：這局命中範圍大 [scopeHitScale] 倍，飛鏢飛的時候顯示落點。
  scope('🔭', 120);

  const BalloonItem(this.emoji, this.price);
  final String emoji;
  final int price;

  static const extraDartsCount = 3;
  static const scopeHitScale = BalloonItemRules.scopeHitScale;

  String get label => switch (this) {
        BalloonItem.extraDarts => l10n.balloonItemDarts,
        BalloonItem.scope => l10n.balloonItemScope,
      };

  String get description => switch (this) {
        BalloonItem.extraDarts => l10n.balloonItemDartsDesc(extraDartsCount),
        BalloonItem.scope => l10n.balloonItemScopeDesc,
      };
}

/// 射氣球的裝備：用金幣升級，永久有效。全部升滿一局大約多賺兩成，要玩一百多局才回本，是長期目標。
enum BalloonGear {
  /// 輕量飛鏢：每級飛鏢飛行時間少 [lightStep]（比較好預判）。
  lightDart('🪶', [2000, 4500, 8000]),

  /// 鏢袋：每級每局多一支飛鏢。
  dartBag('🎒', [3000, 7000, 12000]);

  const BalloonGear(this.emoji, this.costs);
  final String emoji;

  /// 每一級的升級費用，長度就是最高等級。
  final List<int> costs;
  int get maxLevel => costs.length;

  static const lightStep = 0.15;

  /// 輕量飛鏢 [level] 級時飛行時間的倍數。
  static double flightScale(int level) => 1 - lightStep * level;

  String get label => switch (this) {
        BalloonGear.lightDart => l10n.balloonGearLight,
        BalloonGear.dartBag => l10n.balloonGearBag,
      };

  /// [level] 級的效果說明。
  String effect(int level) => switch (this) {
        BalloonGear.lightDart => l10n.balloonGearLightEffect((lightStep * level * 100).round()),
        BalloonGear.dartBag => l10n.balloonGearBagEffect(level),
      };
}

/// 飛鏢造型：跟卡背一樣，裝備中的造型讓射氣球賺的金幣多 [perkPercent]%（只加玩出來的，不加分數）。
class DartSkin {
  const DartSkin({
    required this.id,
    required this.price,
    required this.perkPercent,
    required this.shaft,
    required this.fins,
    this.tip = const Color(0xFF9AA4AE),
    this.flame = false,
  });

  /// 存檔用的識別碼，上架後不要改。
  final String id;
  final int price;
  final int perkPercent;

  /// 桿子的顏色。
  final Color shaft;

  /// 羽毛的顏色（不只一個就畫成彩色條紋）。
  final List<Color> fins;
  final Color tip;

  /// 尾巴有火焰。
  final bool flame;

  String get name => switch (id) {
        'bamboo' => l10n.dartSkinBamboo,
        'rainbow' => l10n.dartSkinRainbow,
        'flame' => l10n.dartSkinFlame,
        _ => l10n.dartSkinClassic,
      };
}

const defaultDartSkinId = 'classic';

const dartSkins = [
  DartSkin(
    id: defaultDartSkinId,
    price: 0,
    perkPercent: 0,
    shaft: Color(0xFFC0392B),
    fins: [Color(0xFFF2C230)],
  ),
  DartSkin(
    id: 'bamboo',
    price: 1500,
    perkPercent: 5,
    shaft: Color(0xFFC9A15A),
    fins: [Color(0xFF6FA84B)],
    tip: Color(0xFF8A6A3A),
  ),
  DartSkin(
    id: 'rainbow',
    price: 3000,
    perkPercent: 8,
    shaft: Color(0xFF7A4FD6),
    fins: [Color(0xFFE5473B), Color(0xFFF2C230), Color(0xFF3FAE5A), Color(0xFF3F8FD6)],
  ),
  DartSkin(
    id: 'flame',
    price: 5000,
    perkPercent: 12,
    shaft: Color(0xFF2B2B33),
    fins: [Color(0xFFFF7A2F)],
    tip: Color(0xFFFFD43B),
    flame: true,
  ),
];

DartSkin dartSkinById(String id) => dartSkins.firstWhere((s) => s.id == id, orElse: () => dartSkins.first);
