import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/season.dart';
import '../l10n/l10n.dart';
import '../services/leaderboard_service.dart';
import '../services/progress_store.dart';
import '../services/season_board_service.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/home_buttons.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/season_info.dart';
import '../widgets/street_art.dart';
import '../widgets/wood_list.dart';

/// 開賽季排行榜；這個月沒有賽季或排行榜不能用時，改開 Game Center（有的話）。
Future<void> openSeasonBoard(
  BuildContext context, {
  required ProgressStore store,
  required SeasonBoardService board,
  required LeaderboardService leaderboards,
  VoidCallback? onPlay,
}) async {
  if (store.season == null || !board.available) {
    if (leaderboards.available) await leaderboards.showAll();
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => SeasonBoardScreen(store: store, board: board, leaderboards: leaderboards, onPlay: onPlay),
  ));
}

/// 有沒有排行榜可以看（賽季排行榜或 Game Center）。
bool hasAnyBoard(ProgressStore store, SeasonBoardService board, LeaderboardService leaderboards) =>
    leaderboards.available || (store.season != null && board.available);

/// 大胃王賽季排行榜：自己的名次和門檻進度、名次獎勵、前 50 名（長按可以檢舉或隱藏名稱）、
/// 去玩大胃王的按鈕，iPhone 另外有 Game Center 的全球歷史紀錄。
class SeasonBoardScreen extends StatefulWidget {
  const SeasonBoardScreen({
    super.key,
    required this.store,
    required this.board,
    this.leaderboards = const NoLeaderboardService(),
    this.onPlay,
  });

  final ProgressStore store;
  final SeasonBoardService board;
  final LeaderboardService leaderboards;

  /// 「去吃大胃王衝名次」：關掉排行榜後開大胃王。沒給就不顯示按鈕。
  final VoidCallback? onPlay;

  @override
  State<SeasonBoardScreen> createState() => _SeasonBoardScreenState();
}

class _SeasonBoardScreenState extends State<SeasonBoardScreen> {
  ProgressStore get _store => widget.store;
  late final ScoreSeason? _season = _store.season;
  SeasonStanding? _standing;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load({bool force = false}) async {
    final s = _season;
    if (s == null) return;
    setState(() => _loading = true);
    // 先把還沒送出去的分數補送，榜單上才看得到自己
    await syncSeasonScore(_store, widget.board);
    final standing = await widget.board.load(s, force: force);
    if (!mounted) return;
    setState(() {
      _standing = standing;
      _loading = false;
    });
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));

  Future<void> _onLongPress(SeasonEntry e) async {
    final s = _season;
    if (s == null || e.uid == widget.board.uid) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Wood.plaque,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(e.shownName(_store.seasonHidden), style: WoodText.body.copyWith(fontSize: 16)),
            ),
            ListTile(
              key: const ValueKey('season_report'),
              leading: const Icon(Icons.flag_rounded, color: StreetColors.red),
              title: Text(l10n.seasonBoardReport, style: WoodText.body.copyWith(fontSize: 15)),
              onTap: () => Navigator.of(context).pop('report'),
            ),
            ListTile(
              key: const ValueKey('season_hide'),
              leading: const Icon(Icons.visibility_off_rounded, color: Wood.ink),
              title: Text(l10n.seasonBoardHide, style: WoodText.body.copyWith(fontSize: 15)),
              onTap: () => Navigator.of(context).pop('hide'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'hide') {
      await _store.hideSeasonName(e.uid);
      if (!mounted) return;
      setState(() {});
      _toast(l10n.seasonBoardHidden);
    } else {
      final ok = await widget.board.report(s, e.uid);
      if (!mounted) return;
      if (ok) await _store.hideSeasonName(e.uid);
      if (!mounted) return;
      setState(() {});
      _toast(ok ? l10n.seasonBoardReported : l10n.seasonBoardReportFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _season;
    return NightScaffold(
      title: s == null ? l10n.home18 : l10n.seasonBoardTitle(s.title),
      titleStyle: WoodText.page,
      actions: [
        Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: CoinBadge(coins: _store.coins)))
      ],
      child: AwningBody(
        child: s == null
            ? const SizedBox.shrink()
            : RefreshIndicator(
                onRefresh: () => _load(force: true),
                child: ListView(
                  key: const ValueKey('season_board_list'),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    _header(s),
                    const SizedBox(height: 14),
                    _sectionTitle(l10n.seasonBoardList),
                    const SizedBox(height: 6),
                    ..._rows(),
                    const SizedBox(height: 8),
                    Text(l10n.seasonBoardHint,
                        textAlign: TextAlign.center, style: const TextStyle(color: NightColors.mist, fontSize: 12)),
                    const SizedBox(height: 14),
                    _rewards(),
                    const SizedBox(height: 16),
                    if (widget.onPlay != null)
                      Center(
                        child: SizedBox(
                          width: 240,
                          child: StreetButton(
                            key: const ValueKey('season_board_play'),
                            label: l10n.seasonBoardPlay,
                            color: StreetColors.red,
                            edge: const Color(0xFF8E2A20),
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onPlay!();
                            },
                          ),
                        ),
                      ),
                    if (widget.leaderboards.available) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: SizedBox(
                          width: 240,
                          child: StreetButton(
                            key: const ValueKey('season_board_global'),
                            label: l10n.seasonBoardGlobal,
                            color: StreetColors.gold,
                            edge: StreetColors.goldEdge,
                            textColor: StreetColors.goldInk,
                            onTap: widget.leaderboards.showAll,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(text, style: WoodText.title);

  Widget _plank({required Widget child, Key? key, EdgeInsets padding = const EdgeInsets.all(14)}) => Container(
        key: key,
        padding: padding,
        decoration: BoxDecoration(
          color: Wood.plaque,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Wood.plaqueEdge, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 3))],
        ),
        child: child,
      );

  /// 倒數、本季最高分、自己的名次、門檻進度。
  Widget _header(ScoreSeason s) {
    final left = s.endsAt.difference(_store.now);
    final days = max(0, left.inDays), hours = max(0, left.inHours - left.inDays * 24);
    final me = _standing?.me;
    return _plank(
      key: const ValueKey('season_board_header'),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(color: NightColors.lantern, borderRadius: BorderRadius.circular(10)),
            child: Text(days > 0 ? l10n.seasonEndsIn(days, hours) : l10n.seasonEndsInHours(max(1, hours)),
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(height: 6),
          Text(l10n.seasonBest(_store.seasonBest(s)),
              style: const TextStyle(color: Wood.ink, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(
            key: const ValueKey('season_board_me'),
            me != null ? l10n.seasonBoardRank(me.rank, max(_standing!.total, me.rank)) : l10n.seasonBoardNotYet,
            style: const TextStyle(color: StreetColors.red, fontSize: 15, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          SeasonProgress(season: s, store: _store),
        ],
      ),
    );
  }

  List<Widget> _rows() {
    if (_loading && _standing == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(color: StreetColors.gold)),
        ),
      ];
    }
    final standing = _standing;
    if (standing == null) {
      return [
        _plank(
          key: const ValueKey('season_board_offline'),
          child: Column(
            children: [
              Text(l10n.seasonBoardOffline, style: WoodText.body.copyWith(fontSize: 15)),
              const SizedBox(height: 8),
              SizedBox(
                width: 160,
                child: StreetButton(
                  key: const ValueKey('season_board_retry'),
                  label: l10n.seasonBoardRetry,
                  color: StreetColors.gold,
                  edge: StreetColors.goldEdge,
                  textColor: StreetColors.goldInk,
                  height: 38,
                  onTap: () => _load(force: true),
                ),
              ),
            ],
          ),
        ),
      ];
    }
    if (standing.top.isEmpty) {
      return [
        _plank(
            child:
                Text(l10n.seasonBoardEmpty, textAlign: TextAlign.center, style: WoodText.body.copyWith(fontSize: 15)))
      ];
    }
    final me = standing.me;
    return [
      for (final e in standing.top) _row(e),
      // 自己不在前幾名：最後面另外列一行
      if (me != null && !standing.top.any((e) => e.uid == me.uid)) ...[
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 2),
          child: Center(child: Text('⋮', style: TextStyle(color: NightColors.mist, fontSize: 18))),
        ),
        _row(me),
      ],
    ];
  }

  Widget _row(SeasonEntry e) {
    final mine = e.uid == widget.board.uid;
    final medal = switch (e.rank) { 1 => '🥇', 2 => '🥈', 3 => '🥉', _ => null };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: GestureDetector(
        key: ValueKey('season_row_${e.uid}'),
        onLongPress: mine ? null : () => _onLongPress(e),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: mine ? const Color(0xFFFFE08A) : Wood.plaque,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: mine ? StreetColors.gold : Wood.plaqueEdge, width: mine ? 2.5 : 1.5),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: medal != null
                    ? Text(medal, style: const TextStyle(fontSize: 22))
                    : Text('${e.rank}',
                        style: const TextStyle(color: Wood.ink, fontSize: 16, fontWeight: FontWeight.w900)),
              ),
              Expanded(
                child: Text(
                  e.shownName(_store.seasonHidden),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Wood.ink, fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
              if (mine)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: StreetColors.red, borderRadius: BorderRadius.circular(8)),
                  child: Text(l10n.seasonBoardYou,
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
                ),
              Text('${e.score}', style: const TextStyle(color: Wood.ink, fontSize: 16, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rewards() => _plank(
        key: const ValueKey('season_board_rewards'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.seasonBoardRewards,
                style: const TextStyle(color: Wood.ink, fontSize: 15, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            for (final line in [
              l10n.seasonRankReward1,
              l10n.seasonRankReward2,
              l10n.seasonRankReward3,
              l10n.seasonRankReward4,
              l10n.seasonRankReward5,
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: CoinText(line, style: WoodText.body),
              ),
          ],
        ),
      );
}
