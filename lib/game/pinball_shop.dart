import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// 彈珠台攤賣的東西：一次性道具、永久裝備、彈珠造型。enum 的 name 和造型 id 會寫進存檔，上架後不要改。

/// 彈珠台的道具：開局前選（可以兩種一起用），射出第一顆彈珠時用掉。沒有的話一局可以看一次廣告領一個。
enum PinballItem {
  /// 這局多 [extraCount] 顆彈珠。
  extraBalls('🔮', 150),

  /// 大洞口：這局台面上的洞大 [bigScale] 倍。
  bigPockets('🕳️', 120);

  const PinballItem(this.emoji, this.price);
  final String emoji;
  final int price;

  static const extraCount = 3;
  static const bigScale = 1.5;

  String get label => switch (this) {
        PinballItem.extraBalls => l10n.pinItemExtra,
        PinballItem.bigPockets => l10n.pinItemBig,
      };

  String get description => switch (this) {
        PinballItem.extraBalls => l10n.pinItemExtraDesc(extraCount),
        PinballItem.bigPockets => l10n.pinItemBigDesc,
      };

  String get usedText => switch (this) {
        PinballItem.extraBalls => l10n.pinItemExtraUsed(extraCount),
        PinballItem.bigPockets => l10n.pinItemBigUsed,
      };
}

/// 彈珠台的裝備：用金幣升級，永久有效。全部升滿一局大約多賺三成（跟射氣球升滿差不多）。
/// 一局只有 10 顆彈珠，多一顆就是多一成，所以彈珠袋只有兩級。
enum PinballGear {
  /// 磁鐵洞口：每級台面上的洞大 [magnetStep]。
  magnetPockets('🧲', [2000, 4500, 8000]),

  /// 彈珠袋：每級每局多一顆彈珠。
  ballBag('🎒', [4000, 9000]);

  const PinballGear(this.emoji, this.costs);
  final String emoji;

  /// 每一級的升級費用，長度就是最高等級。
  final List<int> costs;
  int get maxLevel => costs.length;

  static const magnetStep = 0.1;

  /// 磁鐵洞口 [level] 級時洞口大小的倍數。
  static double pocketScale(int level) => 1 + magnetStep * level;

  String get label => switch (this) {
        PinballGear.magnetPockets => l10n.pinGearMagnet,
        PinballGear.ballBag => l10n.pinGearBag,
      };

  /// [level] 級的效果說明。
  String effect(int level) => switch (this) {
        PinballGear.magnetPockets => l10n.pinGearMagnetEffect((magnetStep * level * 100).round()),
        PinballGear.ballBag => l10n.pinGearBagEffect(level),
      };
}

/// 彈珠造型：裝備中的造型讓彈珠台賺的金幣多 [perkPercent]%（跟卡背加成疊加）。
/// [colors] 是彈珠由亮到暗的漸層；[swirl] 是彈珠裡面那條彩色花紋（null 就沒有）。
class MarbleSkin {
  const MarbleSkin({
    required this.id,
    required this.price,
    required this.perkPercent,
    required this.colors,
    this.swirl,
    this.rainbow = false,
  });

  /// 存檔用的識別碼，上架後不要改。
  final String id;
  final int price;
  final int perkPercent;
  final List<Color> colors;
  final Color? swirl;

  /// 整顆畫成彩虹色。
  final bool rainbow;

  String get name => switch (id) {
        'swirl' => l10n.marbleSkinSwirl,
        'gold' => l10n.marbleSkinGold,
        'rainbow' => l10n.marbleSkinRainbow,
        _ => l10n.marbleSkinGlass,
      };
}

const defaultMarbleSkinId = 'glass';

const marbleSkins = [
  MarbleSkin(
      id: defaultMarbleSkinId,
      price: 0,
      perkPercent: 0,
      colors: [Colors.white, Color(0xFFCFD8E3), Color(0xFF7D8A99)]),
  MarbleSkin(
      id: 'swirl',
      price: 1500,
      perkPercent: 5,
      colors: [Colors.white, Color(0xFFBFE3F5), Color(0xFF5A9CC0)],
      swirl: Color(0xFFE5473B)),
  MarbleSkin(
      id: 'gold',
      price: 3000,
      perkPercent: 8,
      colors: [Color(0xFFFFF6C8), Color(0xFFF2C230), Color(0xFF9A6A10)]),
  MarbleSkin(
      id: 'rainbow',
      price: 5000,
      perkPercent: 12,
      colors: [Colors.white, Color(0xFFE8E0FF), Color(0xFF8A6CC0)],
      rainbow: true),
];

MarbleSkin marbleSkinById(String id) => marbleSkins.firstWhere((s) => s.id == id, orElse: () => marbleSkins.first);
