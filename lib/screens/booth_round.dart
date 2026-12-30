import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/game_booth.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/leaderboard_service.dart';
import '../services/progress_store.dart';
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

/// 木頭風格用的顏色。
abstract final class BoothWood {
  static const light = Color(0xFFA0652E);
  static const dark = Color(0xFF74441F);
  static const edge = Color(0xFF3E2410);
  static const recess = Color(0xFF4A2A14);
  static const cream = Color(0xFFF6E7C8);
  static const goldTop = Color(0xFFFFD45A);
  static const goldBottom = Color(0xFFE9A21C);

  static BoxDecoration plank({double radius = 12}) => BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [light, dark]),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: edge, width: 2.5),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 3))],
      );
}

/// 上面那一列：返回、攤位名稱（底下一行小字）、這局拿到的金幣。
/// [wood] 是木頭招牌風格：返回和名稱做成一塊木牌，金幣是金色圓框。
/// 遊戲名稱右邊的「?」：再看一次完整說明。
class BoothHelpButton extends StatelessWidget {
  const BoothHelpButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        key: const ValueKey('booth_help'),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(left: 8),
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: BoothWood.cream,
            border: Border.all(color: BoothWood.dark, width: 2.5),
          ),
          child: const Text('?',
              style: TextStyle(color: Color(0xFF8A4F22), fontSize: 20, fontWeight: FontWeight.w900, height: 1.1)),
        ),
      );
}

class BoothTopBar extends StatelessWidget {
  const BoothTopBar(
      {super.key,
      required this.title,
      required this.coins,
      required this.onBack,
      this.subtitle,
      this.onHelp,
      this.onBoard});

  final String title;

  /// 名稱旁的「❓」：再看一次完整說明（null 就不顯示）。
  final VoidCallback? onHelp;

  /// 金幣旁的排行榜按鈕（null 就不顯示，例如沒有 Game Center 時）。
  final VoidCallback? onBoard;

  Widget _help() => BoothHelpButton(onTap: onHelp!);
  final String? subtitle;
  final int coins;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => _plain();

  Widget _plain() => Row(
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
                Row(
                  children: [
                    Flexible(
                      child: Text(title,
                          style: const TextStyle(
                              color: NightColors.paper, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    ),
                    // 跟木頭招牌一樣，❓ 緊貼在名稱右邊
                    if (onHelp != null) _help(),
                  ],
                ),
                if (subtitle != null)
                  Text(subtitle!,
                      style: const TextStyle(color: NightColors.glow, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          if (onBoard != null)
            IconButton(
              key: const ValueKey('booth_leaderboard'),
              tooltip: l10n.endless65,
              onPressed: onBoard,
              color: NightColors.glow,
              icon: const Icon(Icons.leaderboard_rounded),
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

/// 遊戲攤開局前的道具按鈕（射氣球、套圈圈、彈珠台共用）：有幾個、選上了沒有；
/// 沒有就顯示「看廣告領」，這局領過就變灰。按鈕的 key 是 [id]，數量那段文字是 `${id}_count`。
class BoothItemChip extends StatelessWidget {
  const BoothItemChip({
    super.key,
    required this.id,
    required this.emoji,
    required this.label,
    required this.count,
    required this.picked,
    required this.canAd,
    required this.onTap,
  });

  final String id;
  final String emoji;
  final String label;
  final int count;
  final bool picked;
  final bool canAd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = count > 0 || canAd;
    return Material(
      color: picked ? NightColors.glow : BoothWood.cream,
      elevation: 3,
      shadowColor: Colors.black54,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: picked ? const Color(0xFFA2580A) : BoothWood.dark, width: picked ? 3 : 2.5),
      ),
      child: InkWell(
        key: ValueKey(id),
        borderRadius: BorderRadius.circular(22),
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text('$emoji $label',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: NightColors.ink, fontSize: 14, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(width: 6),
                Text(
                  picked ? '✓ ×$count' : (count > 0 ? '×$count' : '▶ ${l10n.fish27}'),
                  key: ValueKey('${id}_count'),
                  style: const TextStyle(color: Color(0xFF8A4F22), fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 開始以後道具列換成這局用了什麼（小標籤，不能點）。
class BoothUsedItems extends StatelessWidget {
  const BoothUsedItems(this.texts, {super.key});

  final List<String> texts;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final t in texts)
              // 跟射氣球開始後的道具標籤一樣：咖啡色小框白字
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFF8A4F22), borderRadius: BorderRadius.circular(10)),
                child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
              ),
          ],
        ),
      );
}

/// 遊戲攤對應的 Game Center 排行榜（撈金魚有自己的結算，不走這裡）。
Leaderboard? boothLeaderboard(GameBooth booth) => switch (booth) {
      GameBooth.balloons => Leaderboard.balloons,
      GameBooth.rings => Leaderboard.rings,
      GameBooth.pinball => Leaderboard.pinball,
      _ => null,
    };

/// 第一局完整說明卡，之後只剩一行（頂部的 ❓ 可以再看完整的）。
bool boothFullHint(ProgressStore store, GameBooth booth) => store.boothRounds(booth) < 1;

/// 玩過以後開局只剩這一行：半透明小框浮在場地中間，不擋點擊。
class BoothHintPill extends StatelessWidget {
  const BoothHintPill(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Center(
          child: Container(
            key: const ValueKey('booth_hint_short'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFF2A1A14).withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text('👆 $text',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
          ),
        ),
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
  const BoothBottomBar({super.key, required this.left, required this.label, required this.value, this.wood = false});

  final Widget left;
  final String label;
  final String value;

  /// 木板風格：外面一圈木板，裡面一條深色凹槽放東西。
  final bool wood;

  @override
  Widget build(BuildContext context) => wood ? _wood() : _plain();

  Widget _wood() => Container(
        height: 74,
        padding: const EdgeInsets.all(6),
        decoration: BoothWood.plank(radius: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 2, 14, 2),
          decoration: BoxDecoration(
            color: BoothWood.recess,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: BoothWood.edge, width: 2),
          ),
          child: Row(
            children: [
              Expanded(child: left),
              const SizedBox(width: 12),
              Text(label, style: const TextStyle(color: BoothWood.cream, fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(width: 6),
              Text(
                value,
                key: const ValueKey('booth_value'),
                style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      );

  Widget _plain() => Container(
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
/// 玩到一半按返回：先問要不要回夜市街。[scored] 是這局已經拿到金幣（離開會直接結算）。
/// 回傳 true 是確定要離開。
Future<bool> confirmLeaveBooth(BuildContext context, {required bool scored}) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const ValueKey('booth_leave_dialog'),
      backgroundColor: NightColors.paper,
      title: Text(l10n.boothLeaveTitle, style: const TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
      content: Text(scored ? l10n.boothLeaveScored : l10n.boothLeaveEmpty,
          style: const TextStyle(color: NightColors.ink)),
      actions: [
        TextButton(
          key: const ValueKey('booth_leave_cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.game05, style: const TextStyle(color: NightColors.ink)),
        ),
        TextButton(
          key: const ValueKey('confirm_leave'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.boothLeaveConfirm,
              style: const TextStyle(color: Color(0xFFC0392B), fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return leave == true;
}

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
  bool ranked = true,
}) async {
  final store = launcher.store;
  final best = store.boothBest(booth);
  Economy.levelEnd(booth.name, success: true, score: coins);
  final isBest = await store.recordBoothRound(booth, coins, ranked: ranked);
  // 排行榜：只送沒用道具的局（跟撈金魚一樣），不含看廣告加倍
  final board = boothLeaderboard(booth);
  if (coins > 0 && ranked && board != null && launcher.leaderboards.available) {
    unawaited(launcher.leaderboards.submit(board, coins));
  }
  // 先發金幣再跳結算，看廣告時 App 被關掉也不會白玩；看完廣告再補一份
  final source = boothCoinSource(booth);
  final bonus = coins > 0 ? await store.addCoins(coins, source: source) : 0;
  final marbleBonus = booth == GameBooth.pinball ? min(bonus, store.marbleSkinBonus(coins)) : 0;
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
        ...switch (booth) {
          _ when bonus <= 0 => const <String>[],
          GameBooth.balloons => [l10n.dartSkinBonusLine(bonus)],
          GameBooth.rings => [l10n.ringSkinBonusLine(bonus)],
          // 彈珠台：卡背和彈珠造型的加成分開寫
          GameBooth.pinball => [
              if (bonus - marbleBonus > 0) l10n.skinBonusLine(bonus - marbleBonus),
              if (marbleBonus > 0) l10n.marbleSkinBonusLine(marbleBonus),
            ],
          _ => [l10n.skinBonusLine(bonus)],
        },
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
