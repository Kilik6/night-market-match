import 'package:flutter/material.dart';

import '../game/achievements.dart';
import '../game/daily_challenge.dart';
import '../game/endless_game.dart';
import '../game/goldfish_game.dart';
import '../game/items.dart';
import '../game/matching_game.dart';
import '../game/night_market_data.dart';
import '../widgets/coin.dart';
import '../widgets/game_widgets.dart';
import '../widgets/goldfish_art.dart';
import '../widgets/home_buttons.dart';
import '../widgets/howto_pics.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/wood_list.dart';
import '../l10n/l10n.dart';

/// 玩法說明：兩種模式、計分、道具、裝備、廣告獎勵。
/// 數值盡量直接引用遊戲邏輯的常數，調整規則時說明會跟著變。
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return NightScaffold(
      title: l10n.howTo01,
      titleStyle: WoodText.page,
      child: AwningBody(
          child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _Section(
            key: const ValueKey('howto_basic'),
            pics: PicStrip([
              PicPanel(
                  pic: picRow([
                    MiniCard(food: foods[0]),
                    MiniCard(food: foods[1]),
                    const Text('👀', style: TextStyle(fontSize: 22))
                  ]),
                  caption: l10n.howToPic('remember')),
              PicPanel(
                  pic: picRow([MiniCard(food: foods[0]), MiniCard(food: foods[0], mark: '✅')]),
                  caption: l10n.howToPic('same')),
              PicPanel(
                  pic: picRow([MiniCard(food: foods[0]), MiniCard(food: foods[1], mark: '❌')]),
                  caption: l10n.howToPic('different')),
            ]),
            emoji: '🃏',
            title: l10n.howTo02,
            lines: [
              l10n.howTo03(previewMemorizeSeconds),
              l10n.howTo04,
              l10n.howTo05,
            ],
          ),
          _Section(
            key: const ValueKey('howto_tour'),
            pics: Column(children: [
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: StarTimeBar()),
              const SizedBox(height: 4),
              Text(l10n.howToPic('time_stars'), textAlign: TextAlign.center, style: _bold),
              const SizedBox(height: 12),
              PicStrip([
                PicPanel(
                    pic: Column(mainAxisSize: MainAxisSize.min, children: [
                      const StarRow(3),
                      CoinText('🪙${MatchingGame.coinsPerPair(3)}', style: _bold),
                    ]),
                    caption: l10n.howToPic('stars_coins')),
                PicPanel(pic: const Text('🔓', style: TextStyle(fontSize: 30)), caption: l10n.howToPic('next_stall')),
                PicPanel(
                    pic: picRow([const Text('🏮', style: TextStyle(fontSize: 22)), MiniCard(food: foods[2])]),
                    caption: l10n.howToPic('signature')),
              ], arrows: false),
            ]),
            emoji: '🚶',
            title: l10n.howTo07,
            lines: [
              l10n.howTo08(levels.length),
              l10n.howTo09,
              l10n.howTo10,
              l10n.howTo11(MatchingGame.coinsPerPair(1), MatchingGame.coinsPerPair(2), MatchingGame.coinsPerPair(3)),
            ],
          ),
          _Section(
            key: const ValueKey('howto_endless'),
            pics: PicStrip([
              PicPanel(
                  pic: SizedBox(
                      width: 68,
                      child: Wrap(
                          spacing: 2,
                          runSpacing: 2,
                          children: [for (var i = 0; i < 8; i++) const MiniCard(width: 15)])),
                  caption: l10n.howToPic('table_full')),
              PicPanel(pic: _emojiWith('🔥', '×${EndlessGame.feverMultiplier}'), caption: l10n.howToPic('fever')),
              PicPanel(pic: _emojiWith('🧹', '+${EndlessGame.allClearBonus}'), caption: l10n.howToPic('all_clear')),
              PicPanel(pic: const Text('🧃', style: TextStyle(fontSize: 30)), caption: l10n.howToPic('revive')),
            ], arrows: false),
            emoji: '🔥',
            title: l10n.howTo12,
            lines: [
              l10n.howTo13(EndlessGame.capacity),
              l10n.howTo14,
              l10n.howTo06(EndlessGame.pointsPerMatch, EndlessGame.defaultComboCap),
              l10n.howTo15(EndlessGame.missesPerPenalty),
              l10n.howTo16(EndlessGame.feverAt, EndlessGame.feverMatches, EndlessGame.feverMultiplier),
              l10n.howTo17(EndlessGame.allClearBonus),
              l10n.howTo18(EndlessGame.bossHintAfterMisses, EndlessGame.bossHintCooldownMatches),
              l10n.howTo19(EndlessGame.reviveRemovePairs * 2),
              l10n.howTo20(EndlessGame.scorePerCoin),
            ],
          ),
          _Section(
            key: const ValueKey('howto_fish'),
            pics: PicStrip([
              PicPanel(
                  pic: picRow([const NetIcon(torn: false, size: 34), const FishSticker(FishKind.red, size: 34)]),
                  caption: l10n.howToPic('fish_scoop')),
              PicPanel(pic: const NetIcon(torn: true, size: 40), caption: l10n.howToPic('fish_tear')),
              PicPanel(
                  pic: picRow(
                      [const FishSticker(FishKind.koi, size: 36), CoinText('🪙${FishKind.koi.coins}', style: _bold)]),
                  caption: l10n.howToPic('fish_rare')),
            ]),
            emoji: '🐟',
            title: l10n.street05,
            lines: [
              l10n.howToFish1,
              l10n.howToFish2(GoldfishGame.netCount, GoldfishGame.roundSeconds.round()),
              l10n.howToFish3,
              l10n.howToFish4(FishKind.red.coins, FishKind.calico.coins, FishKind.black.coins, FishKind.gold.coins),
            ],
          ),
          _Section(
            key: const ValueKey('howto_items'),
            pics: PicStrip([for (final type in ItemType.values) _emojiPanel(type.emoji, type.label)], arrows: false),
            emoji: '🎒',
            title: l10n.howTo21,
            lines: [
              for (final type in ItemType.values) l10n.howTo22(type.emoji, type.label, type.description),
              l10n.howTo23,
            ],
          ),
          _Section(
            key: const ValueKey('howto_gear'),
            pics: Wrap(
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                for (final type in GearType.values) SizedBox(width: 74, child: _emojiPanel(type.emoji, type.label)),
              ],
            ),
            emoji: '🛠️',
            title: l10n.howTo24,
            lines: [
              l10n.howTo25,
              l10n.howTo26(GearType.hat.emoji, GearType.hat.label, GearType.hat.modeTag, GearEffects.bonusSeconds(1)),
              l10n.howTo27(
                  GearType.abacus.emoji, GearType.abacus.label, ((GearEffects.coinMultiplier(1) - 1) * 100).round()),
              l10n.howTo28(GearType.cart.emoji, GearType.cart.label, GearEffects.comboCap(1) - GearEffects.comboCap(0)),
              l10n.howTo29(GearType.glasses.emoji, GearType.glasses.label, GearEffects.previewBonusSeconds(1)),
              l10n.howTo30(GearType.lunchBag.emoji, GearType.lunchBag.label),
              l10n.howTo31(GearType.backpack.emoji, GearType.backpack.label,
                  ((GearEffects.clearBonusMultiplier(1) - 1) * 100).round()),
              l10n.howTo32(GearType.favor.emoji, GearType.favor.label, GearEffects.bossHintCooldownCut(1)),
            ],
          ),
          _Section(
            key: const ValueKey('howto_ads'),
            pics: PicStrip([
              PicPanel(pic: _emojiWith('📺', '👀'), caption: l10n.howToPic('ad_peek')),
              PicPanel(pic: _emojiWith('📺', '+${MatchingGame.reviveSeconds}s'), caption: l10n.howToPic('ad_time')),
              PicPanel(pic: _emojiWith('📺', '🪙×2'), caption: l10n.howToPic('ad_double')),
            ], arrows: false),
            emoji: '📺',
            title: l10n.howTo33,
            lines: [
              l10n.howTo34,
              l10n.howTo35(MatchingGame.reviveSeconds),
              l10n.howTo36,
            ],
          ),
          _Section(
            key: const ValueKey('howto_more'),
            pics: PicStrip([
              _emojiPanel('📋', l10n.howToPic('daily')),
              _emojiPanel('🎡', l10n.howToPic('wheel')),
              _emojiPanel('📅', l10n.howToPic('challenge')),
              _emojiPanel('🏆', l10n.howToPic('achievements')),
              _emojiPanel('📖', l10n.howToPic('guide')),
            ], arrows: false),
            emoji: '🎁',
            title: l10n.howTo37,
            lines: [
              l10n.howTo38(dailyTaskCount),
              l10n.howTo39,
              l10n.howTo40(dailyTurnLimit),
              l10n.howTo41,
              l10n.howTo42,
            ],
          ),
        ],
      )),
    );
  }
}

/// 說明的一個段落：木板上圖示和標題，下面一張米色紙放圖解；條列的詳細規則收在「看詳細規則」裡。
class _Section extends StatefulWidget {
  const _Section(
      {required ValueKey<String> super.key,
      required this.emoji,
      required this.title,
      required this.pics,
      required this.lines});

  final String emoji;
  final String title;
  final Widget pics;
  final List<String> lines;

  @override
  State<_Section> createState() => _SectionState();
}

class _SectionState extends State<_Section> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final id = (widget.key! as ValueKey<String>).value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: WoodPanel(
        seed: widget.title.length * 3 + widget.lines.length,
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${widget.emoji}  ${widget.title}', style: WoodText.title.copyWith(fontSize: 18, letterSpacing: 1)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 2),
                decoration: BoxDecoration(
                  color: Wood.plaque,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Wood.plaqueEdge, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    widget.pics,
                    // 想看細節的人才點開
                    TextButton(
                      key: ValueKey('${id}_more'),
                      onPressed: () => setState(() => _open = !_open),
                      child: Text(_open ? l10n.howToLess : l10n.howToMore,
                          style: const TextStyle(color: Color(0xFFB07A4A), fontSize: 13, fontWeight: FontWeight.w800)),
                    ),
                    if (_open)
                      for (final line in widget.lines)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('・', style: _line),
                              Expanded(child: CoinText(line, style: _line)),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _line = TextStyle(color: Wood.ink, fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.5);
}

/// 一格只有 emoji 和一行字（道具、裝備、廣告）。
PicPanel _emojiPanel(String emoji, String caption) =>
    PicPanel(pic: Text(emoji, style: const TextStyle(fontSize: 30)), caption: caption);

/// 一格 emoji 下面掛個小字（例如「×2」）。
Widget _emojiWith(String emoji, String tag) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 26)),
        CoinText(tag, style: const TextStyle(color: Color(0xFFE8432F), fontSize: 13, fontWeight: FontWeight.w900)),
      ],
    );

const _bold = TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w900);
