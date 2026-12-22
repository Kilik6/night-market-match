import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/sound_service.dart';
import '../widgets/play_ticket.dart';
import '../widgets/home_buttons.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/street_art.dart';
import '../widgets/tutorial.dart';
import 'game_launcher.dart';

/// 記憶翻牌攤的選玩法頁面：夜市街上點兩下翻牌攤進來，選大胃王、每日挑戰或走透透。
/// 玩完回到這裡；選擇夜市那頁要求走到別的攤位時，把結果往上傳給夜市街。
class CardModesScreen extends StatefulWidget {
  const CardModesScreen({super.key, required this.launcher});

  final GameLauncher launcher;

  @override
  State<CardModesScreen> createState() => _CardModesScreenState();
}

class _CardModesScreenState extends State<CardModesScreen> {
  GameLauncher get _launcher => widget.launcher;

  Future<void> _open(Widget page) async {
    _launcher.sounds.play(Sfx.flip);
    final result = await Navigator.of(context).push(MaterialPageRoute<Object?>(builder: (_) => page));
    if (!mounted) return;
    if (result != null) {
      Navigator.of(context).pop(result);
    } else {
      setState(() {});
    }
  }

  Future<void> _skipTutorial() async {
    await _launcher.store.finishTutorial(skipped: true);
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _launcher.store.noteTutorialStep('card_modes');
  }

  @override
  Widget build(BuildContext context) {
    final store = _launcher.store;
    final daily = store.dailyChallengePlayed;
    return NightScaffold(
      title: l10n.street04,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WideModeCard(
                buttonKey: 'mode_endless',
                image: HomeArt.bowl,
                title: l10n.street13,
                description: l10n.modes01,
                status: [
                  store.endlessBest > 0 ? l10n.street16(store.endlessBest) : l10n.street17,
                  l10n.ticket09(store.playTickets),
                ].join('　'),
                color: StreetColors.red,
                edge: StreetColors.redInk,
                onTap: () async {
                  if (await usePlayTicket(context, store, _launcher.ads, _launcher.sounds)) {
                    if (mounted) await _open(_launcher.endless());
                  } else if (mounted) {
                    setState(() {});
                  }
                },
              ),
              const SizedBox(height: 18),
              _WideModeCard(
                buttonKey: 'mode_daily',
                image: HomeArt.dart,
                title: l10n.street14,
                description: l10n.modes02,
                status: [
                  daily ? l10n.home05(store.dailyChallengeBest) : store.dailyRule.title,
                  if (store.dailyStreak > 0) l10n.home20(store.dailyStreak),
                ].join('　'),
                color: const Color(0xFFF2A53A),
                edge: const Color(0xFF8A4F0A),
                dim: daily,
                onTap: daily
                    ? () => ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(l10n.home14), duration: const Duration(seconds: 2)))
                    : () => _open(_launcher.endless(daily: true)),
              ),
              const SizedBox(height: 18),
              TutorialTarget(
                active: !store.tutorialDone,
                text: l10n.tutorial02,
                onSkip: _skipTutorial,
                child: _WideModeCard(
                  buttonKey: 'mode_tour',
                  image: HomeArt.map,
                  title: l10n.street15,
                  description: l10n.modes03,
                  status: l10n.street18(_launcher.latestLevel + 1),
                  color: StreetColors.green,
                  edge: StreetColors.greenInk,
                  onTap: () => _open(_launcher.levelSelect()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 一種玩法的大卡片：左邊插圖，右邊名稱、說明和目前進度。
class _WideModeCard extends StatelessWidget {
  const _WideModeCard({
    required this.buttonKey,
    required this.image,
    required this.title,
    required this.description,
    required this.status,
    required this.color,
    required this.edge,
    required this.onTap,
    this.dim = false,
  });

  final String buttonKey;
  final String image;
  final String title;
  final String description;
  final String status;
  final Color color;
  final Color edge;
  final VoidCallback onTap;

  /// 今天玩過了，不能再玩。
  final bool dim;

  @override
  Widget build(BuildContext context) => PressScale(
        key: ValueKey(buttonKey),
        onTap: onTap,
        child: Opacity(
          opacity: dim ? 0.6 : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 132),
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: edge, width: 3),
              boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 6))],
            ),
            child: Row(
              children: [
                Image.asset(image, width: 92, height: 92, excludeFromSemantics: true),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(title,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                shadows: outline(edge))),
                      ),
                      const SizedBox(height: 4),
                      Text(description,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              height: 1.3,
                              fontWeight: FontWeight.w800,
                              shadows: outline(edge, width: 0.8))),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(color: edge, borderRadius: BorderRadius.circular(12)),
                        child: Text(status,
                            key: ValueKey('${buttonKey}_status'),
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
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
