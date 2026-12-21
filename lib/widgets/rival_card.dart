import 'package:flutter/material.dart';

import '../game/rival.dart';
import '../l10n/l10n.dart';
import 'coin.dart';
import 'home_buttons.dart';
import 'rival_stalls.dart';
import 'stall_dialog.dart';
import 'street_art.dart';
import 'wood_list.dart';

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

/// 對手老闆的人物圖（去背全身，高 400）。
String rivalImage(Rival r) => 'assets/street/rival_${r.id}.png';

/// 對手頭像：老闆的臉放在圓圈裡。
Widget rivalAvatar(Rival r, double size) => Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: Wood.plaque, shape: BoxShape.circle),
      foregroundDecoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Wood.edge, width: 2)),
      child: ClipOval(
        // 全身圖的頭大約佔上半，放大到只露出頭和肩膀
        child: OverflowBox(
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          alignment: const Alignment(0, -0.9),
          child: Image.asset(rivalImage(r), height: size * 1.9, excludeFromSemantics: true),
        ),
      ),
    );

/// 攤位頁的「本週擂台」卡片：對手、兩個攤位比熱鬧的街景（[RivalStalls]）、倒數和下一步提示。
class RivalCard extends StatelessWidget {
  const RivalCard(
      {super.key, required this.week, required this.now, this.champion = false, this.look = StallLook.cart});

  final RivalWeek week;
  final DateTime now;

  /// 我的攤車現在的外觀。
  final StallLook look;

  /// 上週大勝，這週掛稱號。
  final bool champion;

  @override
  Widget build(BuildContext context) {
    final rival = week.rival;
    final left = week.left(now);
    const sub = WoodText.body;
    final next = week.nextTier;
    final portions = week.portionsToNext();
    final hint = next == null || portions == null
        ? l10n.rival14(week.reward)
        : l10n.rival13(portions, rivalTierLabel(next), RivalWeek.rewards[next]!);
    return PaperCard(
      key: const ValueKey('rival_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              rivalAvatar(rival, 50),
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
                          style: const TextStyle(color: Wood.ink, fontSize: 17, fontWeight: FontWeight.w900)),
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
                style: const TextStyle(color: StreetColors.redInk, fontSize: 13, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          if (champion) ...[
            const SizedBox(height: 6),
            Text(l10n.rival22,
                key: const ValueKey('rival_champion'),
                style: WoodText.title.copyWith(color: StreetColors.gold, fontSize: 15)),
          ],
          const SizedBox(height: 10),
          RivalStalls(week: week, now: now, look: look),
          const SizedBox(height: 10),
          CoinText(hint,
              key: const ValueKey('rival_hint'),
              style: const TextStyle(color: Wood.ink, fontSize: 14, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(l10n.rival23, style: sub),
        ],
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
    final behind = rivalFinal - result.earned;
    const big = TextStyle(color: Wood.ink, fontSize: 20, fontWeight: FontWeight.w900);
    const name = TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w800);
    Widget side(Widget who, int coins) => Expanded(
          child: Column(
            children: [
              SizedBox(height: 26, child: Center(child: who)),
              const SizedBox(height: 4),
              FittedBox(child: CoinText('${CoinText.marker} $coins', style: big)),
            ],
          ),
        );
    return StallDialog(
      key: const ValueKey('rival_result'),
      title: l10n.rival18,
      face: switch (tier) {
        RivalTier.none => 'assets/street/player_cry.png',
        RivalTier.bronze => 'assets/street/player_sad.png',
        RivalTier.silver => 'assets/street/player.png',
        RivalTier.gold => 'assets/street/player_smug.png',
      },
      actions: [
        StallDialogButton(
          key: const ValueKey('rival_claim'),
          label: tier == RivalTier.none ? l10n.rival21 : l10n.rival20(result.reward),
          onTap: () => Navigator.of(context).pop(true),
        ),
      ],
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          decoration: BoxDecoration(
            color: Wood.plaque,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Wood.plaqueEdge, width: 1.5),
          ),
          child: Row(
            children: [
              side(Text(l10n.rival12, style: name), result.earned),
              const Text('VS', style: TextStyle(color: StreetColors.red, fontSize: 18, fontWeight: FontWeight.w900)),
              side(
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  rivalAvatar(rival, 24),
                  const SizedBox(width: 4),
                  Flexible(child: Text(rivalName(rival), style: name, overflow: TextOverflow.ellipsis)),
                ]),
                rivalFinal,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          tier == RivalTier.none ? l10n.rival19 : rivalTierLabel(tier),
          key: const ValueKey('rival_result_tier'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: tier == RivalTier.none ? Colors.white : StreetColors.gold,
            fontSize: tier == RivalTier.none ? 17 : 24,
            fontWeight: FontWeight.w900,
            shadows: outline(Wood.outline),
          ),
        ),
        // 輸了：告訴玩家還差多少；大勝：下週的稱號
        if (behind > 0 || tier == RivalTier.gold) ...[
          const SizedBox(height: 4),
          CoinText(
            behind > 0 ? l10n.rival28(behind, rivalName(rival)) : l10n.rival27,
            key: const ValueKey('rival_result_note'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Wood.ink, fontSize: 14, fontWeight: FontWeight.w800),
          ),
        ],
      ],
    );
  }
}
