import 'package:flutter/material.dart';
import '../l10n/l10n.dart';

/// 卡背的底紋。紅燈籠維持單色（[plain]），其他每款各有一種呼應主題的花紋。
enum CardPattern { plain, lattice, stars, mahjong, poke, waves, confetti, rings, checker, map, rays, chevron, pinstripe, sparkle }

/// 卡背造型：用金幣在商店解鎖，部分只能靠成就或新手禮包取得。
class CardSkin {
  const CardSkin({
    required this.id,
    required this.name,
    required this.price,
    required this.base,
    required this.edge,
    required this.mark,
    required this.markColor,
    this.achievementOnly = false,
    this.packOnly = false,
    this.markScale = 1,
    this.pattern = CardPattern.plain,
  });

  /// 存檔用的識別碼，上架後不要改。
  final String id;
  final String name;
  final int price;
  final Color base;
  final Color edge;

  /// 卡背中間的字或圖案。
  final String mark;
  final Color markColor;

  /// 只能靠成就取得，不能用金幣買。
  final bool achievementOnly;

  /// 只有買新手禮包才拿得到，不能用金幣買。
  final bool packOnly;

  /// 能不能用金幣買。
  bool get buyable => !achievementOnly && !packOnly;

  /// 卡背圖案的放大倍率。emoji 圖案四周有留白，看起來比文字小，要放大一點。
  final double markScale;

  /// 底紋。不是 [CardPattern.plain] 的卡背，中間的圖案會放在一個圓形徽章裡，花紋再花也看得清楚。
  final CardPattern pattern;
}

const defaultSkinId = 'lantern';

/// emoji 卡背圖案的放大倍率。
const emojiMarkScale = 1.75;

final cardSkins = <CardSkin>[
  CardSkin(
    id: defaultSkinId,
    name: l10n.skin01,
    price: 0,
    base: Color(0xFFE8432F),
    edge: Color(0xFFF2735F),
    mark: l10n.skin02,
    markColor: Color(0xFFFBF1DC),
  ),
  CardSkin(
    id: 'fortune',
    name: l10n.skin03,
    price: 2000,
    base: Color(0xFFD9A21B),
    edge: Color(0xFFF5CB5C),
    mark: l10n.skin04,
    markColor: Color(0xFF8A1C12),
    pattern: CardPattern.lattice,
  ),
  CardSkin(
    id: 'starry',
    name: l10n.skin05,
    price: 4000,
    base: Color(0xFF27407A),
    edge: Color(0xFF4F6DB3),
    mark: '★',
    markColor: Color(0xFFFFD873),
    pattern: CardPattern.stars,
  ),
  CardSkin(
    id: 'mahjong',
    name: l10n.skin06,
    price: 6000,
    base: Color(0xFF1F6B4A),
    edge: Color(0xFFE8D9B5),
    mark: l10n.skin07,
    markColor: Color(0xFF1E7B3C),
    pattern: CardPattern.mahjong,
  ),
  CardSkin(
    id: 'pokepoke',
    name: l10n.skin08,
    price: 9000,
    base: Color(0xFFF2B83A),
    edge: Color(0xFFE84A5F),
    mark: '🎁',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    pattern: CardPattern.poke,
  ),
  CardSkin(
    id: 'goldfish',
    name: l10n.skin09,
    price: 3000,
    base: Color(0xFF1E6FA8),
    edge: Color(0xFF5FB8E8),
    mark: '🐠',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    pattern: CardPattern.waves,
  ),
  CardSkin(
    id: 'balloon',
    name: l10n.skin10,
    price: 5000,
    base: Color(0xFFC23B6A),
    edge: Color(0xFFF08AAE),
    mark: '🎈',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    pattern: CardPattern.confetti,
  ),
  CardSkin(
    id: 'ringtoss',
    name: l10n.skin11,
    price: 7000,
    base: Color(0xFF2F7F48),
    edge: Color(0xFF5CC47E),
    mark: '🎯',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    pattern: CardPattern.rings,
  ),
  CardSkin(
    id: 'lantern_fest',
    name: l10n.skin12,
    price: 12000,
    base: Color(0xFF6E1010),
    edge: Color(0xFFFFB547),
    mark: '🏮',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    pattern: CardPattern.checker,
  ),
  CardSkin(
    id: 'grand_opening',
    name: l10n.skin13,
    price: 0,
    base: Color(0xFFB71C1C),
    edge: Color(0xFFFFD43B),
    mark: l10n.skin14,
    markColor: Color(0xFFFFD43B),
    pattern: CardPattern.lattice,
    packOnly: true,
  ),
  CardSkin(
    id: 'tour',
    name: l10n.skin15,
    price: 0,
    base: Color(0xFF1F6F8B),
    edge: Color(0xFF4FA3BF),
    mark: '🗺️',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    achievementOnly: true,
    pattern: CardPattern.map,
  ),
  CardSkin(
    id: 'god',
    name: l10n.skin16,
    price: 0,
    base: Color(0xFF1B1430),
    edge: Color(0xFFFFB547),
    mark: l10n.skin17,
    markColor: Color(0xFFFFB547),
    achievementOnly: true,
    pattern: CardPattern.rays,
  ),
  CardSkin(
    id: 'gourmet',
    name: l10n.skin18,
    price: 0,
    base: Color(0xFF9E2A1F),
    edge: Color(0xFFF5CB5C),
    mark: l10n.skin19,
    markColor: Color(0xFFFBF1DC),
    achievementOnly: true,
    pattern: CardPattern.chevron,
  ),
  CardSkin(
    id: 'moonlight',
    name: l10n.skin20,
    price: 0,
    base: Color(0xFF1F2A5C),
    edge: Color(0xFFE8D9A8),
    mark: l10n.skin21,
    markColor: Color(0xFFF5E6B8),
    achievementOnly: true,
    pattern: CardPattern.stars,
  ),
  CardSkin(
    id: 'foodking',
    name: l10n.skin22,
    price: 0,
    base: Color(0xFF4A2A6B),
    edge: Color(0xFFFFD43B),
    mark: '👑',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    achievementOnly: true,
    pattern: CardPattern.pinstripe,
  ),
  CardSkin(
    id: 'eagle_eye',
    name: l10n.skin23,
    price: 0,
    base: Color(0xFFF4A46A),
    edge: Color(0xFFFFF1D6),
    mark: '🦉',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    achievementOnly: true,
    pattern: CardPattern.sparkle,
  ),
];

CardSkin skinById(String id) => cardSkins.firstWhere((s) => s.id == id, orElse: () => cardSkins.first);
