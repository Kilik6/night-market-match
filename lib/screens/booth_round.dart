import 'dart:async';

import 'package:flutter/material.dart';

import '../game/game_booth.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/game_widgets.dart';
import '../widgets/play_ticket.dart';
import 'game_launcher.dart';

/// 射氣球、套圈圈、彈珠台共用的東西：上面那一列、操作說明卡、跳出來的字、結算。

/// 遊戲攤的名稱。
String boothName(GameBooth booth) => switch (booth) {
      GameBooth.goldfish => l10n.street05,
      GameBooth.balloons => l10n.boothNameBalloons,
      GameBooth.rings => l10n.boothNameRings,
      GameBooth.pinball => l10n.boothNamePinball,
    };

/// 每玩幾局播一次插頁廣告（跟撈金魚一樣）。
const boothInterstitialEvery = 3;

CoinSource boothCoinSource(GameBooth booth) => switch (booth) {
      GameBooth.goldfish => CoinSource.goldfish,
      GameBooth.balloons => CoinSource.balloons,
      GameBooth.rings => CoinSource.rings,
      GameBooth.pinball => CoinSource.pinball,
    };

/// 上面那一列：返回、攤位名稱（底下一行小字）、這局拿到的金幣。
class BoothTopBar extends StatelessWidget {
  const BoothTopBar({super.key, required this.title, required this.coins, required this.onBack, this.subtitle});

  final String title;
  final String? subtitle;
  final int coins;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          IconButton(
            key: const ValueKey('back'),
            tooltip: l10n.fish18,
            onPressed: onBack,
            color: NightColors.paper,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: NightColors.paper, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: const TextStyle(color: NightColors.glow, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: NightColors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: NightColors.cardBorder, width: 2),
            ),
            child: CoinText(
              '🪙 $coins',
              key: const ValueKey('booth_coins'),
              style: const TextStyle(color: NightColors.glow, fontSize: 20, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      );
}

/// 還沒開始時的操作說明卡（三行，第一行紅色大字）。不擋點擊。
/// [legend] 放在文字下面（例如用圖示說明特殊道具）。
class BoothHint extends StatelessWidget {
  const BoothHint({super.key, required this.lines, this.legend, this.footer});

  final List<String> lines;
  final Widget? legend;

  /// 最下面的小字（例如「點一下開始」）。
  final String? footer;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          key: const ValueKey('booth_hint'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: NightColors.paper.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: NightColors.glow, width: 2.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (i, line) in lines.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
                  child: CoinText(
                    line,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: i == 0 ? const Color(0xFFC0392B) : NightColors.ink,
                        fontSize: i == 0 ? 18 : 15,
                        fontWeight: i == 0 ? FontWeight.w900 : FontWeight.w700),
                  ),
                ),
              if (legend != null) Padding(padding: const EdgeInsets.only(top: 8), child: legend),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    footer!,
                    key: const ValueKey('booth_hint_footer'),
                    style: const TextStyle(color: Color(0xFFC0392B), fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// 跳出來往上飄的字（射中、套中、得分…）。
class BoothPop {
  BoothPop(this.id, this.text, this.at, {this.bad = false});
  final int id;
  final String text;
  final Offset at;
  final bool bad;
}

/// 把 [pops] 排在畫面上，飄完呼叫 [onDone]。
List<Widget> boothPopLayers(List<BoothPop> pops, void Function(BoothPop) onDone) => [
      for (final p in pops)
        Positioned(
          key: ValueKey('pop_${p.id}'),
          left: p.at.dx - 90,
          top: p.at.dy - 20,
          width: 180,
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1100),
              onEnd: () => onDone(p),
              builder: (context, t, child) => Opacity(
                // clamp：t 剛好 0.7 時 (1 - 0.7) / 0.3 浮點數會算成 1.0000000000000002，超過 1 會出錯
                opacity: t < 0.7 ? 1 : ((1 - t) / 0.3).clamp(0.0, 1.0),
                child: Transform.translate(offset: Offset(0, -34 * t), child: child),
              ),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.bad ? const Color(0xFFC0392B) : const Color(0xFF2A1A14).withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: CoinText(
                      p.text,
                      style: TextStyle(
                          color: p.bad ? Colors.white : NightColors.glow, fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];

/// 下面那一列：左邊 [left]（剩幾支飛鏢、幾個圈圈…），右邊大字 [value]。
class BoothBottomBar extends StatelessWidget {
  const BoothBottomBar({super.key, required this.left, required this.label, required this.value});

  final Widget left;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        height: 64,
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
        decoration: BoxDecoration(
          color: NightColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: NightColors.cardBorder, width: 2),
        ),
        child: Row(
          children: [
            Expanded(child: left),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(color: NightColors.mist, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(width: 6),
            Text(
              value,
              key: const ValueKey('booth_value'),
              style: const TextStyle(color: NightColors.paper, fontSize: 24, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      );
}

Future<T> boothDuringAd<T>(GameLauncher launcher, Future<T> Function() show) async {
  launcher.sounds.pauseMusic();
  try {
    return await show();
  } finally {
    launcher.sounds.resumeMusic();
  }
}

/// 按返回：還沒開始就退回遊戲券直接離開，回傳 true；已經開始了回傳 false（要先結算）。
bool boothLeaveEarly(BuildContext context, GameLauncher launcher, GameBooth booth, {required bool started}) {
  if (started) return false;
  unawaited(refundPlayTicket(context, launcher.store));
  Navigator.of(context).pop();
  return true;
}

/// 一局結束：記紀錄、發金幣、跳結算（可以看廣告加倍），再問要不要用遊戲券再玩一次。
/// 回傳 true 是要再玩一次（遊戲券已經用掉）；false 是已經回夜市街了。
Future<bool> settleBoothRound(
  BuildContext context,
  GameLauncher launcher, {
  required GameBooth booth,
  required int coins,
  required String title,
  required List<String> lines,
  required String againLabel,
  required String againPlain,
  required List<Widget> decor,
  String? unlockLine,
}) async {
  final store = launcher.store;
  final best = store.boothBest(booth);
  Economy.levelEnd(booth.name, success: true, score: coins);
  final isBest = await store.recordBoothRound(booth, coins);
  // 先發金幣再跳結算，看廣告時 App 被關掉也不會白玩；看完廣告再補一份
  final source = boothCoinSource(booth);
  final bonus = coins > 0 ? await store.addCoins(coins, source: source) : 0;
  if (!context.mounted) return false;
  launcher.sounds.play(coins > 0 ? Sfx.win : Sfx.lose);
  final choice = await showDialog<ResultChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) => ResultDialog(
      title: title,
      emphasisLine: coins > 0 ? 0 : null,
      scoreDecor: decor,
      lines: [
        ...lines,
        if (isBest && best > 0) l10n.fish14 else if (best > 0) l10n.boothBestLine(best),
        if (bonus > 0) booth == GameBooth.balloons ? l10n.dartSkinBonusLine(bonus) : l10n.skinBonusLine(bonus),
        if (unlockLine != null) unlockLine,
      ],
      adLabel: coins > 0 ? l10n.game32 : null,
      primaryLabel: coins > 0 ? againLabel : againPlain,
      primaryAsLink: true,
      leaveLabel: l10n.fish18,
      closeConfirm: ResultDialog.closeWithoutAsking,
    ),
  );
  if (!context.mounted) return false;

  final doubled = choice == ResultChoice.watchAd && await boothDuringAd(launcher, launcher.ads.showRewarded);
  if (coins > 0) {
    if (doubled) await store.addCoins(coins, source: source, ad: true);
    if (!context.mounted) return false;
    launcher.sounds.play(Sfx.coin);
    if (doubled) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            SnackBar(content: CoinText(l10n.game36((coins + bonus) * 2)), duration: const Duration(seconds: 2)));
    }
  }
  if (store.boothRounds(booth) % boothInterstitialEvery == 0 && choice != ResultChoice.watchAd && !store.adsRemoved) {
    await boothDuringAd(launcher, launcher.ads.showInterstitial);
  }
  if (!context.mounted) return false;
  // 再玩一次要再用一張遊戲券；沒拿到就回夜市街
  if (choice == ResultChoice.leave || !await usePlayTicket(context, store, launcher.ads, launcher.sounds)) {
    if (context.mounted) Navigator.of(context).pop();
    return false;
  }
  return context.mounted;
}
