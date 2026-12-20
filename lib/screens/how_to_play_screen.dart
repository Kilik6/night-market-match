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
import '../widgets/home_buttons.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/wood_list.dart';
import '../l10n/l10n.dart';

/// 玩法說明：兩種模式、計分、道具、裝備、廣告獎勵。
/// 數值盡量直接引用遊戲邏輯的常數，調整規則時說明會跟著變。
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const combo = MatchingGame.defaultComboCap;
    const points = MatchingGame.pointsPerMatch;
    return NightScaffold(
      title: l10n.howTo01,
      titleStyle: WoodText.page,
      child: AwningBody(
          child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          _Section(
            key: ValueKey('howto_basic'),
            emoji: '🃏',
            title: l10n.howTo02,
            lines: [
              l10n.howTo03(previewMemorizeSeconds),
              l10n.howTo04,
              l10n.howTo05,
              l10n.howTo06(points, combo),
            ],
          ),
          _Section(
            key: const ValueKey('howto_tour'),
            emoji: '🚶',
            title: l10n.howTo07,
            lines: [
              l10n.howTo08(levels.length),
              l10n.howTo09,
              l10n.howTo10(MatchingGame.bonusPerSecond),
              l10n.howTo11,
            ],
          ),
          _Section(
            key: const ValueKey('howto_endless'),
            emoji: '🔥',
            title: l10n.howTo12,
            lines: [
              l10n.howTo13(EndlessGame.capacity),
              l10n.howTo14,
              l10n.howTo15(EndlessGame.missesPerPenalty),
              l10n.howTo16(EndlessGame.pointsPerMatch, EndlessGame.feverAt, EndlessGame.feverMatches,
                  EndlessGame.feverMultiplier),
              l10n.howTo17(EndlessGame.allClearBonus),
              l10n.howTo18(EndlessGame.bossHintAfterMisses, EndlessGame.bossHintCooldownMatches),
              l10n.howTo19(EndlessGame.reviveRemovePairs * 2),
              l10n.howTo20(EndlessGame.scorePerCoin),
            ],
          ),
          _Section(
            key: const ValueKey('howto_fish'),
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
            emoji: '🎒',
            title: l10n.howTo21,
            lines: [
              for (final type in ItemType.values) l10n.howTo22(type.emoji, type.label, type.description),
              l10n.howTo23,
            ],
          ),
          _Section(
            key: const ValueKey('howto_gear'),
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
            key: ValueKey('howto_ads'),
            emoji: '📺',
            title: l10n.howTo33,
            lines: [
              l10n.howTo34,
              l10n.howTo35(MatchingGame.reviveSeconds),
              l10n.howTo36,
            ],
          ),
          _Section(
            key: ValueKey('howto_more'),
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

/// 說明的一個段落：木板上圖示和標題，下面貼一張米色紙寫條列內容。
class _Section extends StatelessWidget {
  const _Section({super.key, required this.emoji, required this.title, required this.lines});

  final String emoji;
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: WoodPanel(
        seed: title.length * 3 + lines.length,
        radius: 16,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('$emoji  $title', style: WoodText.title.copyWith(fontSize: 18, letterSpacing: 1)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.fromLTRB(8, 10, 12, 4),
                decoration: BoxDecoration(
                  color: Wood.plaque,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Wood.plaqueEdge, width: 1.5),
                ),
                child: Column(
                  children: [
                    for (final line in lines)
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

  static const _line = TextStyle(color: Wood.ink, fontSize: 14, fontWeight: FontWeight.w600, height: 1.5);
}
