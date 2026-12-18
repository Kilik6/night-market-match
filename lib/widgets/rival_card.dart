import 'dart:math';

import 'package:flutter/material.dart';

import '../game/night_market_data.dart';
import '../game/rival.dart';
import '../l10n/l10n.dart';
import 'coin.dart';
import 'home_buttons.dart';
import 'street_art.dart';

String rivalName(Rival r) => switch (r.id) {
      'uncle' => l10n.rival02,
      'grandma' => l10n.rival03,
      'squid' => l10n.rival04,
      _ => l10n.rival05,
    };

String rivalLine(Rival r) => switch (r.id) {
      'uncle' => l10n.rival06,
      'grandma' => l10n.rival07,
      'squid' => l10n.rival08,
      _ => l10n.rival09,
    };

String rivalTierLabel(RivalTier t) => switch (t) {
      RivalTier.none => '',
      RivalTier.bronze => l10n.rival15,
      RivalTier.silver => l10n.rival16,
      RivalTier.gold => l10n.rival17,
    };

/// 對手頭像：招牌小吃放在圓圈裡。
Widget rivalAvatar(Rival r, double size) {
  final food = foods.firstWhere((f) => f.id == r.foodId, orElse: () => foods.first);
  return Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.12),
    decoration: BoxDecoration(
      color: Wood.plaque,
      shape: BoxShape.circle,
      border: Border.all(color: Wood.plaqueEdge, width: 2),
    ),
    child:
        food.image != null ? Image.asset(food.image!, excludeFromSemantics: true) : FittedBox(child: Text(food.emoji)),
  );
}

/// 攤位頁的「本週擂台」卡片：對手、兩條進度條、三個等級的標記、倒數和下一步提示。
class RivalCard extends StatelessWidget {
  const RivalCard({super.key, required this.week, required this.now, this.champion = false});

  final RivalWeek week;
  final DateTime now;

  /// 上週大勝，這週掛稱號。
  final bool champion;

  static const _barBg = Color(0xFF241D47);
  static const _rivalColor = Color(0xFFF26A3A);

  @override
  Widget build(BuildContext context) {
    final rival = week.rival;
    final left = week.left(now);
    final gold = week.goal(RivalTier.gold);
    final rivalNow = week.rivalEarned(now);
    const sub = TextStyle(color: StreetColors.mist, fontSize: 12.5, fontWeight: FontWeight.w700);
    final next = week.nextTier;
    final games = week.gamesToNext();
    final hint = next == null || games == null
        ? l10n.rival14(week.reward)
        : l10n.rival13(games, rivalTierLabel(next), RivalWeek.rewards[next]!);
    return Container(
      key: const ValueKey('rival_card'),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: StreetColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: StreetColors.panelBorder, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              rivalAvatar(rival, 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text('${l10n.rival01}：${rivalName(rival)}',
                          key: const ValueKey('rival_title'),
                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(height: 2),
                    Text(rivalLine(rival), maxLines: 2, overflow: TextOverflow.ellipsis, style: sub),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                left.inHours < 1 ? l10n.rival11 : l10n.rival10(left.inDays, left.inHours % 24),
                key: const ValueKey('rival_left'),
                style: const TextStyle(color: StreetColors.gold, fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          if (champion) ...[
            const SizedBox(height: 6),
            Text(l10n.rival22,
                key: const ValueKey('rival_champion'),
                style: const TextStyle(color: StreetColors.gold, fontSize: 13, fontWeight: FontWeight.w900)),
          ],
          const SizedBox(height: 10),
          _MedalScale(week: week, gold: gold),
          const SizedBox(height: 2),
          _bar(key: 'rival_bar_me', label: l10n.rival12, value: week.earned, max: gold, color: StreetColors.gold),
          const SizedBox(height: 6),
          _bar(key: 'rival_bar_rival', label: rivalName(rival), value: rivalNow, max: gold, color: _rivalColor),
          const SizedBox(height: 8),
          CoinText(hint,
              key: const ValueKey('rival_hint'),
              style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(l10n.rival23, style: sub),
        ],
      ),
    );
  }

  static const _labelWidth = 64.0;
  static const _valueWidth = 64.0;

  Widget _bar(
      {required String key, required String label, required int value, required int max, required Color color}) {
    return Row(
      children: [
        SizedBox(
          width: _labelWidth,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              key: ValueKey(key),
              value: max <= 0 ? 0 : (value / max).clamp(0.0, 1.0),
              minHeight: 12,
              color: color,
              backgroundColor: _barBg,
            ),
          ),
        ),
        SizedBox(
          width: _valueWidth,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: CoinText('${CoinText.marker} $value',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ],
    );
  }
}

/// 進度條上方的三個等級標記（🥉🥈🥇），對齊各自的目標位置；達到的亮、沒達到的暗。
class _MedalScale extends StatelessWidget {
  const _MedalScale({required this.week, required this.gold});
  final RivalWeek week;
  final int gold;

  @override
  Widget build(BuildContext context) {
    const medals = {RivalTier.bronze: '🥉', RivalTier.silver: '🥈', RivalTier.gold: '🥇'};
    return Padding(
      padding: const EdgeInsets.only(left: RivalCard._labelWidth, right: RivalCard._valueWidth),
      child: SizedBox(
        height: 20,
        child: LayoutBuilder(builder: (context, c) {
          const size = 18.0;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final MapEntry(key: tier, value: medal) in medals.entries)
                Positioned(
                  left: min(c.maxWidth, c.maxWidth * (gold <= 0 ? 1 : week.goal(tier) / gold)) - size / 2,
                  top: 0,
                  child: Opacity(
                    opacity: week.earned >= week.goal(tier) ? 1 : 0.4,
                    child: Text(medal, key: ValueKey('rival_medal_${tier.name}'), style: const TextStyle(fontSize: 14)),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}

/// 上週的擂台結果。按領取（或沒達標的「下週再來」）回傳 true；關掉回傳 null。
Future<bool?> showRivalResult(BuildContext context, RivalWeek result) => showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _RivalResultDialog(result: result),
    );

class _RivalResultDialog extends StatelessWidget {
  const _RivalResultDialog({required this.result});
  final RivalWeek result;

  @override
  Widget build(BuildContext context) {
    final rival = result.rival;
    final tier = result.tier;
    final rivalFinal = result.goal(RivalTier.silver);
    const big = TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900);
    const name = TextStyle(color: StreetColors.mist, fontSize: 13, fontWeight: FontWeight.w800);
    return Dialog(
      key: const ValueKey('rival_result'),
      backgroundColor: StreetColors.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: StreetColors.panelBorder, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.rival18,
                style: const TextStyle(color: StreetColors.gold, fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(l10n.rival12, style: name),
                      const SizedBox(height: 4),
                      FittedBox(child: CoinText('${CoinText.marker} ${result.earned}', style: big)),
                    ],
                  ),
                ),
                const Text('VS', style: TextStyle(color: StreetColors.gold, fontSize: 18, fontWeight: FontWeight.w900)),
                Expanded(
                  child: Column(
                    children: [
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        rivalAvatar(rival, 22),
                        const SizedBox(width: 4),
                        Flexible(child: Text(rivalName(rival), style: name, overflow: TextOverflow.ellipsis)),
                      ]),
                      const SizedBox(height: 4),
                      FittedBox(child: CoinText('${CoinText.marker} $rivalFinal', style: big)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              tier == RivalTier.none ? l10n.rival19 : rivalTierLabel(tier),
              key: const ValueKey('rival_result_tier'),
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: tier == RivalTier.none ? StreetColors.mist : StreetColors.gold,
                  fontSize: tier == RivalTier.none ? 16 : 24,
                  fontWeight: FontWeight.w900),
            ),
            if (tier == RivalTier.gold) ...[
              const SizedBox(height: 4),
              Text(l10n.rival27, textAlign: TextAlign.center, style: name),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: StreetButton(
                key: const ValueKey('rival_claim'),
                label: tier == RivalTier.none ? l10n.rival21 : l10n.rival20(result.reward),
                color: StreetColors.gold,
                edge: StreetColors.goldEdge,
                textColor: StreetColors.goldInk,
                onTap: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
