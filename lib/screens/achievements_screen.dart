import 'package:flutter/material.dart';

import '../game/achievements.dart';
import '../game/card_skins.dart';
import '../services/leaderboard_service.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/night_scaffold.dart';
import '../l10n/l10n.dart';

/// 成就：顯示進度，達成後領獎。
///
/// 有排行榜（iPhone 的 Game Center）時變成「排行榜」頁：預設顯示排行榜分頁（四個排行榜和自己的最佳成績，
/// 點了打開 Game Center），切到「成就」分頁才是成就。Android 還沒有排行榜，直接是成就頁。
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen(
      {super.key, required this.store, required this.sounds, this.leaderboards = const NoLeaderboardService()});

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
  final LeaderboardService leaderboards;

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
    final coins = [
      Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: CoinBadge(coins: _store.coins)))
    ];
    if (!widget.leaderboards.available) {
      return NightScaffold(
          title: l10n.achievementsScreen03(done, achievements.length), actions: coins, child: _achievementList());
    }
    return DefaultTabController(
      length: 2,
      child: NightScaffold(
        title: l10n.home18,
        actions: coins,
        child: Column(
          children: [
            TabBar(
              labelColor: NightColors.glow,
              unselectedLabelColor: NightColors.mist,
              indicatorColor: NightColors.glow,
              dividerColor: NightColors.cardBorder,
              tabs: [
                Tab(key: const ValueKey('tab_leaderboards'), text: l10n.home18),
                Tab(
                  key: const ValueKey('tab_achievements'),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(l10n.rank01(done, achievements.length)),
                      // 有成就可以領：分頁上也有紅點
                      if (_store.hasClaimableAchievement) ...[
                        const SizedBox(width: 6),
                        Container(
                          key: const ValueKey('tab_achievements_dot'),
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(color: Color(0xFFE8432F), shape: BoxShape.circle),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            Expanded(child: TabBarView(children: [_leaderboardList(), _achievementList()])),
          ],
        ),
      ),
    );
  }

  /// 四個排行榜和自己的最佳成績，點了打開 Game Center 的那個排行榜。
  Widget _leaderboardList() {
    String best(int v) => v > 0 ? l10n.rank06(v) : l10n.rank08;
    final rows = [
      (Leaderboard.endless, '🍜', l10n.rank02, best(_store.endlessBest)),
      (Leaderboard.daily, '🎯', l10n.rank03, best(_store.dailyChallengeBest)),
      (Leaderboard.goldfish, '🐟', l10n.rank04, best(_store.fishBestScore)),
      (
        Leaderboard.stallIncome,
        '🏮',
        l10n.rank05,
        _store.stallIncomeTotal > 0 ? l10n.rank07(_store.stallIncomeTotal) : l10n.rank08
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        for (final (board, emoji, name, mine) in rows) ...[
          Material(
            color: NightColors.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: NightColors.cardBorder, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('board_${board.name}'),
              onTap: () => widget.leaderboards.show(board),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Row(
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 30)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style:
                                  const TextStyle(color: NightColors.paper, fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          CoinText(mine, style: const TextStyle(color: NightColors.glow, fontSize: 14)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: NightColors.glow, size: 30),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Text(l10n.rank09, textAlign: TextAlign.center, style: const TextStyle(color: NightColors.mist, fontSize: 13)),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            key: const ValueKey('board_all'),
            onPressed: widget.leaderboards.showAll,
            icon: const Icon(Icons.leaderboard_rounded, color: NightColors.glow),
            label: Text(l10n.rank10,
                style: const TextStyle(color: NightColors.glow, fontSize: 15, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  Widget _achievementList() {
    final list = AchievementsScreen.ordered(_store);
    return ListView.separated(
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
                Text(l10n.achievementsScreen05, style: TextStyle(color: NightColors.jade, fontWeight: FontWeight.w700))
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
    );
  }
}
