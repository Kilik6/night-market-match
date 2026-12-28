import 'dart:math';

import 'package:flutter/material.dart';
import '../l10n/l10n.dart';

/// 卡背的底紋。紅燈籠維持單色（[plain]），其他每款各有一種呼應主題的花紋。
enum CardPattern {
  plain,
  lattice,
  stars,
  mahjong,
  poke,
  waves,
  confetti,
  rings,
  checker,
  map,
  rays,
  chevron,
  pinstripe,
  sparkle,
  pearls,
  bursts,
  stripes,
  pegs,
  capsules,
  neon,
}

/// 卡背中間用程式畫的圖案（沒有合適 emoji 時用），畫法在 card_mark_art.dart。
enum MarkArt {
  friedChicken,
  pinball,
  clawMachine,
  neonHeart;

  /// 整台機台（彈珠台、娃娃機）畫大一點，不放在圓形徽章裡。
  bool get standalone => this == pinball || this == clawMachine;
}

/// 卡背加成作用在哪一種玩出來的金幣（[all] 是全部）。enum 的 name 會用在文字裡。
/// [pinball]、[claw] 是之後要開的彈珠台攤、夾娃娃攤，攤位還沒做好前沒有金幣來源，不會加。
enum SkinPerk { tour, endless, daily, goldfish, stall, stallOrder, pinball, claw, all }

/// 卡背加成：裝備中的卡背有自己的加成，另外每多擁有一款卡背（預設的紅燈籠不算）全部再多 [perOwned]%，最多 [collectionCap]%。
/// 只加玩出來的金幣（走透透、大胃王、每日挑戰、撈金魚、攤位收入、點餐小費），不加分數，排行榜不受影響。
abstract final class SkinBonusRules {
  static const perOwned = 1;
  static const collectionCap = 20;

  /// 擁有 [owned] 款卡背（含預設）時的收藏加成。
  static int collection(int owned) => min(collectionCap, max(0, owned - 1) * perOwned);
}

/// 卡背造型：用金幣在商店解鎖，部分只能靠成就或新手禮包取得。裝備中的卡背有 [perk] 加成。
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
    this.perk = SkinPerk.all,
    this.perkPercent = 0,
    this.art,
    this.upcoming = false,
    this.stallLevel,
    this.seasonOnly = false,
  });

  /// 賽季限定：大胃王本季達到門檻才拿得到，不能用金幣買（哪一季看 [Season.ofSkin]）。
  final bool seasonOnly;

  /// 攤車要升到幾級才能買（鹹酥雞 Lv.4、霓虹招牌 Lv.10）；null 是不用。已經擁有的不受影響。
  final int? stallLevel;

  /// 跟之後要開的遊戲攤綁在一起的卡背（彈珠台、夾娃娃）：攤位開張前買不到，商店顯示「即將開張」；
  /// 開張後改成玩那一攤達成特定條件解鎖。
  final bool upcoming;

  /// 中間改畫這個圖案（[mark] 只當作文字說明）。
  final MarkArt? art;

  /// 裝備時哪一種金幣多 [perkPercent]%（0 是沒有加成）。
  final SkinPerk perk;
  final int perkPercent;

  /// 裝備時對 [p] 這種金幣有幾 % 加成。
  int perkFor(SkinPerk p) => perk == SkinPerk.all || perk == p ? perkPercent : 0;

  /// 「走透透 +5%」這樣的效果說明；沒有加成是 null。
  String? get perkLabel => perkPercent > 0 ? l10n.skinPerk(perk.name, perkPercent) : null;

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
  bool get buyable => !achievementOnly && !packOnly && !upcoming && !seasonOnly;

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
    perk: SkinPerk.tour,
    perkPercent: 5,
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
    perk: SkinPerk.daily,
    perkPercent: 10,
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
    perk: SkinPerk.tour,
    perkPercent: 10,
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
    perk: SkinPerk.stall,
    perkPercent: 10,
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
    perk: SkinPerk.goldfish,
    perkPercent: 10,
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
    perk: SkinPerk.endless,
    perkPercent: 8,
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
    perk: SkinPerk.stallOrder,
    perkPercent: 10,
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
    perk: SkinPerk.all,
    perkPercent: 6,
  ),
  CardSkin(
    id: 'milk_tea',
    name: l10n.skinBoba,
    price: 1500,
    base: Color(0xFFC8915A),
    edge: Color(0xFFF3E0C7),
    mark: '🧋',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    pattern: CardPattern.pearls,
    perk: SkinPerk.endless,
    perkPercent: 5,
  ),
  CardSkin(
    id: 'fireworks',
    name: l10n.skinFireworks,
    price: 2500,
    base: Color(0xFF14183A),
    edge: Color(0xFFFF6FB5),
    mark: '🎆',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    pattern: CardPattern.bursts,
    perk: SkinPerk.daily,
    perkPercent: 6,
  ),
  CardSkin(
    id: 'fried_chicken',
    name: l10n.skinFriedChicken,
    price: 8000,
    stallLevel: 4,
    base: Color(0xFFD7332B),
    edge: Color(0xFFFFF1D6),
    mark: l10n.skinFriedChicken,
    markColor: Color(0xFFFBF1DC),
    art: MarkArt.friedChicken,
    pattern: CardPattern.stripes,
    perk: SkinPerk.stallOrder,
    perkPercent: 12,
  ),
  CardSkin(
    id: 'pinball',
    name: l10n.skinPinball,
    price: 0,
    upcoming: true,
    base: Color(0xFF0E5E6F),
    edge: Color(0xFFFFD43B),
    mark: l10n.skinPinball,
    markColor: Color(0xFFFFD43B),
    art: MarkArt.pinball,
    pattern: CardPattern.pegs,
    perk: SkinPerk.pinball,
    perkPercent: 12,
  ),
  CardSkin(
    id: 'claw',
    name: l10n.skinClaw,
    price: 0,
    upcoming: true,
    base: Color(0xFFF59BC2),
    edge: Color(0xFFFFE3F0),
    mark: l10n.skinClaw,
    markColor: Color(0xFFFBF1DC),
    art: MarkArt.clawMachine,
    pattern: CardPattern.capsules,
    perk: SkinPerk.claw,
    perkPercent: 15,
  ),
  CardSkin(
    id: 'neon',
    name: l10n.skinNeon,
    price: 20000,
    stallLevel: 10,
    base: Color(0xFF120B24),
    edge: Color(0xFF39E6FF),
    mark: l10n.skinNeon,
    markColor: Color(0xFFFF4FD8),
    art: MarkArt.neonHeart,
    pattern: CardPattern.neon,
    perk: SkinPerk.all,
    perkPercent: 8,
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
    perk: SkinPerk.stall,
    perkPercent: 5,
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
    perk: SkinPerk.tour,
    perkPercent: 6,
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
    perk: SkinPerk.all,
    perkPercent: 4,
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
    perk: SkinPerk.stallOrder,
    perkPercent: 6,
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
    perk: SkinPerk.daily,
    perkPercent: 6,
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
    perk: SkinPerk.endless,
    perkPercent: 6,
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
    perk: SkinPerk.goldfish,
    perkPercent: 6,
  ),
  CardSkin(
    id: 'food_critic',
    name: l10n.skinGourmet,
    price: 0,
    base: Color(0xFF7A2E1F),
    edge: Color(0xFFF7C873),
    mark: '🥢',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    achievementOnly: true,
    pattern: CardPattern.lattice,
    perk: SkinPerk.all,
    perkPercent: 4,
  ),
  CardSkin(
    id: 'fish_master',
    name: l10n.skinFishMaster,
    price: 0,
    base: Color(0xFF1E6E9E),
    edge: Color(0xFFFFD27A),
    mark: '🐠',
    markColor: Color(0xFFFBF1DC),
    markScale: emojiMarkScale,
    achievementOnly: true,
    pattern: CardPattern.waves,
    perk: SkinPerk.goldfish,
    perkPercent: 12,
  ),
  // 2027 年 1 月賽季限定（大胃王本季 20 萬分）
  CardSkin(
    id: 'season_2027_01',
    name: l10n.skinSeason202701,
    price: 0,
    base: Color(0xFFB3121B),
    edge: Color(0xFFFFD43B),
    mark: l10n.skinSeason202701Mark,
    markColor: Color(0xFFFFD43B),
    pattern: CardPattern.rays,
    perk: SkinPerk.endless,
    perkPercent: 8,
    seasonOnly: true,
  ),
  // 2027 年 2 月賽季限定（大胃王本季 20 萬分）
  CardSkin(
    id: 'season_2027_02',
    name: l10n.skinSeason202702,
    price: 0,
    base: Color(0xFF3B2A7A),
    edge: Color(0xFFFFB6D9),
    mark: l10n.skinSeason202702Mark,
    markColor: Color(0xFFFFE9A8),
    pattern: CardPattern.sparkle,
    perk: SkinPerk.endless,
    perkPercent: 8,
    seasonOnly: true,
  ),
];

CardSkin skinById(String id) => cardSkins.firstWhere((s) => s.id == id, orElse: () => cardSkins.first);
