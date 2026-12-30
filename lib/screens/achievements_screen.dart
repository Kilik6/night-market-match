import 'dart:async';

import 'package:flutter/material.dart';

import '../game/game_booth.dart';
import '../game/achievements.dart';
import '../game/card_skins.dart';
import '../services/leaderboard_service.dart';
import '../services/progress_store.dart';
import '../services/season_board_service.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/home_buttons.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/street_art.dart';
import '../widgets/wood_list.dart';
import '../l10n/l10n.dart';
import 'season_board_screen.dart';

/// 成就：顯示進度，達成後領獎。
///
/// 有排行榜（iPhone 的 Game Center）時變成「排行榜」頁：預設顯示排行榜分頁（四個排行榜和自己的最佳成績，
/// 點了打開 Game Center），切到「成就」分頁才是成就。有大胃王賽季時排行榜分頁最上面多一張賽季卡（Android 也有）。
/// 沒有 Game Center 也沒有賽季（Android 沒賽季的月份），直接是成就頁。
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({
    super.key,
    required this.store,
    required this.sounds,
    this.leaderboards = const NoLeaderboardService(),
    this.seasonBoard = const NoSeasonBoardService(),
  });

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

  /// 大胃王賽季排行榜。
  final SeasonBoardService seasonBoard;

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  ProgressStore get _store => widget.store;

  @override
  void initState() {
    super.initState();
    // 賽季卡顯示名次：背景讀一次自己的名次
    final season = _store.season;
    if (season != null && widget.seasonBoard.available) {
      unawaited(syncSeasonScore(_store, widget.seasonBoard).then((_) => widget.seasonBoard.loadMe(season)).then((_) {
        if (mounted) setState(() {});
      }));
    }
  }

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
    if (!hasAnyBoard(_store, widget.seasonBoard, widget.leaderboards)) {
      return NightScaffold(
          title: l10n.achievementsScreen03(done, achievements.length),
          titleStyle: WoodText.page,
          actions: coins,
          child: AwningBody(child: _achievementList()));
    }
    return DefaultTabController(
      length: 2,
      child: NightScaffold(
        title: l10n.home18,
        titleStyle: WoodText.page,
        actions: coins,
        child: Column(
          children: [
            TabBar(
              labelColor: StreetColors.gold,
              labelStyle: WoodText.tab,
              unselectedLabelColor: NightColors.mist,
              unselectedLabelStyle: WoodText.tabOff,
              indicatorColor: StreetColors.gold,
              indicatorWeight: 4,
              dividerColor: Colors.transparent,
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
            Expanded(child: AwningBody(child: TabBarView(children: [_leaderboardList(), _achievementList()]))),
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
      (
        Leaderboard.goldfish,
        '🐟',
        l10n.rank04,
        _store.boothOpen(GameBooth.goldfish) ? best(_store.fishBestScore) : l10n.boothLocked(GameBooth.goldfish.level)
      ),
      for (final (booth, board, emoji, name) in [
        (GameBooth.balloons, Leaderboard.balloons, '🎈', l10n.rankBalloons),
        (GameBooth.rings, Leaderboard.rings, '⭕', l10n.rankRings),
        (GameBooth.pinball, Leaderboard.pinball, '🔮', l10n.rankPinball),
      ])
        (
          board,
          emoji,
          name,
          _store.boothOpen(booth) ? best(_store.boothRankedBest(booth)) : l10n.boothLocked(booth.level)
        ),
      (
        Leaderboard.stallIncome,
        '🏮',
        l10n.rank05,
        _store.stallIncomeTotal > 0 ? l10n.rank07(_store.stallIncomeTotal) : l10n.rank08
      ),
    ];
    final season = _store.season;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // 大胃王賽季：季名、自己的名次，點了開完整榜單
        if (season != null && widget.seasonBoard.available) ...[
          PressScale(
            key: const ValueKey('board_season'),
            onTap: () async {
              await openSeasonBoard(context,
                  store: _store, board: widget.seasonBoard, leaderboards: widget.leaderboards);
              if (mounted) setState(() {});
            },
            child: WoodRow(
              seed: 1,
              glow: true,
              icon: const Text('🏆', style: TextStyle(fontSize: 25)),
              title: season.title,
              lines: [
                CoinText(
                  switch (widget.seasonBoard.cachedMe(season)) {
                    final me? => l10n.seasonPillRank(me.rank),
                    null => _store.seasonBest(season) > 0 ? l10n.seasonBest(_store.seasonBest(season)) : l10n.seasonBoardNotYet,
                  },
                  style: WoodText.body.copyWith(fontSize: 15),
                ),
              ],
              action: const WoodArrow(),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (widget.leaderboards.available)
          for (final (board, emoji, name, mine) in rows) ...[
          PressScale(
            key: ValueKey('board_${board.name}'),
            onTap: () => widget.leaderboards.show(board),
            child: WoodRow(
              seed: board.index + 2,
              icon: Text(emoji, style: const TextStyle(fontSize: 25)),
              title: name,
              lines: [CoinText(mine, style: WoodText.body.copyWith(fontSize: 15))],
              action: const WoodArrow(),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (widget.leaderboards.available) ...[
          Text(l10n.rank09,
              textAlign: TextAlign.center, style: const TextStyle(color: NightColors.mist, fontSize: 13)),
          const SizedBox(height: 8),
          Center(
            child: SizedBox(
              width: 220,
              child: StreetButton(
                key: const ValueKey('board_all'),
                label: l10n.rank10,
                color: StreetColors.gold,
                edge: StreetColors.goldEdge,
                textColor: StreetColors.goldInk,
                onTap: widget.leaderboards.showAll,
              ),
            ),
          ),
        ],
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
        return WoodRow(
          seed: i + 5,
          icon: Icon(
            claimed ? Icons.emoji_events_rounded : Icons.emoji_events_outlined,
            size: 30,
            color: achieved ? StreetColors.goldEdge : Wood.edge.withValues(alpha: 0.35),
          ),
          title: a.name,
          lines: [
            Text(a.description, style: WoodText.body),
            CoinText(l10n.achievementsScreen04(progress, a.target, reward),
                style: WoodText.body.copyWith(fontSize: 12)),
          ],
          action: claimed
              ? Text(l10n.achievementsScreen05, style: WoodText.done)
              : achieved
                  ? SizedBox(
                      width: 80,
                      child: StreetButton(
                        key: ValueKey('claim_${a.id}'),
                        label: l10n.achievementsScreen06,
                        color: StreetColors.green,
                        edge: StreetColors.greenInk,
                        onTap: () => _claim(a),
                      ),
                    )
                  : null,
        );
      },
    );
  }
}
