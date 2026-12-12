import 'package:flutter/material.dart';

import '../game/achievements.dart';
import '../game/card_skins.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/night_scaffold.dart';
import '../l10n/l10n.dart';

/// 成就：顯示進度，達成後領獎。
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key, required this.store, required this.sounds});

  /// 顯示順序：可以領取的置頂，接著是還沒達成的，已經領過的放最下面；同一類維持原本的順序。
  static List<Achievement> ordered(ProgressStore store) {
    int rank(Achievement a) => store.isClaimed(a) ? 2 : (store.isAchieved(a) ? 0 : 1);
    final list = [...achievements];
    // List.sort 不保證穩定，用原本的位置當第二排序依據
    final index = {for (var i = 0; i < achievements.length; i++) achievements[i].id: i};
    list.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : index[a.id]!.compareTo(index[b.id]!);
    });
    return list;
  }

  final ProgressStore store;
  final SoundService sounds;

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  ProgressStore get _store => widget.store;

  Future<void> _claim(Achievement a) async {
    if (!await _store.claimAchievement(a) || !mounted) return;
    widget.sounds.play(Sfx.coin);
    setState(() {});
    final reward = a.skinId != null ? l10n.achievementsScreen01(skinById(a.skinId!).name) : '🪙 ${a.coins}';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: CoinText(l10n.achievementsScreen02(reward)), duration: const Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) {
    final done = achievements.where(_store.isClaimed).length;
    final list = AchievementsScreen.ordered(_store);
    return NightScaffold(
      title: l10n.achievementsScreen03(done, achievements.length),
      actions: [
        Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: CoinBadge(coins: _store.coins)))
      ],
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final a = list[i];
          final achieved = _store.isAchieved(a);
          final claimed = _store.isClaimed(a);
          final progress = _store.metricValue(a.metric).clamp(0, a.target);
          final reward = a.skinId != null ? l10n.achievementsScreen01(skinById(a.skinId!).name) : '🪙 ${a.coins}';
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: NightColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: NightColors.cardBorder, width: 2),
                boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 6, offset: Offset(0, 3))]),
            child: Row(
              children: [
                Icon(
                  claimed ? Icons.emoji_events_rounded : Icons.emoji_events_outlined,
                  size: 30,
                  color: achieved ? const Color(0xFFD9A21B) : NightColors.mist.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.name,
                          style: const TextStyle(color: NightColors.paper, fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(a.description, style: const TextStyle(color: NightColors.mist, fontSize: 13)),
                      const SizedBox(height: 2),
                      CoinText(
                        l10n.achievementsScreen04(progress, a.target, reward),
                        style: const TextStyle(color: NightColors.mist, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (claimed)
                  Text(l10n.achievementsScreen05,
                      style: TextStyle(color: NightColors.jade, fontWeight: FontWeight.w700))
                else if (achieved)
                  FilledButton(
                    key: ValueKey('claim_${a.id}'),
                    onPressed: () => _claim(a),
                    style: FilledButton.styleFrom(backgroundColor: NightColors.glow, foregroundColor: NightColors.ink),
                    child: Text(l10n.achievementsScreen06, style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
