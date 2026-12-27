import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/season.dart';
import '../l10n/l10n.dart';
import '../services/leaderboard_service.dart';
import '../services/progress_store.dart';
import '../services/season_board_service.dart';
import '../theme.dart';
import '../widgets/home_buttons.dart';
import '../widgets/market_dialog.dart';
import '../widgets/q_home_art.dart';
import '../widgets/season_board_art.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/season_info.dart';
import '../widgets/street_art.dart';
import '../widgets/wood_list.dart';

/// 開賽季排行榜（給 [season] 是看那一季，例如上季）；這個月沒有賽季或排行榜不能用時，改開 Game Center（有的話）。
Future<void> openSeasonBoard(
  BuildContext context, {
  required ProgressStore store,
  required SeasonBoardService board,
  required LeaderboardService leaderboards,
  VoidCallback? onPlay,
  ScoreSeason? season,
}) async {
  if ((season ?? store.season) == null || !board.available) {
    if (leaderboards.available) await leaderboards.showAll();
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) =>
        SeasonBoardScreen(store: store, board: board, leaderboards: leaderboards, onPlay: onPlay, season: season),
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
    this.season,
  });

  final ProgressStore store;

  /// 要看哪一季；沒給是本季。給已經結束的季（入口牌樓的冠軍布條）時，倒數牌寫「這季已經結束」，
  /// 不顯示名次獎勵和「去吃大胃王」。
  final ScoreSeason? season;
  final SeasonBoardService board;
  final LeaderboardService leaderboards;

  /// 「去吃大胃王衝名次」：關掉排行榜後開大胃王。沒給就不顯示按鈕。
  final VoidCallback? onPlay;

  @override
  State<SeasonBoardScreen> createState() => _SeasonBoardScreenState();
}

class _SeasonBoardScreenState extends State<SeasonBoardScreen> {
  ProgressStore get _store => widget.store;
  late final ScoreSeason? _season = widget.season ?? _store.season;

  /// 看的是已經結束的那一季。
  bool get _ended => _season != null && !_season.endsAt.isAfter(_store.now);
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
    Widget option(String id, IconData icon, Color color, String text) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Builder(
            builder: (context) => PressScale(
              key: ValueKey('season_$id'),
              onTap: () => Navigator.of(context).pop(id),
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFF8E8), Color(0xFFF6E2BC)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Wood.plaqueEdge, width: 2),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 2, offset: Offset(0, 2))],
                ),
                child: Row(
                  children: [
                    Icon(icon, color: color, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(text,
                          style: const TextStyle(color: Wood.ink, fontSize: 16, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    const b = MarketFramePainter.border;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: CustomPaint(
            painter: const MarketFramePainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(b + 14, b + 14, b + 14, b + 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 名字兩邊各一小段花邊
                  Row(
                    children: [
                      const Expanded(child: _Flourish(left: true)),
                      Flexible(
                        flex: 3,
                        child: Text(e.shownName(_store.seasonHidden),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Wood.ink, fontSize: 19, fontWeight: FontWeight.w900)),
                      ),
                      const Expanded(child: _Flourish(left: false)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  option('report', Icons.flag_rounded, StreetColors.red, l10n.seasonBoardReport),
                  option('hide', Icons.visibility_off_rounded, Wood.ink, l10n.seasonBoardHide),
                ],
              ),
            ),
          ),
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
    final standing = _standing;
    final me = standing?.me;
    // 自己不在前幾名：固定在畫面最下面，不用捲到底才看得到
    final pinMe = me != null && !standing!.top.any((e) => e.uid == me.uid);
    return NightScaffold(
      title: l10n.home18,
      titleStyle: _titleStyle,
      centerTitle: true,
      actions: [
        Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: CoinBadge(coins: _store.coins)))
      ],
      child: s == null
          ? const SizedBox.shrink()
          : Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(child: BoardBokeh()),
                Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () => _load(force: true),
                        child: ListView(
                          key: const ValueKey('season_board_list'),
                          padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                          children: [
                            _header(s),
                            const SizedBox(height: 14),
                            ..._board(),
                            if (!_ended) ...[
                              const SizedBox(height: 18),
                              _rewards(),
                              const SizedBox(height: 18),
                              ..._buttons(),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (pinMe) _pinnedMe(me),
                  ],
                ),
                // 燈籠串橫過標題列，兩端垂到招牌兩旁
                const Positioned(top: -kToolbarHeight, left: 0, right: 0, child: BoardLanterns()),
              ],
            ),
    );
  }

  /// 頁面標題：金色字、深褐描邊。
  static final _titleStyle = TextStyle(
      color: const Color(0xFFFFE08A),
      fontSize: 26,
      fontWeight: FontWeight.w900,
      letterSpacing: 3,
      shadows: outline(const Color(0xFF5A3016), width: 1.8));

  /// 木板：木紋漸層、深色描邊、四個角釘子。
  Widget _woodPlank(
          {required Widget child, Key? key, EdgeInsets padding = const EdgeInsets.all(14), bool light = true}) =>
      Container(
        key: key,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: light ? const [Color(0xFFFFF1D2), Wood.plaque] : const [Wood.light, Wood.mid],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Wood.outline, width: 2.5),
          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Stack(
          children: [
            for (final a in const [Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight])
              Positioned.fill(
                child: Align(
                  alignment: a,
                  child: Padding(
                    padding: const EdgeInsets.all(7),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(color: Color(0xFFB98A57), shape: BoxShape.circle),
                    ),
                  ),
                ),
              ),
            Padding(padding: padding, child: child),
          ],
        ),
      );

  /// 最上面：雨棚下的賽季招牌。紅布條寫季名、下面吊著倒數牌，木框米色紙上是本季最高分、
  /// 自己的名次、門檻進度，兩邊各掛一顆小燈籠。
  Widget _header(ScoreSeason s) {
    final left = s.endsAt.difference(_store.now);
    final days = max(0, left.inDays), hours = max(0, left.inHours - left.inDays * 24);
    final me = _standing?.me;
    const b = MarketFramePainter.border;
    const cardTop = 50.0;
    return Stack(
      key: const ValueKey('season_board_header'),
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: cardTop),
          child: CustomPaint(
            painter: const MarketFramePainter(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(b + 10, b + 66, b + 10, b + 12),
              child: Column(
                children: [
                  Text(l10n.seasonBest(_store.seasonBest(s)),
                      style: const TextStyle(color: Wood.ink, fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Container(
                    key: const ValueKey('season_board_me'),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: me != null
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFE8503C), Color(0xFFC8321F)])
                          : null,
                      color: me != null ? null : const Color(0x22000000),
                      borderRadius: BorderRadius.circular(16),
                      border: me != null ? Border.all(color: const Color(0xFF8E2414), width: 1.5) : null,
                    ),
                    child: Text(
                      me != null
                          ? l10n.seasonBoardRank(me.rank, max(_standing!.total, me.rank))
                          : l10n.seasonBoardNotYet,
                      style: TextStyle(
                          color: me != null ? Colors.white : Wood.ink, fontSize: 15, fontWeight: FontWeight.w900),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SeasonProgress(season: s, store: _store),
                ],
              ),
            ),
          ),
        ),
        // 雨棚蓋在招牌上緣
        const Positioned(
          top: 0,
          left: -8,
          right: -8,
          height: 76,
          child: IgnorePointer(child: CustomPaint(painter: BigAwningPainter())),
        ),
        // 招牌兩邊的小燈籠
        const Positioned(left: 22, top: cardTop + 12, child: SmallLantern(size: 24, rope: 10)),
        const Positioned(right: 22, top: cardTop + 12, child: SmallLantern(size: 24, rope: 10)),
        // 紅布條＋倒數吊牌
        Positioned(
          top: 32,
          left: 0,
          right: 0,
          child: Column(
            children: [
              RibbonBanner(
                width: 260,
                child: Text(s.title,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                        shadows: outline(const Color(0xFF7A1A10), width: 1.4))),
              ),
              Transform.translate(
                offset: const Offset(0, -6),
                child: HangingTag(
                    text: _ended
                        ? l10n.seasonEnded
                        : days > 0
                            ? l10n.seasonEndsIn(days, hours)
                            : l10n.seasonEndsInHours(max(1, hours))),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 榜單：讀取中、連不上、還沒人上榜，或前三名頒獎台＋第 4 名以後。
  List<Widget> _board() {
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
        _woodPlank(
          key: const ValueKey('season_board_offline'),
          child: Column(
            children: [
              const Text('📡', style: TextStyle(fontSize: 30)),
              const SizedBox(height: 4),
              Text(l10n.seasonBoardOffline, style: WoodText.body.copyWith(fontSize: 15)),
              const SizedBox(height: 10),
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
        _woodPlank(
          child: Column(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 34)),
              const SizedBox(height: 4),
              Text(l10n.seasonBoardEmpty, textAlign: TextAlign.center, style: WoodText.body.copyWith(fontSize: 15)),
            ],
          ),
        ),
      ];
    }
    final podium = standing.top.take(3).toList();
    final rest = standing.top.skip(3);
    return [
      _podium(podium),
      const SizedBox(height: 12),
      for (final e in rest) _row(e),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(l10n.seasonBoardHint,
            textAlign: TextAlign.center, style: const TextStyle(color: NightColors.mist, fontSize: 12)),
      ),
    ];
  }

  /// 前三名頒獎台：第 1 名在中間最高、頭上打光，第 2、3 名在兩邊；每人一面獎牌配一張小吃圖。
  Widget _podium(List<SeasonEntry> top) {
    SeasonEntry? at(int i) => i < top.length ? top[i] : null;
    return SizedBox(
      height: 292,
      child: Stack(
        children: [
          const Positioned.fill(
            bottom: 90,
            child: FractionallySizedBox(widthFactor: 0.5, alignment: Alignment.topCenter, child: Spotlight()),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(flex: 10, child: _step(at(1), 2, 72)),
              Expanded(flex: 11, child: _step(at(0), 1, 98)),
              Expanded(flex: 10, child: _step(at(2), 3, 56)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _step(SeasonEntry? e, int place, double height) {
    final c = MedalColors.places[place - 1];
    final mine = e != null && e.uid == widget.board.uid;
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (e != null) ...[
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              SeasonMedal(
                colors: c,
                image: medalFood(e.shownName(_store.seasonHidden), e.uid),
                size: place == 1 ? 72 : 58,
                mine: mine,
              ),
              if (place == 1) ...[
                const Positioned(left: -14, top: 34, child: Sparkle(size: 12)),
                const Positioned(right: -16, top: 22, child: Sparkle(size: 16)),
                const Positioned(right: -8, bottom: 4, child: Sparkle(size: 9)),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            e.shownName(_store.seasonHidden),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white,
                fontSize: place == 1 ? 16 : 14,
                fontWeight: FontWeight.w900,
                shadows: outline(StreetColors.ink, width: 1.2)),
          ),
          Text('${e.score}',
              style: TextStyle(
                  color: c.face,
                  fontSize: place == 1 ? 18 : 15,
                  fontWeight: FontWeight.w900,
                  shadows: outline(c.ink, width: 1.3))),
          const SizedBox(height: 4),
        ],
        PodiumBlock(place: place, height: height),
      ],
    );
    if (e == null) return content;
    return GestureDetector(
      key: ValueKey('season_row_${e.uid}'),
      behavior: HitTestBehavior.opaque,
      onLongPress: mine ? null : () => _onLongPress(e),
      child: content,
    );
  }

  /// 第 4 名以後：米色木牌一行，左邊褐色圓章寫名次；自己那一行是金色。
  Widget _row(SeasonEntry e, {bool pinned = false}) {
    final mine = e.uid == widget.board.uid;
    return Padding(
      padding: EdgeInsets.only(bottom: pinned ? 0 : 8),
      child: GestureDetector(
        key: ValueKey('season_row_${e.uid}'),
        onLongPress: mine ? null : () => _onLongPress(e),
        child: Container(
          height: 54,
          padding: const EdgeInsets.only(left: 7, right: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: mine ? const [Color(0xFFFFEDB0), Color(0xFFFFC94A)] : const [Color(0xFFFFF6E2), Color(0xFFF3DDB4)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: mine ? const Color(0xFFB0700E) : Wood.edge, width: 2.5),
            boxShadow: [
              if (mine) const BoxShadow(color: Color(0x99FFC21A), blurRadius: 12),
              const BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 3)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: mine ? const [Color(0xFFE8503C), Color(0xFFB82A1A)] : const [Wood.light, Wood.edge],
                  ),
                  border: Border.all(color: mine ? StreetColors.redInk : Wood.outline, width: 2),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Text('${e.rank}',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            shadows: outline(mine ? StreetColors.redInk : Wood.outline, width: 1))),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  e.shownName(_store.seasonHidden),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Wood.ink, fontSize: 17, fontWeight: FontWeight.w900),
                ),
              ),
              if (mine)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                  decoration: BoxDecoration(
                    color: StreetColors.red,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: StreetColors.redInk, width: 1.2),
                  ),
                  child: Text(l10n.seasonBoardYou,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
                ),
              Text('${e.score}', style: const TextStyle(color: Wood.ink, fontSize: 18, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }

  /// 自己不在榜上前幾名時，固定在最下面：一塊木板上放自己那一行。
  Widget _pinnedMe(SeasonEntry me) => DecoratedBox(
        decoration: const BoxDecoration(
          boxShadow: [BoxShadow(color: Color(0x88000000), blurRadius: 10, offset: Offset(0, -3))],
        ),
        child: WoodPanel(
          radius: 0,
          depth: 0,
          seed: 3,
          child: SafeArea(
            top: false,
            child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), child: _row(me, pinned: true)),
          ),
        ),
      );

  /// 名次獎勵：一排可以左右滑的卡片，上面是獎品圖，下面寫名次和內容。
  Widget _rewards() {
    const lantern = SmallLantern(size: 26, rope: 0);
    Widget trophy(Color? tint, double size) {
      final img = Image.asset(HomeArt.trophy, width: size, height: size, excludeFromSemantics: true);
      if (tint == null) return img;
      return ColorFiltered(colorFilter: ColorFilter.mode(tint, BlendMode.modulate), child: img);
    }

    Widget silver(double size) => ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            0.3, 0.55, 0.15, 0, 40, //
            0.3, 0.55, 0.15, 0, 45,
            0.3, 0.55, 0.15, 0, 60,
            0, 0, 0, 1, 0,
          ]),
          child: trophy(null, size),
        );

    final cards = <(Widget, String, String, (Color, Color, Color))>[
      (
        Row(mainAxisSize: MainAxisSize.min, children: [trophy(null, 46), const Sparkle(size: 12)]),
        l10n.seasonRankTier1,
        l10n.seasonRankBody1,
        (const Color(0xFFFFE9A6), const Color(0xFFE0A21C), const Color(0xFF7A4A00)),
      ),
      (
        Row(mainAxisSize: MainAxisSize.min, children: [
          silver(42),
          trophy(const Color(0xFFE8A27A), 34),
        ]),
        l10n.seasonRankTier2,
        l10n.seasonRankBody2,
        (const Color(0xFFE3EAF4), const Color(0xFF8E9BB0), const Color(0xFF34405A)),
      ),
      (
        lantern,
        l10n.seasonRankTier3,
        l10n.seasonRankBody3,
        (const Color(0xFFFFDCD2), const Color(0xFFD8644E), const Color(0xFF8A2414)),
      ),
      (
        const Text('🎁', style: TextStyle(fontSize: 34)),
        l10n.seasonRankTier4,
        l10n.seasonRankBody4,
        (const Color(0xFFD5ECFF), const Color(0xFF5B9BD5), const Color(0xFF1E4B73)),
      ),
      (
        const Text('🎟️', style: TextStyle(fontSize: 34)),
        l10n.seasonRankTier5,
        l10n.seasonRankBody5,
        (const Color(0xFFD5F3E0), StreetColors.green, StreetColors.greenInk),
      ),
    ];
    return Column(
      key: const ValueKey('season_board_rewards'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(l10n.seasonBoardRewards, style: WoodText.title),
            const Spacer(),
            Text(l10n.seasonBoardSwipe, style: const TextStyle(color: NightColors.mist, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: cards.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final (icon, tier, body, (face, edge, ink)) = cards[i];
              // 外框是獎牌色，裡面再一圈白色細框
              return Container(
                width: 138,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color.lerp(edge, Colors.white, 0.35)!, edge],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Color.lerp(edge, Colors.black, 0.35)!, width: 1.5),
                  boxShadow: [
                    if (i == 0) const BoxShadow(color: Color(0x88FFC21A), blurRadius: 12),
                    const BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 3)),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [face, Colors.white]),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xAAFFFFFF), width: 1.5),
                  ),
                  child: Column(
                    children: [
                      SizedBox(height: 50, child: Center(child: icon)),
                      const SizedBox(height: 2),
                      Text(tier, style: TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(body,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w800, height: 1.4)),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  List<Widget> _buttons() => [
        if (widget.onPlay != null)
          Center(
            child: SizedBox(
              width: 250,
              child: StreetButton(
                key: const ValueKey('season_board_play'),
                label: '🍜 ${l10n.seasonBoardPlay}',
                color: StreetColors.red,
                edge: StreetColors.redInk,
                height: 50,
                fontSize: 17,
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
              width: 250,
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
      ];
}

/// 首頁的賽季橫幅：「🏆 1 月新春賽季・你是第 57 名 ›」，點了開賽季排行榜。
/// 名次先用上次讀到的，同時在背景讀一次（有快取，不會每次都連網）。
class SeasonBanner extends StatefulWidget {
  const SeasonBanner({super.key, required this.store, required this.board, required this.onTap});

  final ProgressStore store;
  final SeasonBoardService board;
  final VoidCallback onTap;

  @override
  State<SeasonBanner> createState() => _SeasonBannerState();
}

class _SeasonBannerState extends State<SeasonBanner> {
  @override
  void initState() {
    super.initState();
    final s = widget.store.season;
    if (s != null) {
      unawaited(syncSeasonScore(widget.store, widget.board).then((_) => widget.board.loadMe(s)).then((_) {
        if (mounted) setState(() {});
      }));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store.season;
    if (s == null) return const SizedBox.shrink();
    final me = widget.board.cachedMe(s);
    return Center(
      child: GestureDetector(
        key: const ValueKey('home_season_banner'),
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 5, 10, 5),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFFFE08A), Color(0xFFFFC21A)]),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: StreetColors.goldEdge, width: 2.5),
            boxShadow: const [
              BoxShadow(color: Color(0x88FFC21A), blurRadius: 12),
              BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🏆', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  me != null ? l10n.seasonBannerRank(s.title, me.rank) : l10n.seasonBannerOpen(s.title),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: StreetColors.goldInk, fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: StreetColors.goldInk, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

/// 長按選單標題兩邊的花邊：一條細線末端一顆小閃光。
class _Flourish extends StatelessWidget {
  const _Flourish({required this.left});
  final bool left;

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: left
                ? const [Color(0x00B07A2E), Color(0xFFB07A2E)]
                : const [Color(0xFFB07A2E), Color(0x00B07A2E)],
          ),
        ),
      ),
    );
    const dot = Sparkle(size: 10);
    return Row(children: left ? [line, dot] : [dot, line]);
  }
}
