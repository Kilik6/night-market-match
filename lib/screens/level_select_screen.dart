import 'package:flutter/material.dart';

import '../game/game_booth.dart';
import '../game/night_market_data.dart';
import '../game/stall.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/food_icon.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/street_art.dart';
import '../widgets/tutorial.dart';
import '../l10n/l10n.dart';

/// 選擇夜市：列出所有夜市，顯示牌數、時間、最佳星數，未解鎖的上鎖。
/// 按「回夜市街開攤位」橫幅關掉這頁時回傳的值（夜市街收到就走到我的攤位）。
const openStallResult = 'open_stall';

class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key, required this.store, required this.sounds, required this.gameBuilder});

  final ProgressStore store;
  final SoundService sounds;

  /// 建立某一攤的遊戲畫面（由首頁提供，避免這裡依賴廣告等服務）。
  final Widget Function(int level) gameBuilder;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
  }

  Future<void> _play(int i) async {
    widget.sounds.play(Sfx.flip);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => widget.gameBuilder(i)));
    if (mounted) setState(() {}); // 回來時更新星數和解鎖狀態
  }

  @override
  void initState() {
    super.initState();
    widget.store.noteTutorialStep('level_select');
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return NightScaffold(
      title: l10n.levelSelect01,
      actions: [
        Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: CoinBadge(coins: store.coins)))
      ],
      child: Column(
        children: [
          // 存夠開張費了：提醒回夜市街開攤位
          if (store.canOpenStall)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Material(
                color: StreetColors.gold,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: StreetColors.goldEdge, width: 2)),
                child: InkWell(
                  key: const ValueKey('level_open_stall'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.of(context).pop(openStallResult),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: CoinText(l10n.levelSelect04(StallStats.openCost),
                              style: const TextStyle(
                                  color: StreetColors.goldInk, fontSize: 14, fontWeight: FontWeight.w900)),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: StreetColors.goldInk),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Expanded(child: _list(store)),
        ],
      ),
    );
  }

  Future<void> _skipTutorial() async {
    await widget.store.finishTutorial(skipped: true);
    if (mounted) setState(() {});
  }

  Widget _list(ProgressStore store) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: levels.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final level = levels[i];
        final locked = i >= store.unlocked;
        final stars = store.bestStars(i);
        final tile = Material(
          color: NightColors.card,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16), side: const BorderSide(color: NightColors.cardBorder, width: 2)),
          child: InkWell(
            key: ValueKey('level_$i'),
            borderRadius: BorderRadius.circular(16),
            onTap: locked ? () => _toast(l10n.levelSelect02(levels[i - 1].name)) : () => _play(i),
            child: Opacity(
              opacity: locked ? 0.45 : 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    // 攤位編號，像夜市的攤位牌
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: locked ? NightColors.mist.withValues(alpha: 0.2) : NightColors.lantern,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: locked
                          ? const Icon(Icons.lock_rounded, color: NightColors.paper, size: 20)
                          : Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: NightColors.paper,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${level.name}・${level.city}',
                            style: const TextStyle(
                              color: NightColors.paper,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.levelSelect03(level.pairs * 2, level.seconds),
                            style: const TextStyle(color: NightColors.mist, fontSize: 13),
                          ),
                          if (level.signatureFood case final food?)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Row(
                                key: ValueKey('level_signature_$i'),
                                children: [
                                  FoodIcon(food: food, size: 14),
                                  const SizedBox(width: 4),
                                  Text(l10n.signatureTag(food.name),
                                      style: const TextStyle(
                                          color: NightColors.glow, fontSize: 12, fontWeight: FontWeight.w800)),
                                ],
                              ),
                            ),
                          // 過了這攤撈金魚攤（第 4 攤）、射氣球攤（第 6 攤）就開幕
                          for (final booth in [GameBooth.goldfish, GameBooth.balloons])
                            if (i == booth.level - 1 && !store.boothOpen(booth))
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                booth == GameBooth.goldfish ? l10n.boothLevelTag : l10n.boothLevelTagBalloons,
                                key: ValueKey('level_booth_$i'),
                                style: const TextStyle(
                                    color: StreetColors.gold, fontSize: 13, fontWeight: FontWeight.w900),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '${'★' * stars}${'☆' * (3 - stars)}',
                      key: ValueKey('level_stars_$i'),
                      style: TextStyle(
                        color: stars > 0 ? const Color(0xFFD9A21B) : NightColors.mist.withValues(alpha: 0.5),
                        fontSize: 18,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        // 新手導覽第 3 步：點第一攤
        return i == 0
            ? TutorialTarget(
                active: !store.tutorialDone, text: l10n.tutorial03, onSkip: _skipTutorial, above: false, child: tile)
            : tile;
      },
    );
  }
}
