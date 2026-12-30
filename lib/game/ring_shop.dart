import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// 套圈圈攤賣的東西：一次性道具、永久裝備、圈圈造型。enum 的 name 和造型 id 會寫進存檔，上架後不要改。

/// 套圈圈的道具：開局前選（可以兩種一起用），丟出第一個圈圈時用掉。沒有的話一局可以看一次廣告領一個。
enum RingItem {
  /// 這局多 [extraCount] 個圈圈。
  extraRings('⭕', 150),

  /// 大圈圈：這局套中的範圍大 [bigScale] 倍，圈圈也畫大一點。
  bigRing('🛟', 120);

  const RingItem(this.emoji, this.price);
  final String emoji;
  final int price;

  static const extraCount = 3;
  static const bigScale = 1.3;

  String get label => switch (this) {
        RingItem.extraRings => l10n.ringItemExtra,
        RingItem.bigRing => l10n.ringItemBig,
      };

  String get description => switch (this) {
        RingItem.extraRings => l10n.ringItemExtraDesc(extraCount),
        RingItem.bigRing => l10n.ringItemBigDesc,
      };

  String get usedText => switch (this) {
        RingItem.extraRings => l10n.ringItemExtraUsed(extraCount),
        RingItem.bigRing => l10n.ringItemBigUsed,
      };
}

/// 套圈圈的裝備：用金幣升級，永久有效。
/// 一局只有 5 個圈圈，多一個就是多兩成，所以圈圈袋只有兩級。套圈圈本來賺得比較少，全部升滿大約多四成半，
/// 一局還是比射氣球少。
enum RingGear {
  /// 穩手護腕：每級丟出去的亂偏少 [steadyStep]。
  steadyHand('🎋', [2000, 4500, 8000]),

  /// 圈圈袋：每級每局多一個圈圈。
  ringBag('🎒', [4000, 9000]);

  const RingGear(this.emoji, this.costs);
  final String emoji;

  /// 每一級的升級費用，長度就是最高等級。
  final List<int> costs;
  int get maxLevel => costs.length;

  static const steadyStep = 0.25;

  /// 穩手護腕 [level] 級時亂偏的倍數。
  static double wobbleScale(int level) => 1 - steadyStep * level;

  String get label => switch (this) {
        RingGear.steadyHand => l10n.ringGearSteady,
        RingGear.ringBag => l10n.ringGearBag,
      };

  /// [level] 級的效果說明。
  String effect(int level) => switch (this) {
        RingGear.steadyHand => l10n.ringGearSteadyEffect((steadyStep * level * 100).round()),
        RingGear.ringBag => l10n.ringGearBagEffect(level),
      };
}

/// 圈圈造型：裝備中的造型讓套圈圈賺的金幣多 [perkPercent]%（只加玩出來的）。[colors] 是一局裡圈圈輪流用的顏色。
class RingSkin {
  const RingSkin({required this.id, required this.price, required this.perkPercent, required this.colors});

  /// 存檔用的識別碼，上架後不要改。
  final String id;
  final int price;
  final int perkPercent;
  final List<Color> colors;

  String get name => switch (id) {
        'bamboo' => l10n.ringSkinBamboo,
        'gold' => l10n.ringSkinGold,
        'neon' => l10n.ringSkinNeon,
        _ => l10n.ringSkinClassic,
      };

  Color colorOf(int n) => colors[n % colors.length];
}

const defaultRingSkinId = 'classic';

const ringSkins = [
  RingSkin(id: defaultRingSkinId, price: 0, perkPercent: 0, colors: [
    Color(0xFFE5473B),
    Color(0xFF3F8FD6),
    Color(0xFFF2C230),
    Color(0xFF3FAE5A),
    Color(0xFFFF8FB8),
  ]),
  RingSkin(id: 'bamboo', price: 1500, perkPercent: 5, colors: [
    Color(0xFFC9A15A),
    Color(0xFFB08440),
    Color(0xFFD8B677),
  ]),
  RingSkin(id: 'gold', price: 3000, perkPercent: 8, colors: [
    Color(0xFFF2C230),
    Color(0xFFE0A820),
    Color(0xFFFFD95A),
  ]),
  RingSkin(id: 'neon', price: 5000, perkPercent: 12, colors: [
    Color(0xFF2EF2E2),
    Color(0xFFFF4FD8),
    Color(0xFFB6FF3B),
    Color(0xFFFFB13B),
    Color(0xFF8A6CFF),
  ]),
];

RingSkin ringSkinById(String id) => ringSkins.firstWhere((s) => s.id == id, orElse: () => ringSkins.first);
