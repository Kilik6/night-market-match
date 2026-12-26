import 'package:flutter/material.dart';

import '../game/goldfish_game.dart';
import '../l10n/l10n.dart';
import '../services/progress_store.dart';
import '../theme.dart';
import 'goldfish_art.dart';
import 'market_dialog.dart';

/// 撈金魚攤等級說明：累計撈幾隻升級，每一級會多出哪些魚（還沒到的級數只看得到黑影）。
Future<void> showFishStallInfo(BuildContext context, ProgressStore store) {
  final total = store.fishTotalCaught;
  final level = FishStallLevels.levelFor(total);
  final next = FishStallLevels.nextAt(level);
  return showMarketDialog(
    context,
    key: const ValueKey('fish_stall_info'),
    width: 312,
    buttonKey: const ValueKey('fish_stall_info_ok'),
    buttonText: l10n.starsInfoOk,
    title: Text(l10n.fishStallInfoTitle(level)),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 升級進度
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: next == null ? 1 : total / next,
            minHeight: 12,
            backgroundColor: const Color(0xFFE8DCCB),
            color: const Color(0xFF3AA0E0),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          next == null ? l10n.fishStallInfoMax(total) : l10n.fishStallInfoCount(total, next),
          key: const ValueKey('fish_stall_info_count'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: NightColors.ink, fontSize: 13, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(l10n.fishStallInfoHow,
            textAlign: TextAlign.center,
            style: const TextStyle(color: NightColors.ink, fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        for (var lv = 1; lv <= FishStallLevels.max; lv++) _row(lv, level),
      ],
    ),
  );
}

/// 一級一行：Lv 牌子、這一級出現的魚、要撈幾隻（到了就打勾）。
Widget _row(int lv, int current) {
  final reached = lv <= current;
  final fish = [
    for (final k in FishKind.values)
      if (k.level == lv) k
  ];
  return Container(
    key: ValueKey('fish_stall_info_lv$lv'),
    margin: const EdgeInsets.only(bottom: 4),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: lv == current ? const Color(0xFFFFE9A8) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 40,
          child: Text('Lv.$lv',
              style: TextStyle(
                  color: reached ? NightColors.ink : const Color(0xFFAA9A88),
                  fontSize: 14,
                  fontWeight: FontWeight.w900)),
        ),
        Expanded(
          child: Wrap(
            spacing: 2,
            children: [
              for (final k in fish)
                reached
                    ? FishSticker(k, size: 32)
                    // 還沒解鎖：只看黑影
                    : ColorFiltered(
                        colorFilter: const ColorFilter.mode(Color(0xFF6E6258), BlendMode.srcIn),
                        child: FishSticker(k, size: 32),
                      ),
            ],
          ),
        ),
        reached
            ? const Icon(Icons.check_circle_rounded, color: NightColors.jade, size: 20)
            : Text(l10n.fishStallInfoNeed(FishStallLevels.catches[lv - 1]),
                style: const TextStyle(color: Color(0xFF8A7A68), fontSize: 12, fontWeight: FontWeight.w800)),
      ],
    ),
  );
}
