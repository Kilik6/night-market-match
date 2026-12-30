import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/sound_service.dart';
import '../widgets/play_ticket.dart';
import 'daily_screen.dart';
import '../game/season.dart';
import '../game/wheel.dart';
import '../widgets/stall_dialog.dart';
import '../widgets/coin.dart';
import '../widgets/flavor_cutlet.dart';
import '../widgets/home_buttons.dart';
import '../widgets/match_effects.dart';
import '../widgets/night_scaffold.dart';
import '../game/cooking.dart' show StallOrderRules;
import '../game/game_booth.dart';
import '../game/stall.dart';
import '../game/night_market_data.dart';
import '../game/stall_customers.dart';
import '../game/street_crowd.dart';
import '../game/street_trip.dart';
import '../game/stall_decor.dart';
import '../game/stall_event.dart';
import '../widgets/stall_event_dialogs.dart';
import '../widgets/stall_party.dart';
import '../theme.dart';
import '../widgets/fish_stall_info.dart';
import '../widgets/served_food.dart';
import '../widgets/season_board_art.dart';
import '../widgets/street_art.dart';
import '../widgets/season_info.dart';
import '../widgets/tutorial.dart';
import '../services/season_board_service.dart';
import 'season_board_screen.dart';
import 'booth_round.dart';
import 'game_launcher.dart';
import 'level_select_screen.dart' show openStallResult;
import 'shop_screen.dart';
import 'stall_screen.dart';

/// 街上的一攤。
/// 夜市街的攤位，由左到右。最右邊兩間（[soonA]、[soonB]）還沒有玩法，一直拉著鐵門。
enum StreetStall { mine, cards, fish, champion, coins, balloons, rings, pinball, soonA, soonB }

/// 夜市街：橫向的一條街，點攤位小人就走過去，下面跳出這攤的玩法。
/// 記憶翻牌攤裡有夜市大胃王、每日挑戰、夜市走透透；我的攤位可以領收入、升級。
class StreetScreen extends StatefulWidget {
  const StreetScreen({super.key, required this.launcher, this.onTopUp});

  final GameLauncher launcher;

  /// 金幣旁的「＋」（打開商店儲值）。
  /// 金幣旁的綠色＋：打開商店的儲值分頁，回來後金幣會更新。
  final Future<void> Function()? onTopUp;

  /// 測試用：指定進夜市街時發生的突發事件（跳過機率，開張天數和每天一次照樣檢查）。
  @visibleForTesting
  static StallEvent? debugForceEvent;

  /// 開發用：debug 版建置時加 `--dart-define=DEV_OPEN_STALL=balloons`（或 rings、pinball、fish⋯⋯[StreetStall] 的名字），
  /// 開 App 後跳過首頁直接進夜市街、站在那一攤前面，方便在模擬器上看。正式版（release）一律是 null。
  static StreetStall? get devStall {
    const name = String.fromEnvironment('DEV_OPEN_STALL');
    if (!kDebugMode || name.isEmpty) return null;
    return StreetStall.values.where((s) => s.name == name).firstOrNull;
  }

  @override
  State<StreetScreen> createState() => _StreetScreenState();
}

/// 警察在街上的狀態。
enum _Police { running, arrived, leaving }

/// 網紅在街上的狀態。
enum _Guest { walking, posing, leaving }

/// 主角的表情：平常是揮手笑臉；警察來了驚慌，被沒收大哭、之後暫停營業期間難過（看廣告復業就不哭了），躲過得意。
enum _Mood {
  normal('assets/street/player.png'),
  panic('assets/street/player_panic.png'),
  cry('assets/street/player_cry.png'),
  sad('assets/street/player_sad.png'),
  smug('assets/street/player_smug.png');

  const _Mood(this.image);
  final String image;
}

class _StreetScreenState extends State<StreetScreen> with TickerProviderStateMixin {
  /// 夜市街插畫（3:1），高度撐滿街景區，左右捲動。
  static const _artAspect = streetArtWidth / 576;

  /// 各攤在插畫上的中心 x（以圖寬 1728 計）。
  /// 金幣攤是 tools/make_coin_stall.swift 放進插畫的，後面三間即將開張往右移了一格；
  /// 冠軍攤位（948）是 tools/make_champion_slot.swift 插進撈金魚攤旁邊的，金幣攤以右又往右移了一格。
  /// 最右邊兩間即將開張（2053、2274）是 tools/make_soon_slots.swift 加的。
  static const _stallCenters = [285.0, 505.0, 727.0, 948.0, 1169.0, 1390.0, 1612.0, 1832.0, 2053.0, 2274.0];
  static const _stallHalfW = 100.0;

  /// 攤位（遮雨棚到櫃台）的上下緣、地面（小孩腳底）的 y，以圖高 576 計。
  static const _stallTop = 100.0;

  /// 我的攤位頂端：多層樓外觀比較高，人氣標記、擂台小旗子、金幣泡泡和頭上的箭頭跟著往上（不會比一般攤位低）。
  double get _mineTop => min(_stallTop, StallLook.of(_launcher.store.stallLevel).roofOnStreet ?? _stallTop);
  static const _stallBottom = 395.0;
  static const _feetY = 532.0;

  /// 我的攤位木招牌（插畫上留空）寫字的範圍，以圖寬 1728 計。
  static const _signRect = Rect.fromLTRB(243, 185, 328, 206);

  /// 還沒開張時蓋在我的攤位上的圖，和它在插畫上的範圍（以圖寬 1728 計）。
  static const _closedArt = 'assets/street/mine_closed.png';
  static const _closedRect = Rect.fromLTWH(183.9, 126.6, 204.2, 268.4);

  /// 撈金魚攤開幕前蓋上去的鐵門（tools/make_fish_closed.swift 從第 5 攤剪下來），和它的範圍（同上）。

  /// 蓋掉插畫上那三張板凳的木板，和它的範圍（同上）。
  static const _counterArt = 'assets/street/mine_lv1_counter.jpg';
  static const _counterRect = Rect.fromLTWH(474 / 4096 * 1728, 777 / 4096 * 1728, 407 / 4096 * 1728, 165 / 4096 * 1728);

  // 攤車升級後的外觀蓋在插畫上的範圍改成每個外觀自己的 StallLook.streetRect（多層樓的比較高）。

  double _centerX(StreetStall s) => _stallCenters[s.index] * _scale;

  /// 路人在攤位前停下來的位置：避開攤位正中間（玩家站的地方），泡泡才不會蓋住「你」。
  static const _mineStop = 215.0;
  static const _mineStopRight = 365.0;
  static const _cardsStop = 455.0;
  static const _cardsStop2 = 560.0;
  static const _balloonsStop = 1453.0;
  static const _pinballStop = 1769.0;
  static const _ringsStop = 1549.0;

  /// 冠軍攤位前面：站在街上看，不走到櫃台。
  static const _championStop = 1011.0;
  static const _fishStop = 790.0;
  static const _coinsStop = 1266.0;

  /// 站到攤位櫃台前面時腳踩的位置（以圖高 576 計）。
  static const _counterY = 418.0;

  /// 街上的路人：隨機走進來、停幾攤說說話，再走出去（[StreetCrowd]）。
  late final _crowd = StreetCrowd(_dinerRandom);
  bool _crowdReady = false;

  /// 每一趟的行程（照 [StreetVisit.id]）。
  final _plans = <int, _Walker>{};

  /// 街的兩頭外面。
  static const _streetEnds = (left: -70.0, right: streetArtWidth + 70);

  _Walker _planOf(StreetVisit v) => _plans[v.id] ??= () {
        _Stop end(bool left) => _Stop(left ? _streetEnds.left : _streetEnds.right);
        final stops = [end(v.fromLeft)];
        for (final (n, spot) in v.spots.indexed) {
          final (double x, _Line line, bool counter) = switch (spot) {
            StreetSpot.mineLeft => (_mineStop, _Line.mine, false),
            StreetSpot.mineRight => (_mineStopRight, _Line.mine, false),
            // 往上走到攤位前面玩
            StreetSpot.cards => (_cardsStop, _Line.cardsToo, true),
            StreetSpot.cardsRight => (_cardsStop2, _Line.cards, true),
            StreetSpot.fish =>
              _boothOpen(GameBooth.goldfish) ? (_fishStop, _Line.fish, true) : (_fishStop, _Line.comingSoon, false),
            StreetSpot.champion => (_championStop, _Line.champion, false),
            StreetSpot.coins => (_coinsStop, _Line.coins, false),
            StreetSpot.balloons => _boothOpen(GameBooth.balloons)
                ? (_balloonsStop, _Line.balloons, true)
                : (_balloonsStop, _Line.comingSoon, false),
            StreetSpot.rings => _boothOpen(GameBooth.rings)
                ? (_ringsStop, _Line.rings, true)
                : (_ringsStop, _Line.comingSoon, false),
            StreetSpot.pinball => _boothOpen(GameBooth.pinball)
                ? (_pinballStop, _Line.pinball, true)
                : (_pinballStop, _Line.comingSoon, false),
          };
          if (!counter) {
            stops.add(_Stop(x, pause: 2.4, line: line, turn: v.turns[n]));
            continue;
          }
          final onLeft = stops.last.x < x;
          final goLeft = n + 1 < v.spots.length ? !v.fromLeft : v.toLeft;
          stops
            ..add(_Stop(x + (onLeft ? -30 : 30)))
            ..add(_Stop(x, y: _counterY, pause: 3.2, line: line, turn: v.turns[n]))
            ..add(_Stop(x + (goLeft ? -30 : 30)));
        }
        stops.add(end(v.toLeft));
        return _Walker(v.who.image,
            stops: stops,
            feetY: v.laneY,
            speed: v.speed,
            startX: v.startX,
            height: v.who.height,
            facesLeft: v.who.facesLeft);
      }();

  /// 街上的人走完一趟、離開了。
  void _visitDone(StreetVisit v) {
    if (!mounted) return;
    setState(() => _dropVisit(v));
  }

  void _dropVisit(StreetVisit v) {
    _crowd.leave(v);
    _plans.remove(v.id);
    _walkerAt.remove(v.who.image);
  }

  /// 輪流放人進來逛街。
  void _syncCrowd() {
    if (_opening) return;
    final first = _launcher.store.stallCustomer;
    final soon = [for (var n = 0; n < 4; n++) StallCustomers.of(first + n)];
    final away = {
      for (final c in _customers) c.image,
      for (final s in _seated)
        if (s.who case final who?) who.image,
      ..._leavers.keys,
    };
    final busy = {
      ...away,
      if (_fansHere || _guest != null)
        for (final f in _fans) f.image,
      if (_tour != null)
        for (final m in _tourMembers) m.image,
      // 還沒開張：開張時走過來的兩位先不出現
      if (!_launcher.store.stallOpened)
        for (final c in soon.take(2)) c.image,
    };
    final next = _launcher.store.stallOpened ? soon : const <StallCustomer>[];
    if (!_crowdReady) {
      _crowdReady = true;
      _crowd.fill(streetArtWidth, busy: busy, soon: next);
    } else if (!MediaQuery.of(context).disableAnimations) {
      _crowd.refill(_queueSec, busy: busy, away: away, soon: next);
    }
  }

  Widget _passerby(StreetVisit v, double k, Set<String> dining, List<StallCustomer> customers, {bool? nearer}) =>
      _Passerby(
          key: ValueKey('walker_${v.id}_$nearer'),
          walker: _planOf(v),
          scale: k,
          say: _say,
          quiet: _intro,
          alarmAt: _alarmAt,
          alarmLine: _alarmLine,
          seenAt: _walkerAt,
          onDone: nearer ?? true ? () => _visitDone(v) : null,
          away: dining.contains(v.who.image) || customers.any((c) => c.image == v.who.image),
          nearer: nearer);

  /// 我的攤位現在生意好不好（有開張、有食材、人氣夠）。
  bool get _mineBusy {
    final store = _launcher.store;
    if (!store.stallOpened) return false;
    final stats = store.stallStats;
    return stats.stock > 0 && stats.busy;
  }

  /// 路人的台詞：同一個地方有好幾句輪流講；我的攤位那幾句看生意好不好，提醒玩家去顧攤。
  String _say(_Line line, int round) {
    final store = _launcher.store;
    final List<String> lines;
    switch (line) {
      case _Line.cards:
        lines = [l10n.street36, l10n.street38, l10n.street39];
      case _Line.cardsToo:
        lines = [l10n.street37, l10n.street40, l10n.street41];
      case _Line.fish:
        lines = [l10n.street76, l10n.street77, l10n.street78, l10n.street79, l10n.street80];
      case _Line.coins:
        lines = [l10n.street81, l10n.street82, l10n.street83, l10n.street84, l10n.street85];
      case _Line.comingSoon:
        lines = [l10n.street42, l10n.street43, l10n.street44];
      case _Line.balloons:
        lines = [
          l10n.streetLineBalloons1,
          l10n.streetLineBalloons2,
          l10n.streetLineBalloons3,
          l10n.streetLineBalloons4,
          l10n.streetLineBalloons5,
        ];
      case _Line.rings:
        lines = [
          l10n.streetLineRings1,
          l10n.streetLineRings2,
          l10n.streetLineRings3,
          l10n.streetLineRings4,
          l10n.streetLineRings5,
        ];
      case _Line.pinball:
        lines = [
          l10n.streetLinePinball1,
          l10n.streetLinePinball2,
          l10n.streetLinePinball3,
          l10n.streetLinePinball4,
          l10n.streetLinePinball5,
        ];
      case _Line.champion:
        // 還沒有冠軍（攤位掛「虛位以待」）講另一組
        lines = _shownChampion == null
            ? [
                l10n.streetLineChampionNone1,
                l10n.streetLineChampionNone2,
                l10n.streetLineChampionNone3,
                l10n.streetLineChampionNone4,
                l10n.streetLineChampionNone5,
              ]
            : [
                l10n.streetLineChampion1,
                l10n.streetLineChampion2,
                l10n.streetLineChampion3,
                l10n.streetLineChampion4,
                l10n.streetLineChampion5,
              ];
      case _Line.mine:
        final stats = store.stallStats;
        if (!store.stallOpened) {
          lines = [l10n.street32, l10n.street45];
        } else if (stats.soldOut && !stats.quiet) {
          lines = [l10n.stallSoldOutLine1, l10n.stallSoldOutLine2, l10n.stall30];
        } else if (stats.deserted) {
          lines = [l10n.street33, l10n.street46, l10n.street47];
        } else if (stats.busy) {
          lines = [l10n.street35, l10n.street48, l10n.street49];
        } else {
          lines = [l10n.street34, l10n.street50, l10n.street51];
        }
    }
    return lines[round % lines.length];
  }

  final _scroll = ScrollController();

  /// 畫面跟著小人走的捲動。自己一格一格 jumpTo，不用 animateTo：捲動區在 animateTo 期間會忽略點擊，
  /// 走路途中點攤位（例如點兩下我的攤位）就會被吃掉。
  late final _follow = AnimationController(vsync: this)..addListener(_onFollow);
  double _followFrom = 0;
  double _followTo = 0;

  void _onFollow() {
    if (!_scroll.hasClients) return;
    final t = Curves.easeInOut.transform(_follow.value);
    _scroll.jumpTo(_followFrom + (_followTo - _followFrom) * t);
  }

  /// 站在哪一攤。一進來在自己的攤位；新手導覽還沒走完的在翻牌攤（導覽指著那裡的「夜市走透透」）。
  late StreetStall _at = StreetScreen.devStall ?? (_launcher.store.tutorialDone ? StreetStall.mine : StreetStall.cards);
  bool _facingLeft = false;

  /// 插畫原尺寸到畫面的比例（街景區高度 ÷ 576）。
  double _scale = 1;
  double _viewport = 0;

  GameLauncher get _launcher => widget.launcher;

  /// 上一季的冠軍（擺在撈金魚攤旁邊的冠軍攤位）；還沒讀到或沒有是 null，攤位掛「虛位以待」。
  SeasonChampion? _champion;

  /// 本季目前第一名：還沒有結束的賽季時（第一季期間），入口牌樓的布條先掛他。
  SeasonChampion? _leader;

  /// 冠軍攤位和牌樓布條擺的人：上季冠軍，沒有的話是本季目前第一名。
  SeasonChampion? get _shownChampion => _champion ?? _leader;

  /// 擺的是本季目前第一名（賽季還沒結束，隨時可能換人）。
  bool get _leaderShown => _champion == null && _leader != null;

  @override
  void initState() {
    super.initState();
    // 翻牌攤的賽季按鈕顯示名次：背景讀一次榜單（有快取）
    final season = _launcher.store.season;
    if (season != null && _launcher.seasonBoard.available) {
      unawaited(syncSeasonScore(_launcher.store, _launcher.seasonBoard)
          .then((_) => _launcher.seasonBoard.loadMe(season))
          .then((_) {
        if (mounted) setState(() {});
      }));
    }
    // 冠軍攤位：上一季的第 1 名（有快取）；自己的攤位外觀有變也送上去
    final last = _launcher.store.lastSeason;
    if (_launcher.seasonBoard.available) {
      unawaited(syncStallShowcase(_launcher.store, _launcher.seasonBoard));
      if (last != null) {
        _champion = _launcher.seasonBoard.cachedChampion(last);
        unawaited(_launcher.seasonBoard.loadChampion(last).then((c) {
          if (mounted && c != null) setState(() => _champion = c);
        }));
      } else if (season != null) {
        // 還沒有上季冠軍：牌樓先掛本季目前第一名（一小時更新一次）
        _leader = _launcher.seasonBoard.cachedChampion(season);
        unawaited(_launcher.seasonBoard.loadChampion(season).then((c) {
          if (mounted && c != null) setState(() => _leader = c);
        }));
      }
    }
    final store = _launcher.store;
    if (!store.stallOpened && !store.streetIntroSeen) {
      // 第一次來、攤位還沒開張：鏡頭留在街口，主角從牌樓走進來
      _intro = true;
      _introAt = _introStart;
      _at = StreetStall.mine;
      WidgetsBinding.instance.addPostFrameCallback((_) => _playIntro());
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollTo(_at, animate: false);
        // 上次看完（或看到一半離開）開場白還沒取名：補問
        _nameStall();
      });
    }
    // 在夜市街也會有客人來點餐（排第一位的小妹妹站到櫃台前等）；每秒看一次，順便更新等待倒數
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkOrder());
    _orderClock = Timer.periodic(const Duration(seconds: 1), (_) => _checkOrder());
    // 換週後攤位旁的擂台小旗子才會出現
    store.syncRival().then((_) async {
      if (!mounted) return;
      setState(() {});
      await _maybeBoothOpening();
      if (mounted) _maybeEvent();
    });
  }

  // ---------- 客人點餐 ----------

  Timer? _orderClock;
  bool _checkingOrder = false;

  /// 上次畫的時候有沒有點餐單。
  bool _orderShown = false;

  /// 看要不要來新的點餐單、等太久的客人走掉（和攤位頁同一套規則）。進了別的頁面先不動。
  Future<void> _checkOrder() async {
    if (!mounted || _checkingOrder || _servedFood != null || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final store = _launcher.store;
    if (!store.stallOpened) return;
    _checkingOrder = true;
    await store.maybeNewStallOrder(_launcher.random ?? Random());
    _checkingOrder = false;
    // 有單時每秒重畫（倒數）；單剛被做掉或過期也要重畫一次，把泡泡收掉
    final has = store.stallOrder != null;
    if (mounted && (has || _orderShown)) setState(() {});
    _orderShown = has;
  }

  // ---------- 突發事件 ----------

  /// 事件進行中（警察跑過來、小遊戲、通知）：不能點攤位和箭頭。
  bool _eventRunning = false;

  /// 警察在街上的狀態；null 是不在街上。
  _Police? _police;

  /// 警察的位置（以圖寬 1728 計，腳的中心）和這一段要跑多久。
  double _policeX = 0;
  Duration _policeTime = Duration.zero;
  String? _policeLine;

  /// 警燈閃。
  bool _siren = false;
  late final _sirenAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));

  /// 排隊客人踮腳、粉絲輪流說話的循環。
  late final _queueAnim = AnimationController(vsync: this, duration: queueCycle)..addListener(_countQueueRounds);

  /// 網紅剛走、粉絲和記者從右邊走進來（之後進夜市街就直接站好）。
  late final _fansIn = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600), value: 1);
  static const queueCycle = Duration(seconds: 20);

  /// [_queueAnim] 繞了幾圈（[_queueSec] 用它接成不斷往前的時間）。
  int _queueRound = 0;
  double _queueLast = 0;
  void _countQueueRounds() {
    if (_queueAnim.value < _queueLast) _queueRound++;
    _queueLast = _queueAnim.value;
    if (mounted) _watchSeats();
  }

  /// 網紅在街上的狀態、位置（以圖寬 1728 計，腳的中心）、這一段走多久、說的話。
  _Guest? _guest;
  double _guestX = 0;
  Duration _guestTime = Duration.zero;
  String? _guestLine;
  static const _influencer = 'assets/street/influencer.png';

  /// 觀光團：導遊舉旗帶團員從右邊走來、停在攤位前買、往左走掉。[_tourLine] 是第 [_tourTalker] 位在說話。
  _Guest? _tour;
  double _tourX = 0;
  Duration _tourTime = Duration.zero;
  int? _tourTalker;
  String? _tourLine;

  /// 觀光團成員（第一位是導遊，舉著旗子），都戴紅帽子。[dx] 是跟導遊差多遠，[dy] 是腳往前多少（錯開前後排）。
  /// 圖都面向左（觀光團一路往左走），導遊的圖連旗子，所以比較高。
  static const _tourMembers = [
    (image: 'assets/street/tour_guide.png', dx: 0.0, dy: 16.0, height: 134.0),
    (image: 'assets/street/tour_auntie.png', dx: 46.0, dy: 4.0, height: 104.0),
    (image: 'assets/street/tour_uncle.png', dx: 86.0, dy: 22.0, height: 108.0),
    (image: 'assets/street/tour_girl.png', dx: 126.0, dy: 8.0, height: 102.0),
    (image: 'assets/street/tour_grandma.png', dx: 164.0, dy: 24.0, height: 98.0),
    (image: 'assets/street/tour_boy.png', dx: 202.0, dy: 12.0, height: 96.0),
  ];

  /// 導遊停在主角右邊。
  static double get _tourStop => _stallCenters[StreetStall.mine.index] + 75;

  /// 拍照的閃光：整個街景白一下再淡掉。
  late final _flashAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));

  static const _policeRun = 'assets/street/police_run.png';
  static const _policeWalk = 'assets/street/police_walk.png';
  static const _policeStand = 'assets/street/police_stand.png';

  /// 主角現在的表情和事件後說的話；過一下子 [_moodTimer] 會換回平常。
  _Mood _mood = _Mood.normal;
  String? _playerLine;
  Timer? _moodTimer;

  /// 暫停營業結束那一刻換回笑臉用。
  Timer? _pauseTimer;

  /// 畫出來的表情：事件中照事件；被警察沒收、暫停營業期間一直難過。
  _Mood get _shownMood {
    if (_mood != _Mood.normal) return _mood;
    final until = _launcher.store.stallPausedUntil;
    if (until == null) return _Mood.normal;
    _pauseTimer ??= Timer(until.difference(DateTime.now()) + const Duration(seconds: 1), () {
      _pauseTimer = null;
      if (mounted) setState(() {});
    });
    return _Mood.sad;
  }

  /// 警察跑過來、吹哨的時候（或網紅走過來拍照），路人閃開（看 [_Passerby.alarmAt]）。
  double? get _alarmAt => _police == _Police.running ||
          _police == _Police.arrived ||
          _guest == _Guest.walking ||
          _guest == _Guest.posing ||
          _tour == _Guest.walking ||
          _tour == _Guest.posing
      ? _policeStop
      : null;

  /// 路人閃開時喊的話。
  String get _alarmLine => _guest != null
      ? l10n.event25
      : _tour != null
          ? l10n.event31
          : l10n.event19;

  /// 警察停在我的攤位右邊。
  static double get _policeStop => _stallCenters[StreetStall.mine.index] + 95;

  /// debug 版建置時用 `--dart-define=FORCE_STALL_EVENT=police`（或 influencer、tourGroup）指定事件，每次進夜市街都會發生，方便試玩；
  /// 正式版只理測試用的 [StreetScreen.debugForceEvent]。
  static StallEvent? get _forcedEvent {
    if (StreetScreen.debugForceEvent case final e?) return e;
    return _trialEvent;
  }

  static StallEvent? get _trialEvent {
    const name = String.fromEnvironment('FORCE_STALL_EVENT');
    if (!kDebugMode || name.isEmpty) return null;
    return StallEvent.values.where((e) => e.name == name).firstOrNull;
  }

  /// 每天第一次進夜市街抽突發事件：警察從街尾跑過來抄攤，網紅和觀光團已經生效，跳通知。
  Future<void> _maybeEvent() async {
    if (_eventRunning || _intro) return;
    final store = _launcher.store;
    final rolled = await store.rollDailyStallEvent(_launcher.random ?? Random(),
        force: _forcedEvent, everyTime: _trialEvent != null);
    if (rolled == null || !mounted) return;
    setState(() => _eventRunning = true);
    // 等換頁動畫跑完
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    if (rolled.event == StallEvent.police) {
      await _policeRaid();
    } else if (rolled.event == StallEvent.influencer) {
      await _influencerVisit();
    } else {
      await _tourVisit(rolled.coins ~/ max(1, store.stallStats.price), rolled.coins);
    }
    if (mounted) setState(() => _eventRunning = false);
  }

  Future<void> _wait(Duration d) => Future<void>.delayed(d);

  /// 等「站在畫面外」那一格真的畫出來，接著改位置才會走進來，不會直接出現在攤位前。
  Future<void> _placed() async {
    await _wait(const Duration(milliseconds: 50));
    await WidgetsBinding.instance.endOfFrame;
  }

  /// 網紅從畫面右邊走到我的攤位旁，路人圍過來看，舉自拍棒「喀擦」拍照（閃光），主角得意；
  /// 跳出加持通知，網紅揮手往右走掉。
  Future<void> _influencerVisit() async {
    final sounds = _launcher.sounds;
    final still = MediaQuery.of(context).disableAnimations;
    if (_at != StreetStall.mine) {
      setState(() => _eventRunning = false);
      _goTo(StreetStall.mine);
      setState(() => _eventRunning = true);
    } else {
      _scrollTo(StreetStall.mine, duration: const Duration(milliseconds: 600));
    }
    final offscreen = _viewport / max(0.001, _scale) + 80;
    setState(() {
      _guest = _Guest.walking;
      _guestX = _policeStop + offscreen;
      _guestTime = Duration.zero;
      _guestLine = null;
    });
    await _placed();
    if (!mounted) return;
    final walk = still ? const Duration(milliseconds: 1) : const Duration(milliseconds: 1800);
    setState(() {
      _guestX = _policeStop;
      _guestTime = walk;
    });
    await _wait(walk + const Duration(milliseconds: 100));
    if (!mounted) return;
    setState(() {
      _guest = _Guest.posing;
      _guestLine = l10n.event23;
    });
    await _wait(Duration(milliseconds: still ? 400 : 1200));
    if (!mounted) return;
    sounds.play(Sfx.shutter);
    if (!still) _flashAnim.forward(from: 0);
    setState(() => _mood = _Mood.smug);
    await _wait(Duration(milliseconds: still ? 300 : 900));
    if (!mounted) return;
    sounds.play(Sfx.win);
    final store = _launcher.store;
    await showStallEventNotice(context, StallEvent.influencer,
        look: StallLook.of(store.stallLevel), stallName: store.stallName);
    if (!mounted) return;
    final leave = still ? const Duration(milliseconds: 1) : const Duration(milliseconds: 2400);
    setState(() {
      _guest = _Guest.leaving;
      _guestLine = l10n.event24;
      _guestX = _policeStop + offscreen;
      _guestTime = leave;
    });
    await _wait(leave + const Duration(milliseconds: 100));
    if (!mounted) return;
    setState(() {
      _guest = null;
      _guestLine = null;
      _mood = _Mood.normal;
    });
    // 看到貼文的粉絲和記者跟著來了
    if (!still) _fansIn.forward(from: 0);
  }

  /// 街上的網紅：走過來、拍照、走掉。
  Widget _guestLayer(double k) {
    if (_guest == null) return const SizedBox.shrink();
    final moving = _guest != _Guest.posing;
    final leaving = _guest == _Guest.leaving;
    final h = 118 * k;
    final w = h * 0.67;
    const bubbleH = 34.0;
    // 網紅停在畫面右緣附近：泡泡往左長，右邊對齊她的右邊，才不會被切掉
    const boxW = 220.0;
    return AnimatedPositioned(
      key: const ValueKey('street_influencer'),
      duration: _guestTime,
      curve: leaving ? Curves.easeIn : Curves.easeOut,
      left: _guestX * k + w / 2 - boxW,
      top: (_feetY + 8) * k - h - bubbleH,
      width: boxW,
      child: IgnorePointer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              height: bubbleH,
              child: _guestLine == null
                  ? null
                  : Align(
                      alignment: Alignment.bottomRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SpeechBubble(_guestLine!, key: const ValueKey('street_influencer_line')),
                      ),
                    ),
            ),
            SizedBox(
              width: w,
              height: h,
              child: _WalkBob(
                walking: moving,
                child: Transform.flip(
                  flipX: leaving,
                  child: Image.asset(_influencer,
                      key: ValueKey('street_influencer_${_guest!.name}'),
                      height: h,
                      alignment: Alignment.bottomCenter,
                      excludeFromSemantics: true),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 觀光團：導遊舉旗帶團從畫面右邊走到攤位前，團員輪流喊著買（金幣聲），跳通知後導遊喊「下一站」，全團往左走掉。
  /// 食材賣完就沒買到，導遊說下次再來。
  Future<void> _tourVisit(int portions, int coins) async {
    final sounds = _launcher.sounds;
    final still = MediaQuery.of(context).disableAnimations;
    if (_at != StreetStall.mine) {
      setState(() => _eventRunning = false);
      _goTo(StreetStall.mine);
      setState(() => _eventRunning = true);
    } else {
      _scrollTo(StreetStall.mine, duration: const Duration(milliseconds: 600));
    }
    final offscreen = _viewport / max(0.001, _scale) + 80;
    // 團員剛好已經在街上逛：看不到的就當作跟團一起來，看得到的繼續逛，團裡就不畫他
    _tourSkip.clear();
    for (final m in _tourMembers) {
      final visit = _crowd.of(m.image);
      final x = _walkerAt[m.image]?.dx;
      if (visit != null && (x == null || x < _leftOut || x > _rightOut)) {
        _dropVisit(visit);
      } else if (visit != null || _leavers.containsKey(m.image)) {
        _tourSkip.add(m.image);
      }
    }
    setState(() {
      _tour = _Guest.walking;
      _tourX = _tourStop + offscreen;
      _tourTime = Duration.zero;
      _tourTalker = null;
      _tourLine = null;
    });
    await _placed();
    if (!mounted) return;
    final walk = still ? const Duration(milliseconds: 1) : const Duration(milliseconds: 2600);
    setState(() {
      _tourX = _tourStop;
      _tourTime = walk;
    });
    // 最後一位晚一點到
    await _wait(walk + Duration(milliseconds: still ? 0 : 180 * (_tourMembers.length - 1) + 100));
    if (!mounted) return;
    setState(() => _tour = _Guest.posing);
    // 停下來才開口（泡泡跟著停好的位置，走路途中不說話）。who 是第幾位團員，-1 是主角。
    // 庫存不夠十份：主角慌張說只剩幾份，導遊全包；賣完了：主角道歉，導遊說下次再來。
    final full = portions >= StallEventRules.tourPortions;
    final script = <({int who, String line, bool coin, _Mood mood})>[
      (who: 0, line: l10n.event30, coin: false, mood: _Mood.normal),
      if (coins == 0) ...[
        (who: -1, line: l10n.event41, coin: false, mood: _Mood.panic),
        (who: 0, line: l10n.event36, coin: false, mood: _Mood.panic),
      ] else ...[
        (who: 0, line: l10n.event35, coin: full, mood: full ? _Mood.smug : _Mood.normal),
        if (!full) ...[
          (who: -1, line: l10n.event39(portions), coin: false, mood: _Mood.panic),
          (who: 0, line: l10n.event40, coin: true, mood: _Mood.smug),
          (who: 1, line: l10n.event34, coin: false, mood: _Mood.smug),
        ] else ...[
          (who: 2, line: l10n.event32, coin: true, mood: _Mood.smug),
          (who: 1, line: l10n.event34, coin: true, mood: _Mood.smug),
          (who: 3, line: l10n.event33, coin: true, mood: _Mood.smug),
        ],
      ],
    ];
    for (final step in script) {
      setState(() {
        _tourTalker = step.who >= 0 ? _tourVoice(step.who) : null;
        _tourLine = step.who >= 0 ? step.line : null;
        _playerLine = step.who < 0 ? step.line : null;
        _mood = step.mood;
      });
      if (step.coin) sounds.play(Sfx.coin);
      await _wait(Duration(milliseconds: still ? 200 : 1100));
      if (!mounted) return;
    }
    setState(() => _playerLine = null);
    sounds.play(Sfx.win);
    await showStallEventNotice(context, StallEvent.tourGroup, portions: portions, coins: coins);
    if (!mounted) return;
    setState(() {
      _tourTalker = 0;
      _tourLine = l10n.event37;
    });
    await _wait(Duration(milliseconds: still ? 200 : 1100));
    if (!mounted) return;
    final leave = still ? const Duration(milliseconds: 1) : const Duration(milliseconds: 3400);
    setState(() {
      _tour = _Guest.leaving;
      _tourTalker = null;
      _tourLine = null;
      _tourX = -_tourMembers.last.dx - 200;
      _tourTime = leave;
    });
    await _wait(leave + Duration(milliseconds: still ? 0 : 180 * (_tourMembers.length - 1) + 100));
    if (!mounted) return;
    setState(() {
      _tour = null;
      _tourTalker = null;
      _tourLine = null;
      _mood = _Mood.normal;
    });
  }

  final _tourSkip = <String>{};

  /// 第 [who] 位要說話；他不在團裡（在街上逛或排隊）就換別的團員說。
  int _tourVoice(int who) {
    final gone = {for (final c in _customers) c.image, ..._tourSkip};
    bool here(int i) => !gone.contains(_tourMembers[i].image);
    if (who == 0 || here(who)) return who;
    for (var i = 1; i < _tourMembers.length; i++) {
      if (here(i)) return i;
    }
    return 0;
  }

  /// 街上的觀光團：每位團員各自一層（一起走、後面的晚一點點），說話的人頭上有泡泡。
  List<Widget> _tourLayer(double k) {
    final tour = _tour;
    if (tour == null) return const [];
    const bubbleH = 30.0;
    const boxW = 170.0;
    final queued = {for (final c in _customers) c.image, ..._tourSkip};
    return [
      // 後面的團員先畫、導遊最前面；正在說話的人最後畫，泡泡不會被別人蓋住
      for (final i in [
        for (var n = _tourMembers.length - 1; n >= 0; n--)
          if (n != _tourTalker) n,
        if (_tourTalker case final t?) t,
      ])
        // 已經在我的攤位排隊的那位不跟團走，免得同時看到兩個他
        if (!queued.contains(_tourMembers[i].image))
          () {
            final m = _tourMembers[i];
            final h = m.height * k;
            final x = (_tourX + m.dx) * k;
            // 說話的人在畫面外就不顯示泡泡；靠右邊緣的往左推
            final screenX = x - (_scroll.hasClients ? _scroll.offset : 0);
            final talking = _tourTalker == i && _tourLine != null && screenX > 0 && screenX < _viewport;
            final nudge = talking ? min(0.0, _viewport - 8 - (screenX + boxW / 2)) : 0.0;
            return AnimatedPositioned(
              key: ValueKey('street_tour_$i'),
              duration: _tourTime + Duration(milliseconds: _tourTime > const Duration(milliseconds: 10) ? 180 * i : 0),
              curve: tour == _Guest.leaving ? Curves.easeIn : Curves.easeOut,
              left: x - boxW / 2,
              top: (_feetY + m.dy) * k - h - bubbleH,
              width: boxW,
              child: IgnorePointer(
                child: Column(
                  children: [
                    SizedBox(
                      height: bubbleH,
                      child: talking
                          ? Transform.translate(
                              offset: Offset(nudge, 0),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SpeechBubble(_tourLine!, key: const ValueKey('street_tour_line')),
                              ),
                            )
                          : null,
                    ),
                    _WalkBob(
                      walking: tour != _Guest.posing,
                      child: Image.asset(m.image,
                          key: i == 0 ? ValueKey('street_tour_${tour.name}') : null,
                          height: h,
                          excludeFromSemantics: true),
                    ),
                  ],
                ),
              ),
            );
          }(),
    ];
  }

  /// 拍照的閃光。
  Widget _flashLight() => Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            key: const ValueKey('street_flash'),
            animation: _flashAnim,
            builder: (context, _) => ColoredBox(
              color: Colors.white.withValues(alpha: 0.85 * (1 - Curves.easeOut.transform(_flashAnim.value))),
            ),
          ),
        ),
      );

  /// 警燈閃、鏡頭移到我的攤位，警察從畫面右邊外面跑過來吹哨，接著玩「快收攤！」。
  /// 結束後警察往右走掉：躲過會抓頭說「咦？人呢？」，被抓會撂下一句話（攤位掛「暫停營業」）。
  Future<void> _policeRaid() async {
    final store = _launcher.store;
    final sounds = _launcher.sounds;
    final still = MediaQuery.of(context).disableAnimations;
    if (_at != StreetStall.mine) {
      setState(() => _eventRunning = false);
      _goTo(StreetStall.mine);
      setState(() => _eventRunning = true);
    } else {
      _scrollTo(StreetStall.mine, duration: const Duration(milliseconds: 600));
    }
    final offscreen = _viewport / max(0.001, _scale) + 80;
    setState(() {
      _siren = true;
      _police = _Police.running;
      _mood = _Mood.panic;
      _policeX = _policeStop + offscreen;
      _policeTime = Duration.zero;
      _policeLine = null;
    });
    if (!still) _sirenAnim.repeat(reverse: true);
    sounds.play(Sfx.siren);
    await _placed();
    if (!mounted) return;
    final run = still ? const Duration(milliseconds: 1) : const Duration(milliseconds: 1700);
    setState(() {
      _policeX = _policeStop;
      _policeTime = run;
    });
    await _wait(run + const Duration(milliseconds: 100));
    if (!mounted) return;
    sounds.play(Sfx.whistle);
    setState(() {
      _police = _Police.arrived;
      _policeLine = l10n.event17;
    });
    await _wait(Duration(milliseconds: still ? 400 : 1100));
    if (!mounted) return;
    final escaped = await showPoliceGame(
      context,
      flavors: store.stallFlavors,
      look: StallLook.of(store.stallLevel),
      random: _launcher.random,
      seconds: still ? StallEventRules.policeSecondsRelaxed : StallEventRules.policeSeconds,
      onEscaped: () async {
        sounds.play(Sfx.coin);
        await store.policeEscaped();
      },
      onCaught: store.policeCaught,
      onReopen: _reopenWithAd,
      sounds: sounds,
    );
    if (!mounted) return;
    _sirenAnim.stop();
    if (!escaped) sounds.play(Sfx.lose);
    // 躲過：警察在視窗的動畫裡就撲空走掉了，主角推著車回來得意一下
    if (escaped) {
      setState(() {
        _siren = false;
        _police = null;
        _policeLine = null;
        _mood = _Mood.smug;
        _playerLine = l10n.event21;
      });
      await _wait(Duration(milliseconds: still ? 1 : 900));
      if (!mounted) return;
      _calmDown();
      return;
    }
    // 被抓：警察撂下一句話，轉身往右走掉
    final reopened = store.stallPausedUntil == null;
    final leave = still ? const Duration(milliseconds: 1) : const Duration(milliseconds: 2400);
    setState(() {
      _siren = false;
      _police = _Police.leaving;
      // 看廣告復業了就不撂狠話，主角直接開心
      _policeLine = reopened ? null : l10n.event20(StallEventRules.pause.inMinutes);
      _policeX = _policeStop + offscreen;
      _policeTime = leave;
      _mood = _Mood.cry;
    });
    // 警察走開一點（泡泡不會疊在一起）主角才說話
    final talkAt = still ? Duration.zero : const Duration(milliseconds: 1100);
    await _wait(talkAt);
    if (!mounted) return;
    setState(() {
      if (reopened) _mood = _Mood.smug;
      _playerLine = reopened ? l10n.eventReopenDone : l10n.event22;
    });
    await _wait(leave - talkAt + const Duration(milliseconds: 100));
    if (!mounted) return;
    setState(() {
      _police = null;
      _policeLine = null;
    });
    _calmDown();
  }

  /// 再過一下子恢復笑臉（可以先走動）。
  void _calmDown() {
    _moodTimer?.cancel();
    _moodTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) {
        setState(() {
          _mood = _Mood.normal;
          _playerLine = null;
        });
      }
    });
  }

  /// 街上的警察：跑過來、吹哨、小遊戲結束後走掉。
  Widget _policeLayer(double k) {
    if (_police == null) return const SizedBox.shrink();
    final running = _police == _Police.running;
    final leaving = _police == _Police.leaving;
    final h = 120 * k;
    final w = h * 0.75;
    final x = _policeX;
    final line = _policeLine;
    const bubbleH = 34.0;
    return AnimatedPositioned(
      key: const ValueKey('street_police'),
      duration: _policeTime,
      curve: running ? Curves.easeOut : Curves.easeIn,
      left: x * k - w / 2,
      top: (_feetY + 8) * k - h - bubbleH,
      width: max(w, 150),
      child: IgnorePointer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: bubbleH,
              child: line == null
                  ? null
                  : Align(
                      alignment: Alignment.bottomLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SpeechBubble(line, key: const ValueKey('street_police_line')),
                      ),
                    ),
            ),
            SizedBox(
              width: w,
              height: h,
              child: _WalkBob(
                walking: running || leaving,
                child: Transform.flip(
                  flipX: leaving,
                  child: Image.asset(
                      switch (_police!) {
                        _Police.running => _policeRun,
                        _Police.arrived => _policeStand,
                        _Police.leaving => _policeWalk,
                      },
                      key: ValueKey('street_police_${_police!.name}'),
                      height: h,
                      alignment: Alignment.bottomCenter,
                      excludeFromSemantics: true),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 畫面上方紅藍交替的警燈。
  Widget _sirenLight() => Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 140,
        child: IgnorePointer(
          child: AnimatedBuilder(
            key: const ValueKey('street_siren'),
            animation: _sirenAnim,
            builder: (context, _) {
              final t = _sirenAnim.value;
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(t < 0.5 ? -0.7 : 0.7, -1),
                    radius: 1.6,
                    colors: [
                      (t < 0.5 ? const Color(0xFFFF2A2A) : const Color(0xFF2A6BFF))
                          .withValues(alpha: 0.75 - 0.5 * (t - 0.5).abs()),
                      Colors.transparent,
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );

  @override
  void dispose() {
    for (final t in _openTimers) {
      t.cancel();
    }
    _introTimer?.cancel();
    _orderClock?.cancel();
    _openAnim.dispose();
    _boothAnim.dispose();
    _sirenAnim.dispose();
    _queueAnim.dispose();
    _serveAnim.dispose();
    _fansIn.dispose();
    _flashAnim.dispose();
    _moodTimer?.cancel();
    _pauseTimer?.cancel();
    _follow.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ── 進場開場白 ────────────────────────────────────────────
  // 主角從「夜市入口」牌樓走進來 → 走到準備中的攤位 → 說要先賺開張費 → 走去翻牌攤接新手導覽。
  // 金幣已經夠的人留在自己的攤位前，直接可以開張。

  /// 主角腳踩的位置（以圖寬 1728、圖高 576 計）：畫面外 → 穿過牌樓 → 我的攤位前。
  static const _introStart = Offset(-60, 500);
  static const _introGate = Offset(150, 506);

  /// 牌樓前面那根柱子的輪廓：主角走進來時要被它擋住，才像從牌樓下穿過。
  static const _gatePillar = [
    Offset(24.5, 327), Offset(54.4, 327), Offset(54.4, 474), Offset(59.5, 475), //
    Offset(61.6, 522), Offset(52, 528), Offset(26, 528), Offset(17.3, 522), Offset(21, 475), Offset(24.5, 474),
  ];

  /// 每句話沒有點的話停多久。
  static const introLineTime = Duration(milliseconds: 2500);

  /// 正在播進場開場白（期間不能點攤位）。
  bool _intro = false;
  Offset? _introAt;
  String? _introLine;
  bool _introSkipped = false;
  Timer? _introTimer;
  VoidCallback? _introResume;

  /// 等 [time]；按跳過會提早結束。回傳 false 表示不用再演下去。
  Future<bool> _introWait(Duration time) async {
    if (!mounted || _introSkipped) return false;
    final done = Completer<void>();
    void finish() {
      _introTimer?.cancel();
      if (!done.isCompleted) done.complete();
    }

    _introResume = finish;
    _introTimer = Timer(time, finish);
    await done.future;
    _introResume = null;
    return mounted && !_introSkipped;
  }

  /// 走到 [to]；減少動態效果時直接站過去。
  Future<bool> _introWalk(Offset to, Duration time) {
    final still = MediaQuery.of(context).disableAnimations;
    setState(() {
      _introLine = null;
      _introAt = to;
      _walkTime = still ? const Duration(milliseconds: 1) : time;
      _walking = !still;
      _facingLeft = false;
    });
    return _introWait(_walkTime);
  }

  Future<bool> _introSay(String line) {
    setState(() => _introLine = line);
    return _introWait(introLineTime);
  }

  /// 開場白後一定要幫攤位取名字，取好才能繼續。
  Future<void> _nameStall() async {
    if (!mounted || !_launcher.store.mustNameStall) return;
    await renameStall(context, _launcher, required: true);
    if (mounted) setState(() {});
  }

  Future<void> _playIntro() async {
    final store = _launcher.store;
    await store.markStreetIntroSeen();
    final atStall = Offset(_stallCenters[StreetStall.mine.index], _feetY);
    // 等換頁動畫跑完再走進來
    if (await _introWait(const Duration(milliseconds: 400)) &&
        await _introWalk(_introGate, const Duration(milliseconds: 1500)) &&
        await _introSay(l10n.street63)) {
      _scrollTo(StreetStall.mine, duration: const Duration(milliseconds: 1000));
      if (await _introWalk(atStall, const Duration(milliseconds: 1000)) && await _introSay(l10n.street64)) {
        await _introSay(store.canOpenStall ? l10n.street66 : l10n.street65(StallStats.openCost));
      }
    }
    if (!mounted) return;
    setState(() => _introLine = null);
    await _nameStall();
    if (!mounted) return;
    setState(() {
      _intro = false;
      _introLine = null;
      _introAt = null;
      _walkTime = const Duration(milliseconds: 500);
    });
    if (store.canOpenStall) {
      _scrollTo(StreetStall.mine);
    } else {
      _goTo(StreetStall.cards);
    }
  }

  /// 點畫面：正在說話就換下一句；走路途中不理會。
  void _introTap() {
    if (_introLine != null) _introResume?.call();
  }

  void _skipIntro() {
    _introSkipped = true;
    _introResume?.call();
  }

  /// 主角頭上的開場白。
  /// 主角頭上的對話泡泡（開場白、事件後的反應）；[cx] 是主角在街景上的 x。
  Widget _introBubble(double k, double playerTop, double height, String line, double cx,
      {Key key = const ValueKey('street_intro_line')}) {
    const boxW = 250.0;
    final left = max(10.0, cx - boxW / 2);
    return Positioned(
      left: left,
      width: boxW,
      bottom: height - playerTop + 6,
      child: IgnorePointer(
        child: Align(
          alignment: Alignment(((cx - left) / boxW * 2 - 1).clamp(-1.0, 1.0), 1),
          heightFactor: 1,
          child: Semantics(
            liveRegion: true,
            child: Container(
              key: key,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Wood.outline, width: 2),
                boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 3))],
              ),
              child: CoinText(
                line,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Wood.ink, fontSize: 16, fontWeight: FontWeight.w900, height: 1.3),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── 遊戲攤開幕（[GameBooth]） ──────────────────────────────
  // 達成開幕條件，回到夜市街：走到那一攤 → 鐵門捲上去 → 煙火、彩帶、「遊戲攤解鎖囉！」
  // → 開幕視窗（第一次免費玩一次）。

  /// 開幕動畫總長。
  static const boothOpeningDuration = Duration(milliseconds: 2600);

  late final _boothAnim = AnimationController(vsync: this, duration: boothOpeningDuration)
    ..addListener(() {
      if (_boothOpening != null) setState(() {});
    });

  /// 正在開幕的遊戲攤；null 是沒有在播。
  GameBooth? _boothOpening;
  final List<_OpenBurst> _boothBursts = [];

  double _boothPhase(double a, double b) => ((_boothAnim.value - a) / (b - a)).clamp(0.0, 1.0);

  /// 遊戲攤在哪一格。
  static StreetStall _stallOf(GameBooth b) => switch (b) {
        GameBooth.goldfish => StreetStall.fish,
        GameBooth.balloons => StreetStall.balloons,
        GameBooth.rings => StreetStall.rings,
        GameBooth.pinball => StreetStall.pinball,
      };

  /// 這一格是哪個遊戲攤（不是遊戲攤是 null）。
  static GameBooth? _boothAt(StreetStall s) => switch (s) {
        StreetStall.fish => GameBooth.goldfish,
        StreetStall.balloons => GameBooth.balloons,
        StreetStall.rings => GameBooth.rings,
        StreetStall.pinball => GameBooth.pinball,
        _ => null,
      };

  /// 遊戲攤開幕了沒（開幕動畫播放中也還算鐵門拉著）。
  bool _boothOpen(GameBooth b) => _launcher.store.boothOpen(b) && _boothOpening != b;

  Widget Function() _boothPage(GameBooth b) => switch (b) {
        GameBooth.goldfish => _launcher.goldfish,
        GameBooth.balloons => _launcher.balloons,
        GameBooth.rings => _launcher.rings,
        GameBooth.pinball => _launcher.pinball,
      };

  /// 還沒開幕的說明：差什麼才開幕。
  String _boothSoon(GameBooth b) {
    final store = _launcher.store;
    if (b == GameBooth.goldfish) return l10n.boothFishSoon(b.level, store.boothLevelsLeft(b));
    return switch (b.goal) {
      BoothGoal.tour => l10n.boothSoonTour(boothName(b), b.level, store.boothLevelsLeft(b)),
      BoothGoal.fishStall => l10n.boothSoonFish(boothName(b), b.level, store.boothProgress(b)),
      BoothGoal.myStall => l10n.boothSoonStall(boothName(b), b.level, store.boothProgress(b)),
    };
  }

  /// 鐵門上掛的開幕進度。
  String _boothProgressText(GameBooth b) {
    final now = min(b.level, _launcher.store.boothProgress(b));
    return switch (b.goal) {
      BoothGoal.tour => l10n.boothProgress(now, b.level),
      BoothGoal.fishStall => l10n.boothProgressFish(now, b.level),
      BoothGoal.myStall => l10n.boothProgressStall(now, b.level),
    };
  }

  /// 遊戲攤：開幕前點了說明怎麼開幕；第一次免費，之後用遊戲券。
  Future<void> _openBooth(GameBooth b) async {
    final store = _launcher.store;
    if (!store.boothOpen(b)) {
      _toast(_boothSoon(b));
      return;
    }
    if (store.boothFreePlay(b)) {
      if (_opening) return;
      await store.useBoothFreePlay(b);
      Economy.event('booth_free_play', {'booth': b.name});
      if (mounted) await _open(_boothPage(b)());
      return;
    }
    await _openWithTicket(_boothPage(b));
  }

  /// 有剛開幕、還沒播過動畫的遊戲攤就播（每攤只播一次；同時好幾攤就一攤一攤播）。
  Future<void> _maybeBoothOpening() async {
    final store = _launcher.store;
    if (!mounted || _intro || _eventRunning || _opening || _boothOpening != null) return;
    final booth = GameBooth.values.where(store.boothOpeningPending).firstOrNull;
    if (booth == null) return;
    await store.markBoothOpened(booth);
    Economy.event('booth_unlock', {'booth': booth.name});
    if (!mounted) return;
    final shift = Offset(_stallCenters[_stallOf(booth).index] - _stallCenters[StreetStall.mine.index], 0);
    if (!MediaQuery.of(context).disableAnimations) {
      setState(() => _boothOpening = booth);
      _goTo(_stallOf(booth));
      await Future<void>.delayed(_walkTime + const Duration(milliseconds: 250));
      if (!mounted) return;
      _launcher.sounds.play(Sfx.shutter);
      for (var i = 0; i < _openFireworks.length; i++) {
        _openTimers.add(Timer(boothOpeningDuration * 0.4 + const Duration(milliseconds: 140) * i, () {
          if (!mounted) return;
          if (i == 0) _launcher.sounds.play(Sfx.win);
          final (at, intensity) = _openFireworks[i];
          setState(() => _boothBursts.add(_OpenBurst(at + shift, intensity, _burstSeed++)));
        }));
      }
      await _boothAnim.forward(from: 0).orCancel.catchError((_) {});
      if (!mounted) return;
      setState(() {
        _boothOpening = null;
        _boothBursts.clear();
      });
    } else {
      setState(() {});
    }
    final fish = booth == GameBooth.goldfish;
    final free = await showDialog<bool>(
      context: context,
      builder: (context) => StallDialog(
        title: fish ? l10n.boothOpenTitle : l10n.boothOpenTitleNamed(boothName(booth)),
        face: 'assets/street/player_smug.png',
        actions: [
          StallDialogButton(
              key: const ValueKey('booth_later'),
              label: l10n.boothLater,
              primary: false,
              onTap: () => Navigator.of(context).pop(false)),
          StallDialogButton(
              key: const ValueKey('booth_free_play'),
              label: fish ? l10n.boothFreePlay : l10n.boothFreePlayAny,
              onTap: () => Navigator.of(context).pop(true)),
        ],
        children: [
          StallDialogNote(switch (booth) {
            GameBooth.goldfish => l10n.boothOpenBody,
            GameBooth.balloons => l10n.boothOpenBodyBalloons,
            GameBooth.rings => l10n.boothOpenBodyRings,
            GameBooth.pinball => l10n.boothOpenBodyPinball,
          }),
        ],
      ),
    );
    if (!mounted) return;
    setState(() {});
    if (free == true) {
      await _openBooth(booth);
    } else {
      // 還有別攤也剛開幕：接著播
      await _maybeBoothOpening();
    }
  }

  /// 蓋在夜市街插畫上的攤位圖（整個攤位含遮雨棚、燈籠，透明背景；tools/make_booth_art.swift）：
  /// 記憶翻牌攤、撈金魚攤、金幣攤一直蓋著；射氣球、套圈圈、彈珠台開幕後才蓋（插畫上那一格是鐵門）。
  /// 數字都是原圖（864×1152）的像素：[awning] 遮雨棚寬、[bottom] 櫃台底、[cropTop]／[cropHeight] 圖檔裁的範圍、
  /// [shutter] 開幕動畫捲上去的鐵門範圍（兩根柱子之間、招牌下緣到櫃台前緣）。
  static const _boothArts = <StreetStall, _BoothArt>{
    StreetStall.cards: _BoothArt('cards', awning: 776, bottom: 1074, cropTop: 60, cropHeight: 1070),
    StreetStall.fish: _BoothArt('goldfish',
        awning: 787,
        bottom: 1107,
        cropTop: 60,
        cropHeight: 1070,
        shutter: Rect.fromLTWH(105, 442, 652, 463),
        shutterArt: 'assets/street/booth_shutter_goldfish.png'),
    StreetStall.coins: _BoothArt('coins', awning: 788, bottom: 1096, cropTop: 60, cropHeight: 1070),
    StreetStall.balloons: _BoothArt('balloons', awning: 737, bottom: 1067, cropTop: 100, cropHeight: 980),
    StreetStall.rings: _BoothArt('rings', awning: 737, bottom: 1067, cropTop: 100, cropHeight: 980),
    StreetStall.pinball: _BoothArt('pinball', awning: 737, bottom: 1067, cropTop: 100, cropHeight: 980),
  };

  /// 每攤的遮雨棚在街上一樣寬（剛好蓋過插畫上的遮雨棚），櫃台底對齊地面。
  static const _boothAwningWidth = 737 * 0.28;
  static const _boothGround = 382.0;

  static Rect _boothArtRect(StreetStall s) {
    final a = _boothArts[s]!;
    final scale = _boothAwningWidth / a.awning;
    final cx = _stallCenters[s.index];
    return Rect.fromLTWH(cx - 432 * scale, _boothGround - (a.bottom - a.cropTop) * scale, 864 * scale, a.cropHeight * scale);
  }

  static Rect _boothOpenRect(GameBooth b) => _boothArtRect(_stallOf(b));

  /// 鐵門（撈金魚攤開幕前一直拉著；其他遊戲攤只有開幕動畫時蓋上去捲起來）。
  static Rect _boothRollRect(GameBooth b) {
    final s = _stallOf(b);
    final a = _boothArts[s]!;
    final scale = _boothAwningWidth / a.awning;
    final o = _boothArtRect(s);
    final r = a.shutter;
    return Rect.fromLTWH(o.left + r.left * scale, o.top + (r.top - a.cropTop) * scale, r.width * scale, r.height * scale);
  }

  /// 掛開幕進度的那一格：撈金魚攤是新攤位的鐵門，其他攤是插畫上的鐵門。
  static Rect _boothShutterRect(GameBooth b) {
    if (b == GameBooth.goldfish) return _boothRollRect(b);
    final cx = _stallCenters[_stallOf(b).index];
    return Rect.fromLTWH(cx - 84, 170, 168, 208);
  }

  /// 記憶翻牌攤、撈金魚攤、金幣攤的攤位圖（一直蓋在插畫上）。
  List<Widget> _staticBoothLayers(double k) => [
        for (final s in const [StreetStall.cards, StreetStall.fish, StreetStall.coins])
          if (_boothArtRect(s) case final r)
            Positioned(
              left: r.left * k,
              top: r.top * k,
              width: r.width * k,
              height: r.height * k,
              child: IgnorePointer(
                child: Image.asset(_boothArts[s]!.art,
                    key: ValueKey('street_${s.name}_art'), fit: BoxFit.fill, excludeFromSemantics: true),
              ),
            ),
      ];

  /// 遊戲攤的鐵門：開幕前拉著（掛開幕進度），開幕動畫時捲上去。
  List<Widget> _boothShutterLayers(double k) => [for (final b in GameBooth.values) ..._boothShutter(b, k)];

  List<Widget> _boothShutter(GameBooth b, double k) {
    final store = _launcher.store;
    final opening = _boothOpening == b;
    final open = store.boothOpen(b);
    final fish = b == GameBooth.goldfish;
    final o = _boothOpenRect(b);
    final r = _boothShutterRect(b);
    final roll = _boothRollRect(b);
    final h = roll.height * k;
    // 鐵門往上捲：露出的高度越來越少，看起來像一片片收進上面
    final shown = opening ? 1 - Curves.easeInOut.transform(_boothPhase(0.05, 0.4)) : 1.0;
    return [
      // 開著的攤位（射氣球、套圈圈、彈珠台）
      if (!fish && (open || opening))
        Positioned(
          left: o.left * k,
          top: o.top * k,
          width: o.width * k,
          height: o.height * k,
          child: IgnorePointer(
            child: Image.asset('assets/street/booth_${b.name}.png',
                key: ValueKey('street_${b.name}_open'), fit: BoxFit.fill, excludeFromSemantics: true),
          ),
        ),
      // 鐵門：撈金魚攤開幕前一直蓋著；其他攤只有開幕動畫時蓋上去捲起來（平常插畫上就是鐵門）
      if ((fish && (!open || opening)) || (!fish && opening))
        Positioned(
          left: roll.left * k,
          top: roll.top * k,
          width: roll.width * k,
          height: h * shown,
          child: IgnorePointer(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.bottomCenter,
                minHeight: h,
                maxHeight: h,
                child: Image.asset(_boothArts[_stallOf(b)]!.shutterArt,
                    key: ValueKey(fish ? 'street_fish_closed' : 'street_${b.name}_closed'),
                    fit: BoxFit.fill,
                    excludeFromSemantics: true),
              ),
            ),
          ),
        ),
      if (!open && !opening)
        Positioned(
          left: r.left * k,
          width: r.width * k,
          top: (r.top + r.height * (fish ? 0.66 : 0.72)) * k,
          child: IgnorePointer(
            child: Center(
              child: Container(
                key: ValueKey(fish ? 'street_fish_progress' : 'street_${b.name}_progress'),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: StreetColors.red,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: StreetColors.gold, width: 2),
                ),
                child: Text(
                  _boothProgressText(b),
                  style: const TextStyle(color: StreetColors.gold, fontSize: 12, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  /// 開幕動畫的煙火、彩帶、「遊戲攤解鎖囉！」。
  List<Widget> _boothOpeningLayers(double k) {
    if (_boothOpening == null) return const [];
    final cx = _stallCenters[_stallOf(_boothOpening!).index];
    final banner = Curves.elasticOut.transform(_boothPhase(0.45, 0.65));
    return [
      Positioned(
        left: (cx - 140) * k,
        top: 0,
        width: 280 * k,
        height: _stallBottom * k,
        child: IgnorePointer(
          child: CustomPaint(painter: ConfettiPainter(progress: _boothPhase(0.4, 1))),
        ),
      ),
      for (final b in _boothBursts)
        Positioned(
          left: b.at.dx * k - MatchBurst.size / 2,
          top: b.at.dy * k - MatchBurst.size / 2,
          child: IgnorePointer(
            child: MatchBurst(
              key: ObjectKey(b),
              intensity: b.intensity,
              seed: b.seed,
              onDone: () {
                if (mounted) setState(() => _boothBursts.remove(b));
              },
            ),
          ),
        ),
      // 「遊戲攤解鎖囉！」一定排成一行：框放寬，真的放不下就整個等比縮小，不換行
      Positioned(
        left: (cx - 170) * k,
        width: 340 * k,
        top: 285 * k,
        child: IgnorePointer(
          child: Opacity(
            opacity: _boothPhase(0.45, 0.5),
            child: Transform.scale(
              scale: banner,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    key: const ValueKey('street_booth_banner'),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3F8FD6),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StreetColors.gold, width: 2.5),
                      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 3))],
                    ),
                    child: Text(
                      l10n.boothOpenBanner,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                          color: StreetColors.gold, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  // ── 開張動畫 ──────────────────────────────────────────────
  // 0s「準備中」淡出 → 0.5s 燈籠一盞盞亮 → 1s 煙火＋彩帶 → 1.5s 招牌換名字、「開張大吉！」
  // → 2s 兩位客人走到櫃台前 → 3s 進攤位。

  /// 開張動畫總長。
  static const openingDuration = Duration(milliseconds: 3000);

  late final _openAnim = AnimationController(vsync: this, duration: openingDuration)
    ..addListener(() {
      if (_opening) setState(() {});
    });

  /// 正在播開張動畫（期間不能點別的攤位）。
  bool _opening = false;
  final List<Timer> _openTimers = [];
  final List<_OpenBurst> _openBursts = [];
  int _burstSeed = 0;

  /// 開張動畫在 [a]～[b]（0～1）之間的進度。
  double _openPhase(double a, double b) => _opening ? ((_openAnim.value - a) / (b - a)).clamp(0.0, 1.0) : 1.0;

  /// 攤位上燈籠的位置（以圖寬 1728、圖高 576 計）：兩盞大的掛在柱子上，一排小的掛在小雨棚下。
  static const _lanterns = [
    Offset(211, 207), Offset(359, 207), //
    Offset(236, 253), Offset(262, 251), Offset(274, 251), Offset(287, 251), //
    Offset(300, 251), Offset(312, 251), Offset(333, 253),
  ];

  /// 煙火在攤位上方炸開的位置與大小。
  static const _openFireworks = [
    (Offset(285, 95), 9),
    (Offset(215, 140), 7),
    (Offset(355, 130), 8),
    (Offset(250, 60), 7),
    (Offset(325, 55), 8),
  ];

  Future<void> _playOpening() async {
    if (MediaQuery.of(context).disableAnimations) {
      _toast(l10n.street61);
      return;
    }
    setState(() => _opening = true);
    for (var i = 0; i < _openFireworks.length; i++) {
      _openTimers.add(Timer(openingDuration * 0.33 + const Duration(milliseconds: 140) * i, () {
        if (!mounted) return;
        if (i == 0) _launcher.sounds.play(Sfx.win);
        final (at, intensity) = _openFireworks[i];
        setState(() => _openBursts.add(_OpenBurst(at, intensity, _burstSeed++)));
      }));
    }
    await _openAnim.forward(from: 0).orCancel.catchError((_) {});
    if (!mounted) return;
    setState(() {
      _opening = false;
      _openBursts.clear();
    });
  }

  /// 開張動畫的圖層：燈籠亮光、煙火、彩帶、「開張大吉！」。
  List<Widget> _openingLayers(double k) {
    if (!_opening) return const [];
    final cx = _stallCenters[StreetStall.mine.index];
    final banner = Curves.elasticOut.transform(_openPhase(0.5, 0.68));
    return [
      // 燈籠一盞一盞亮起來：亮光先放大再收成光暈，最後淡掉換成插畫上亮著的燈籠
      for (var i = 0; i < _lanterns.length; i++)
        () {
          final on = _openPhase(0.17 + i * 0.022, 0.24 + i * 0.022);
          final fade = 1 - _openPhase(0.85, 1);
          final r = (i < 2 ? 34.0 : 16.0) * k * (0.6 + 0.6 * Curves.easeOutBack.transform(on));
          return Positioned(
            left: _lanterns[i].dx * k - r,
            top: _lanterns[i].dy * k - r,
            width: r * 2,
            height: r * 2,
            child: IgnorePointer(
              child: Opacity(
                opacity: (on * fade).clamp(0.0, 1.0),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [Color(0xCCFFE7A0), Color(0x66FF9A3C), Color(0x00FF7A2C)]),
                  ),
                ),
              ),
            ),
          );
        }(),
      // 彩帶從攤位上方灑下來
      Positioned(
        left: (cx - 140) * k,
        top: 0,
        width: 280 * k,
        height: _stallBottom * k,
        child: IgnorePointer(
          child: CustomPaint(
            key: const ValueKey('street_opening_confetti'),
            painter: ConfettiPainter(progress: _openPhase(0.33, 1)),
          ),
        ),
      ),
      for (final b in _openBursts)
        Positioned(
          left: b.at.dx * k - MatchBurst.size / 2,
          top: b.at.dy * k - MatchBurst.size / 2,
          child: IgnorePointer(
            child: MatchBurst(
              key: ObjectKey(b),
              intensity: b.intensity,
              seed: b.seed,
              onDone: () {
                if (mounted) setState(() => _openBursts.remove(b));
              },
            ),
          ),
        ),
      // 開張大吉！一定排成一行：框放寬，真的放不下就整個等比縮小，不換行
      Positioned(
        left: (cx - 170) * k,
        width: 340 * k,
        top: 285 * k,
        child: IgnorePointer(
          child: Opacity(
            opacity: _openPhase(0.5, 0.55),
            child: Transform.scale(
              scale: banner,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    key: const ValueKey('street_opening_banner'),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: StreetColors.red,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: StreetColors.gold, width: 2.5),
                      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 3))],
                    ),
                    child: Text(
                      l10n.street62,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: StreetColors.gold,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  void _scrollTo(StreetStall s, {bool animate = true, Duration? duration}) {
    if (!_scroll.hasClients) return;
    final target = (_centerX(s) - _viewport / 2).clamp(0.0, _scroll.position.maxScrollExtent);
    _follow.stop();
    if (animate) {
      _followFrom = _scroll.offset;
      _followTo = target;
      _follow.duration = duration ?? _walkTime;
      _follow.forward(from: 0);
    } else {
      _scroll.jumpTo(target);
    }
  }

  /// 手指滑完（含甩動後慣性滑完）停下來：走到畫面正中間最近的那一攤；還是同一攤就拉回置中。
  bool _onUserScroll(UserScrollNotification n) {
    if (n.direction != ScrollDirection.idle) {
      _follow.stop(); // 手指拖街景：交給手指
      return false;
    }
    if (!_scroll.hasClients) return false;
    final center = _scroll.offset + _viewport / 2;
    var nearest = _at;
    for (final s in StreetStall.values) {
      if ((_centerX(s) - center).abs() < (_centerX(nearest) - center).abs()) nearest = s;
    }
    if (nearest != _at) {
      _goTo(nearest);
    } else {
      _scrollTo(_at, duration: const Duration(milliseconds: 300));
    }
    return false;
  }

  /// 這一趟要走多久：每一攤約 0.35 秒，走越遠越久。
  Duration _walkTime = const Duration(milliseconds: 450);

  /// 正在走路（身體一跳一跳、左右搖），走到了就停。
  bool _walking = false;

  /// 點街上的攤位：走過去；已經站在攤位前面再點一下（等於點兩下）就直接進去。
  /// 記憶翻牌有三種玩法，先進選玩法的頁面；還沒開張的攤位沒有反應。
  void _tapStall(StreetStall s) {
    if (_opening || _intro || _eventRunning || _boothOpening != null) return;
    if (s != _at) return _goTo(s);
    switch (s) {
      case StreetStall.mine:
        _enterStall();
      case StreetStall.cards:
        _open(_launcher.cardModes());
      case StreetStall.fish:
      case StreetStall.balloons:
      case StreetStall.rings:
      case StreetStall.pinball:
        _openBooth(_boothAt(s)!);
      case StreetStall.champion:
        // 跟下方面板的「排行榜」按鈕一樣
        if (_launcher.store.season != null && _launcher.seasonBoard.available) _openBoard();
      case StreetStall.soonA:
      case StreetStall.soonB:
        break;
      case StreetStall.coins:
        if (widget.onTopUp != null) _topUp();
    }
  }

  void _goTo(StreetStall s) {
    if (s == _at || _opening || _intro || _eventRunning) return;
    Economy.screen('street_${s.name}');
    _launcher.sounds.play(Sfx.flip);
    setState(() {
      _walkTime = Duration(milliseconds: 150 + 350 * (s.index - _at.index).abs());
      _walking = true;
      _facingLeft = s.index < _at.index;
      _at = s;
    });
    _scrollTo(s);
  }

  /// 撈金魚攤的遊戲券格子：先買起來放著（跟用完時跳出來的是同一個視窗）。
  Future<void> _buyTicket() async {
    if (_opening) return;
    await buyPlayTicket(context, _launcher.store, _launcher.ads, _launcher.sounds);
    if (mounted) setState(() {});
  }

  /// 被警察抓到後看廣告馬上復業（罰單視窗裡的按鈕）。回傳有沒有復業。
  Future<bool> _reopenWithAd() async {
    _launcher.sounds.pauseMusic();
    final bool earned;
    try {
      earned = await _launcher.ads.showRewarded();
    } finally {
      _launcher.sounds.resumeMusic();
    }
    if (!mounted) return false;
    if (!earned) {
      _toast(l10n.stall12);
      return false;
    }
    final ok = await _launcher.store.reopenStall();
    if (ok) _launcher.sounds.play(Sfx.coin);
    if (mounted) setState(() {});
    return ok;
  }

  /// 金幣攤的看廣告格子：看完直接拿金幣（跟金幣攤商店裡的是同一份次數）。
  bool _watchingAd = false;
  Future<void> _watchAdForCoins() async {
    final store = _launcher.store;
    if (_opening || _watchingAd || store.shopAdCoinsLeft == 0) return;
    setState(() => _watchingAd = true);
    _launcher.sounds.pauseMusic();
    final bool earned;
    try {
      earned = await _launcher.ads.showRewarded();
    } finally {
      _launcher.sounds.resumeMusic();
      if (mounted) setState(() => _watchingAd = false);
    }
    if (!mounted) return;
    if (!earned) {
      _toast(l10n.shop14);
      return;
    }
    final coins = await store.claimShopAdCoins();
    if (!mounted || coins == 0) return;
    _launcher.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.shop15(coins));
  }

  /// 金幣攤的每日任務格子。
  Future<void> _openDaily() async {
    if (_opening) return;
    await _open(
        DailyScreen(store: _launcher.store, sounds: _launcher.sounds, ads: _launcher.ads, reviews: _launcher.reviews));
  }

  Future<void> _topUp() async {
    await widget.onTopUp!();
    if (mounted) setState(() {});
  }

  /// 大胃王、撈金魚：先用一張遊戲券（沒有就問要不要買），拿到才進去。
  Future<void> _openWithTicket(Widget Function() page) async {
    if (_opening) return;
    if (!await usePlayTicket(context, _launcher.store, _launcher.ads, _launcher.sounds)) {
      if (mounted) setState(() {});
      return;
    }
    if (mounted) await _open(page());
  }

  /// 排行榜：有賽季開賽季排行榜（可以直接去玩大胃王），沒有就開 Game Center。
  /// 開賽季排行榜；給 [season] 是看已經結束的那一季（入口牌樓的冠軍布條）。
  Future<void> _openBoard({ScoreSeason? season}) async {
    await openSeasonBoard(
      context,
      store: _launcher.store,
      board: _launcher.seasonBoard,
      leaderboards: _launcher.leaderboards,
      season: season,
      onPlay: () {
        if (mounted) _openWithTicket(_launcher.endless);
      },
    );
    if (mounted) setState(() {});
  }

  Future<void> _open(Widget page) async {
    _launcher.sounds.play(Sfx.flip);
    final result = await Navigator.of(context).push(MaterialPageRoute<Object?>(builder: (_) => page));
    if (!mounted) return;
    // 從我的攤位按「去翻牌補貨」回來：走到翻牌攤
    if (result == true) {
      _goTo(StreetStall.cards);
    } else if (result == openStallResult) {
      // 選擇夜市的「回夜市街開攤位」橫幅：走到我的攤位
      _goTo(StreetStall.mine);
    } else {
      setState(() {});
    }
    await _maybeBoothOpening();
  }

  Future<void> _skipTutorial() async {
    await _launcher.store.finishTutorial(skipped: true);
    if (mounted) setState(() {});
  }

  /// 進我的攤位：還沒開張時，金幣夠就付開張費開張再進去；不夠就不進去（面板上的按鈕會帶去翻牌攤）。
  Future<void> _enterStall() async {
    if (_opening || _intro || _eventRunning) return;
    final store = _launcher.store;
    if (!store.stallOpened) {
      if (!await store.openStall()) return;
      if (!mounted) return;
      _launcher.sounds.play(Sfx.coin);
      await _playOpening();
      if (!mounted) return;
    }
    await _open(StallScreen(
      launcher: _launcher,
      onTopUp: widget.onTopUp,
      // 先記著，回到街上再演；連做好幾道只演最後一道
      onServed: (food) {
        _serveAnim.value = 0;
        _servedFood = food;
      },
    ));
    if (mounted && _servedFood != null) unawaited(_playServe());
  }

  // ---------- 把菜遞給客人 ----------

  /// 從攤位回來後的出餐動畫：菜從攤車飛到第一位客人手上 → 開心跳 → 拿著往左走掉。
  late final _serveAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

  /// 剛做好、還沒在街上遞出去的菜；動畫跑完變回 null。
  String? _servedFood;

  double get _queueSec => (_queueRound + _queueAnim.value) * queueCycle.inMilliseconds / 1000;

  /// 櫃台前的客人，和攤位頁裡面是同樣的人、同樣的順序（[ProgressStore.stallLine]）。
  /// 正在演遞菜的話，第一位是剛拿到菜的那位（已經從隊伍裡扣掉了，畫面上還要算他）。
  List<StallCustomer> get _customers {
    final store = _launcher.store;
    if (!store.stallOpened) return const [];
    final first = store.stallCustomer;
    // 開張時兩位客人一起走過來，進攤位就是他們
    if (_opening) return [StallCustomers.of(first), StallCustomers.of(first + 1)];
    final serving = _servedFood != null;
    final count =
        store.stallPausedUntil != null ? (serving ? 1 : 0) : (serving ? store.stallQueue + 1 : store.stallLine);
    return [for (var i = 0; i < min(_maxQueue, count); i++) StallCustomers.of(first - (serving ? 1 : 0) + i)];
  }

  static const _maxQueue = StallOrderRules.maxGroup;

  /// 第 [i] 位站的位置（以圖寬 1728 計）：從櫃台右側往右排，左邊和中間的板凳留給坐著吃的人。
  static const _queueX = 345.0;
  static const _queueGap = 56.0;
  static Offset _slot(double i) => Offset(_queueX + i * _queueGap, _counterY);

  /// 第一位拿到菜走開後，後面的往前補了多少（0～1）。
  double get _serveShift =>
      _servedFood == null ? 0 : Curves.easeInOut.transform(((_serveAnim.value - 0.5) / 0.45).clamp(0.0, 1.0));

  /// 站在櫃台前＝離得比較遠，跟走到櫃台前的路人一樣縮小。
  double _customerHeight(StallCustomer c, double k) => c.height * k * 0.85 * _patronScale;

  /// 攤位前客人（坐板凳、排隊）的比例：多層樓外觀的一樓店面畫得比攤車小，客人縮到 80% 才不會人大店小。
  double get _patronScale => StallLook.of(_launcher.store.stallLevel).tall ? 0.8 : 1;

  Future<void> _playServe() async {
    if (!MediaQuery.of(context).disableAnimations) {
      // 等攤位頁滑走再開始，不然開頭會被轉場蓋住
      await _wait(const Duration(milliseconds: 400));
      if (!mounted) return;
      try {
        await _serveAnim.forward(from: 0).orCancel;
      } on TickerCanceled {
        // 離開夜市街，或又進攤位做了一道（回來會重演）
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _servedFood = null;
    });
    // 後面的客人補上來了，馬上點他的單
    unawaited(_checkOrder());
  }

  /// 出餐動畫那一層：畫在粉絲和後排路人前面、主角後面（腳才不會蓋到主角頭上的牌子）。
  Widget _serveLayer(double k) {
    final food = foods.firstWhere((f) => f.id == _servedFood);
    final c = _customers.first;
    final h = _customerHeight(c, k);
    final thanks = StallCustomers.thanksOf(_launcher.store.stallCustomer - 1);
    final foodSize = 42 * k;
    const boxW = 150.0;
    return Positioned.fill(
      key: const ValueKey('street_serving'),
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _serveAnim,
          builder: (context, _) {
            final t = _serveAnim.value;
            double phase(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
            final fly = Curves.easeOut.transform(phase(0, 0.17));
            final joy = phase(0.17, 0.38);
            final walk = Curves.easeIn.transform(phase(0.38, 1));
            // 走到畫面左邊外面
            final startX = _queueX * k;
            final endX = (_scroll.hasClients ? _scroll.offset : 0.0) - 60;
            final x = startX + (min(endX, startX - 60) - startX) * walk;
            final hop = joy > 0 && joy < 1 ? 14 * k * sin(joy * 2 * pi).abs() : 0.0;
            final step = walk > 0 && walk < 1 ? 3 * k * sin(walk * 30).abs() : 0.0;
            final feet = _counterY * k - hop - step;
            final hand = Offset(x - 20 * k, feet - h * 0.42);
            final from = Offset(startX - 70 * k, (_counterY - 70) * k);
            final at = fly < 1 ? Offset.lerp(from, hand, fly)! - Offset(0, 50 * k * sin(fly * pi)) : hand;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: x - boxW / 2,
                  width: boxW,
                  top: feet - h,
                  child: Transform.rotate(
                    angle: walk > 0 ? 0.05 * sin(walk * 30) : 0,
                    alignment: Alignment.bottomCenter,
                    child: Transform.flip(
                        flipX: !c.facesLeft, child: Image.asset(c.image, height: h, excludeFromSemantics: true)),
                  ),
                ),
                if (food.image != null)
                  Positioned(
                    left: at.dx - foodSize / 2,
                    top: at.dy - foodSize / 2,
                    child: Transform.rotate(
                      angle: fly < 1 ? 0.25 * sin(fly * 2 * pi) : -0.12,
                      child: ServedFood(food, key: const ValueKey('street_served_food'), size: foodSize),
                    ),
                  ),
                // 接到之後道謝，走到一半收起來
                if (fly >= 1 && walk < 0.5)
                  Positioned(
                    left: x - boxW / 2,
                    width: boxW,
                    top: feet - h - 30,
                    height: 26,
                    child: FittedBox(
                        fit: BoxFit.scaleDown, child: SpeechBubble(thanks, key: const ValueKey('street_thanks'))),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
  }

  /// 攤位名稱；我的攤位用玩家取的名字。
  String name(StreetStall s) => switch (s) {
        StreetStall.mine => _launcher.store.stallName ?? l10n.street03,
        StreetStall.cards => l10n.street04,
        StreetStall.fish => l10n.street05,
        StreetStall.champion => switch (_shownChampion) {
            final c? => c.shownName(_launcher.store.seasonHidden),
            null => l10n.streetChampion,
          },
        StreetStall.coins => l10n.street68,
        StreetStall.balloons => l10n.street06,
        StreetStall.rings => l10n.street07,
        StreetStall.pinball => l10n.street08,
        StreetStall.soonA || StreetStall.soonB => l10n.boothSoonName,
      };

  static String _short(StreetStall s) => switch (s) {
        StreetStall.mine => l10n.street24,
        StreetStall.cards => l10n.street25,
        StreetStall.fish => l10n.street26,
        StreetStall.champion => l10n.streetChampionShort,
        StreetStall.coins => l10n.street69,
        StreetStall.balloons => l10n.street27,
        StreetStall.rings => l10n.street28,
        StreetStall.pinball => l10n.street29,
        StreetStall.soonA || StreetStall.soonB => l10n.boothSoonShort,
      };

  static Color _awning(StreetStall s) => switch (s) {
        StreetStall.mine => const Color(0xFFE5473B),
        StreetStall.cards => StreetColors.red,
        StreetStall.fish => const Color(0xFF3F8FD6),
        StreetStall.champion => const Color(0xFFE0A21C),
        StreetStall.coins => const Color(0xFFF2C230),
        StreetStall.balloons => const Color(0xFF8B6BD6),
        StreetStall.rings => StreetColors.green,
        StreetStall.pinball => const Color(0xFFF2A53A),
        StreetStall.soonA => const Color(0xFFE0708A),
        StreetStall.soonB => const Color(0xFF3E8FA0),
      };

  bool _closed(StreetStall s) => switch (_boothAt(s)) {
        final b? => !_boothOpen(b),
        null => s == StreetStall.soonA || s == StreetStall.soonB,
      };

  @override
  Widget build(BuildContext context) {
    final store = _launcher.store;
    return Scaffold(
      backgroundColor: StreetColors.night,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('back'),
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      l10n.street01,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                        shadows: outline(StreetColors.ink, width: 1.4),
                      ),
                    ),
                  ),
                  // 排行榜在金幣左邊（跟首頁、我的攤位、撈金魚一樣）：iPhone 才有（Game Center），Android 還沒接所以不顯示
                  if (hasAnyBoard(store, _launcher.seasonBoard, _launcher.leaderboards))
                    IconButton(
                      key: const ValueKey('street_leaderboard'),
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.home18,
                      onPressed: _openBoard,
                      icon: const Icon(Icons.leaderboard_rounded, color: StreetColors.gold),
                    ),
                  CoinBadge(coins: store.coins, onTopUp: widget.onTopUp == null ? null : _topUp),
                ],
              ),
            ),
            Expanded(child: _street()),
            // 開場白播放時下面先變暗、不能按，點了等於換下一句
            GestureDetector(
              onTap: _intro ? _introTap : null,
              child: AbsorbPointer(
                absorbing: _intro || _boothOpening != null,
                child: AnimatedOpacity(
                  opacity: _intro ? 0.45 : 1,
                  duration: const Duration(milliseconds: 250),
                  child: Column(
                    children: [
                      _miniMap(),
                      Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 12), child: _panel()),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 可以左右滑的街景：整張插畫撐滿高度，上面疊點擊區、箭頭、收入泡泡和玩家。
  Widget _street() {
    return LayoutBuilder(builder: (context, c) {
      final scale = c.maxHeight / 576;
      // 街景大小變了（字體放大、視窗高度變化）：照新比例重新把所在攤位置中
      if (_scroll.hasClients && (scale - _scale).abs() > 0.001) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(_at, animate: false));
      }
      _scale = scale;
      _viewport = c.maxWidth;
      return Stack(
        children: [
          Positioned.fill(
            child: NotificationListener<UserScrollNotification>(
              onNotification: _onUserScroll,
              child: SingleChildScrollView(
                key: const ValueKey('street_scroll'),
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: c.maxHeight * _artAspect,
                  height: c.maxHeight,
                  child: _streetContent(c.maxHeight),
                ),
              ),
            ),
          ),
          if (_siren) _sirenLight(),
          if (_flashAnim.isAnimating) _flashLight(),
          if (!_intro && !_eventRunning && _at.index > 0) _arrow(left: true),
          if (!_intro && !_eventRunning && _at.index < StreetStall.values.length - 1) _arrow(left: false),
          if (_intro) ...[
            Positioned.fill(
              child: GestureDetector(
                key: const ValueKey('street_intro_tap'),
                behavior: HitTestBehavior.opaque,
                onTap: _introTap,
              ),
            ),
            Positioned(
              top: 8,
              right: 12,
              child: TextButton(
                key: const ValueKey('street_intro_skip'),
                onPressed: _skipIntro,
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xCC3A2F6B),
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(side: BorderSide(color: StreetColors.panelBorder, width: 2)),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: Text(l10n.street67, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
              ),
            ),
          ],
        ],
      );
    });
  }

  /// 左右箭頭的中心高度（插畫座標）：在石板路上，跟小人同高，不擋到攤位。
  static const _arrowY = 494.0;

  Widget _arrow({required bool left}) => Positioned(
        left: left ? 6 : null,
        right: left ? null : 6,
        top: _arrowY * _scale - 22,
        // 金色立體按鈕（跟首頁「出發」同一套），按下去會往下陷
        child: Semantics(
          label: left ? l10n.street21 : l10n.street22,
          child: Tooltip(
            message: left ? l10n.street21 : l10n.street22,
            excludeFromSemantics: true,
            child: SizedBox(
              width: 40,
              child: ChunkyButton(
                key: ValueKey(left ? 'street_left' : 'street_right'),
                face: ChunkyColors.goldFace,
                edge: ChunkyColors.goldEdge,
                border: ChunkyColors.goldInk,
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFE27A), ChunkyColors.goldFace],
                ),
                radius: 20,
                depth: 4,
                onTap: () => _goTo(StreetStall.values[_at.index + (left ? -1 : 1)]),
                child: SizedBox.square(
                  dimension: 36,
                  child: CustomPaint(painter: ChevronPainter(left: left, color: ChunkyColors.goldInk, width: 4)),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _streetContent(double height) {
    final k = _scale;
    final store = _launcher.store;
    final pending = store.stallPendingPreview;
    final look = StallLook.of(store.stallLevel);
    final signRect = look.signOnStreet ?? _signRect;
    final playerH = 92 * k * 1.15;
    final customers = _customers;
    _syncStreet();
    final dining = _shownDining = _diningNow();
    _shownQueue = {...?_queued?.keys};
    _shownVisits = _crowd.visits.length;
    if (!_queueAnim.isAnimating && !MediaQuery.of(context).disableAnimations) _queueAnim.repeat();
    final walking = [..._crowd.visits]..sort((a, b) => a.laneY.compareTo(b.laneY));
    final playerX = _introAt == null ? _centerX(_at) : _introAt!.dx * k;
    final playerTop = (_introAt?.dy ?? _feetY) * k - playerH - 22;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: Image(image: streetArtImage(context, streetArtWidth * k), fit: BoxFit.fill, excludeFromSemantics: true)),
        // 攤車升級後換成新的外觀（整塊蓋掉插畫上原本的攤位）
        if (look.streetArt != null)
          Positioned(
            left: look.streetRect.left * k,
            top: look.streetRect.top * k,
            width: look.streetRect.width * k,
            height: look.streetRect.height * k,
            child: Image.asset(look.streetArt!,
                key: ValueKey('street_look_${look.name}'), fit: BoxFit.fill, excludeFromSemantics: true),
          ),
        for (final s in StreetStall.values)
          Positioned(
            left: (_stallCenters[s.index] - _stallHalfW) * k,
            top: _stallTop * k,
            width: _stallHalfW * 2 * k,
            height: (_stallBottom - _stallTop) * k,
            child: GestureDetector(
              key: ValueKey('street_stall_${s.name}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _tapStall(s),
              child: Semantics(button: true, selected: s == _at, label: name(s), child: const SizedBox.expand()),
            ),
          ),
        // 攤位前固定擺三張板凳（Lv.1 插畫上原本畫的先蓋掉，換成跟客人坐的同一款）
        if (store.stallOpened || _opening) ...[
          if (look.streetArt == null)
            Positioned(
              left: _counterRect.left * k,
              top: _counterRect.top * k,
              width: _counterRect.width * k,
              height: _counterRect.height * k,
              child: Image.asset(_counterArt, fit: BoxFit.fill, excludeFromSemantics: true),
            ),
          for (var i = 0; i < _seats.length; i++) _emptyStool(i, k),
        ],
        // 還沒開張：燈籠熄滅、櫃台蓋布的「準備中」攤位蓋在上面，開張時淡出
        Positioned(
          left: _closedRect.left * k,
          top: _closedRect.top * k,
          width: _closedRect.width * k,
          height: _closedRect.height * k,
          child: IgnorePointer(
            child: Opacity(
              key: const ValueKey('street_mine_closed'),
              opacity: !store.stallOpened ? 1 : 1 - _openPhase(0, 0.25),
              child: Image.asset(_closedArt, fit: BoxFit.fill, excludeFromSemantics: true),
            ),
          ),
        ),
        if (store.stallOpened) ..._decorLayers(k, look),
        ..._staticBoothLayers(k),
        ..._boothShutterLayers(k),
        ..._championLayers(k),
        ..._gateBannerLayers(k),
        // 我的攤位招牌：寫玩家取的名字（還沒開張時招牌寫「準備中」，不蓋上名字）；有換招牌就寫在換上的招牌上
        if (store.stallOpened && store.decorOn(DecorSlot.sign) == null)
          Positioned(
            left: signRect.left * k,
            top: signRect.top * k,
            width: signRect.width * k,
            height: signRect.height * k,
            child: Opacity(
              opacity: _openPhase(0.5, 0.6),
              child: IgnorePointer(
                child: StallSignText(name(StreetStall.mine), textKey: const ValueKey('street_stall_sign')),
              ),
            ),
          ),
        // 目前所在攤位頭上的金色箭頭
        AnimatedPositioned(
          duration: _walkTime,
          curve: Curves.easeInOut,
          left: _centerX(_at) - 14,
          top: max(2.0, (_at == StreetStall.mine ? _mineTop : _stallTop) * k - 34),
          child: const IgnorePointer(child: _BouncingMarker()),
        ),
        if (pending > 0)
          Positioned(
            left: (_stallCenters[StreetStall.mine.index] + 40) * k,
            top: _mineTop * k + 4,
            child: IgnorePointer(child: _coinBubble(pending)),
          ),
        // 我的攤位人氣標記（雨棚左上角，和右上角的金幣泡泡對稱）
        Positioned(
          left: (_stallCenters[StreetStall.mine.index] - 95) * k,
          top: _mineTop * k + 4,
          child: IgnorePointer(child: _popularityBadge()),
        ),
        // 本週擂台的小旗子（人氣標記下面）
        if (_rivalFlag() case final flag?)
          Positioned(
            left: (_stallCenters[StreetStall.mine.index] - 95) * k,
            top: _mineTop * k + 32,
            child: IgnorePointer(child: flag),
          ),
        // 坐在板凳上吃的客人
        for (var i = 0; i < _seats.length; i++) _diningSeat(i, k),
        // 櫃台前排隊的客人（站得比路人後面，先畫；最前面那位蓋在後面的人上面）
        for (var i = customers.length - 1; i >= 0; i--) _queueCustomer(i, customers[i], k),
        // 走過來、走開的客人：離我們比較近，畫在坐著和排隊的人前面
        _strollers(k, to: _Passerby._fanFeetY),
        // 站在玩家後面的路人先畫，前面的後畫（被擋住的感覺）
        // （每位畫兩份、同步走：比粉絲後面時只畫粉絲前面那份，比粉絲前面時只畫粉絲後面那份，才不會像穿過粉絲）
        for (final v in walking.where((v) => v.laneY < _feetY)) _passerby(v, k, dining, customers, nearer: false),
        // 網紅加持期間：粉絲擠在攤位右前方、記者在攤位左前方採訪
        if (_fansHere) ...[
          for (var i = 0; i < _fans.length; i++)
            if (!dining.contains(_fans[i].image) && !customers.any((c) => c.image == _fans[i].image)) _fan(i, k),
        ],
        for (final v in walking.where((v) => v.laneY < _feetY)) _passerby(v, k, dining, customers, nearer: true),
        _strollers(k, from: _Passerby._fanFeetY, to: _feetY),
        // 從牌樓外面走進來的人在柱子後面
        if (!_intro) _gatePillarLayer(k),
        if (_servedFood != null) _serveLayer(k),
        // 玩家：走到所在攤位前面
        AnimatedPositioned(
          duration: _walkTime,
          curve: Curves.easeInOut,
          onEnd: () => setState(() => _walking = false),
          left: playerX - 40,
          top: playerTop,
          width: 80,
          child: IgnorePointer(
            child: Column(
              key: const ValueKey('street_player'),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: StreetColors.gold,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: StreetColors.goldEdge, width: 2),
                  ),
                  child: Text(l10n.street11,
                      style: const TextStyle(color: StreetColors.goldInk, fontSize: 12, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 2),
                _WalkBob(
                  walking: _walking,
                  child: Transform.flip(
                    flipX: _facingLeft,
                    child: Image.asset(_shownMood.image,
                        key: ValueKey('street_player_${_shownMood.name}'),
                        height: playerH,
                        gaplessPlayback: true,
                        excludeFromSemantics: true),
                  ),
                ),
              ],
            ),
          ),
        ),
        // 警察在前排路人後面：路人的對話泡泡不會被擋住
        _policeLayer(k),
        _guestLayer(k),
        ..._tourLayer(k),
        for (final v in walking.where((v) => v.laneY >= _feetY)) _passerby(v, k, dining, customers),
        _strollers(k, from: _feetY),
        // 等菜客人頭上的泡泡蓋在所有人上面
        if (_orderWaitBubble(k) case final bubble?) bubble,
        // 牌樓前面的柱子蓋在主角上面：從牌樓下穿過來
        if (_intro) _gatePillarLayer(k, key: const ValueKey('street_gate_pillar')),
        if (_introLine != null)
          _introBubble(k, playerTop, height, _introLine!, (_introAt ?? _introStart).dx * k)
        else if (_playerLine != null)
          _introBubble(k, playerTop, height, _playerLine!, playerX, key: const ValueKey('street_player_line')),
        ..._openingLayers(k),
        ..._boothOpeningLayers(k),
      ],
    );
  }

  /// 我的攤位的裝潢：燈串掛在棚子上、招牌蓋住原本的木牌、擺飾放在櫃台左前方。
  /// 裝潢蓋在攤位上。冠軍攤位用同一組位置往右移 [dx]，裝潢照冠軍的 [decorOn]，key 前面加 [keyPrefix]。
  List<Widget> _decorLayers(double k, StallLook look,
      {double dx = 0, StallDecor? Function(DecorSlot)? decorOn, String? signName, String keyPrefix = 'street'}) {
    const lightsW = 206.0, signW = 118.0, ornamentH = 56.0;
    final on = decorOn ?? _launcher.store.decorOn;
    final lights = on(DecorSlot.lights);
    final sign = on(DecorSlot.sign);
    final ornament = on(DecorSlot.ornament);
    final at = look.decorSignOnStreet.translate(dx, 0);
    final mine = keyPrefix == 'street';
    return [
      if (lights != null)
        Positioned(
          left: (at.dx - lightsW / 2) * k,
          top: look.lightsTopOnStreet * k,
          width: lightsW * k,
          child: IgnorePointer(
            child: Image.asset(lights.image, key: ValueKey('${keyPrefix}_lights'), excludeFromSemantics: true),
          ),
        ),
      if (sign != null)
        Positioned(
          left: (at.dx - signW / 2) * k,
          top: (at.dy - signW * 0.16) * k,
          child: IgnorePointer(
            child: StallDecorSign(sign, signName ?? name(StreetStall.mine),
                key: ValueKey('${keyPrefix}_sign'),
                width: signW * k,
                textKey: ValueKey(mine ? 'street_stall_sign' : '${keyPrefix}_sign_text')),
          ),
        ),
      if (ornament != null)
        Positioned(
          left: (176 + dx) * k,
          top: (408 - ornamentH) * k,
          width: 60 * k,
          height: ornamentH * k,
          child: IgnorePointer(
            child: Image.asset(ornament.image, key: ValueKey('${keyPrefix}_ornament'), excludeFromSemantics: true),
          ),
        ),
    ];
  }

  /// 冠軍攤位跟我的攤位是同一款插畫（tools/make_champion_slot.swift 複製過去的），整組往右移這麼多；
  /// 升級後的外觀圖比一格寬，超出這一格的部分（帶到牌樓、隔壁攤）裁掉。
  static final _championShift = _stallCenters[StreetStall.champion.index] - _stallCenters[StreetStall.mine.index];

  /// 插畫上一格攤位的半寬（攤位中心的間距是 221）。
  static const _slotHalfW = 110.5;

  /// 冠軍攤位（第一季期間擺本季目前第一名，金牌寫「1 月目前領先」）：照冠軍現在的等級換外觀、擺他的裝潢，招牌寫他的名字，頭上戴皇冠，櫃台前掛「1 月冠軍」金牌。
  /// 還沒有冠軍（第一季還沒結束、讀不到）就是空的攤車，招牌寫「冠軍攤位」，金牌寫「虛位以待」。
  List<Widget> _championLayers(double k) {
    final champ = _shownChampion;
    final dx = _championShift;
    final cx = _stallCenters[StreetStall.champion.index];
    final stall = champ?.stall;
    final look = StallLook.of(stall?.level ?? 1);
    final signRect = (look.signOnStreet ?? _signRect).translate(dx, 0);
    final decorSign = stall?.sign;
    final signTop = decorSign == null ? signRect.top : look.decorSignOnStreet.dy - 19;
    final shownName = name(StreetStall.champion);
    return [
      if (look.streetArt != null)
        Positioned(
          left: (cx - _slotHalfW) * k,
          top: look.streetRect.top * k,
          width: _slotHalfW * 2 * k,
          height: look.streetRect.height * k,
          // 冠軍的攤位圖比這一格寬，兩邊硬切會把掛在外面的燈籠切一半：左右和上緣淡掉
          child: IgnorePointer(
            child: SoftEdges(
              horizontal: 0.07,
              top: 0.05,
              child: ClipRect(
                child: OverflowBox(
                  maxWidth: look.streetRect.width * k,
                  alignment: Alignment((cx - look.streetRect.center.dx - dx) / (look.streetRect.width / 2 - _slotHalfW), 0),
                  child: Image.asset(look.streetArt!,
                      key: ValueKey('street_champion_look_${look.name}'),
                      width: look.streetRect.width * k,
                      height: look.streetRect.height * k,
                      fit: BoxFit.fill,
                      excludeFromSemantics: true),
                ),
              ),
            ),
          ),
        ),
      if (stall != null)
        ..._decorLayers(k, look, dx: dx, decorOn: stall.decorOn, signName: shownName, keyPrefix: 'street_champion'),
      if (decorSign == null)
        Positioned(
          left: signRect.left * k,
          top: signRect.top * k,
          width: signRect.width * k,
          height: signRect.height * k,
          child: IgnorePointer(child: StallSignText(shownName, textKey: const ValueKey('street_champion_sign_text'))),
        ),
      if (champ != null)
        Positioned(
          left: (cx - 16) * k,
          top: (signTop - 27) * k,
          width: 32 * k,
          height: 26 * k,
          child: IgnorePointer(
            child: FittedBox(child: Text('👑', key: const ValueKey('street_champion_crown'), style: TextStyle(fontSize: 26 * k))),
          ),
        ),
      // 櫃台前的金牌：冠軍是哪一季、還是虛位以待
      Positioned(
        left: (cx - 58) * k,
        top: 352 * k,
        width: 116 * k,
        height: 24 * k,
        child: IgnorePointer(
          child: Container(
            key: const ValueKey('street_champion_plate'),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE48A), Color(0xFFE0A21C)]),
              borderRadius: BorderRadius.circular(6 * k),
              border: Border.all(color: const Color(0xFF7A4A00), width: 1.4 * k),
              boxShadow: [BoxShadow(color: const Color(0xAAFFC21A), blurRadius: 8 * k)],
            ),
            padding: EdgeInsets.symmetric(horizontal: 4 * k),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Image.asset(HomeArt.trophy, height: 18 * k, excludeFromSemantics: true),
                SizedBox(width: 2 * k),
                Text(
                  champ == null
                      ? l10n.streetChampionVacant
                      : _leaderShown
                          ? l10n.streetGateLeader(champ.season.month)
                          : l10n.streetChampionPlate(champ.season.month),
                  style: TextStyle(color: const Color(0xFF5A2D00), fontSize: 14 * k, fontWeight: FontWeight.w900),
                ),
              ]),
            ),
          ),
        ),
      ),
    ];
  }

  /// 夜市入口牌樓（「夜市入口」招牌底下，跟招牌一樣寬）掛的布條範圍，以圖高 576 計。
  static const _gateBannerRect = Rect.fromLTWH(62, 192, 96, 124);

  /// 上一季有冠軍時，牌樓下掛紅布條寫冠軍名字和分數，底下小木牌「點布條看 12 月完整榜單」，
  /// 點布條或木牌開那一季的排行榜。還沒有結束的賽季時改掛本季目前第一名（「1 月目前領先」），
  /// 點了開本季排行榜。
  List<Widget> _gateBannerLayers(double k) {
    final champ = _shownChampion;
    if (champ == null) return const [];
    final live = _leaderShown;
    final r = _gateBannerRect;
    final month = champ.season.month;
    void open() {
      if (_opening || _intro || _eventRunning) return;
      _openBoard(season: live ? null : champ.season);
    }

    return [
      // 兩條吊繩
      for (final x in [r.left + 16, r.right - 16])
        Positioned(
          left: (x - 0.8) * k,
          top: (r.top - 10) * k,
          width: 1.6 * k,
          height: 12 * k,
          child: const IgnorePointer(child: ColoredBox(color: Color(0xFF6A4214))),
        ),
      Positioned(
        left: r.left * k,
        top: r.top * k,
        width: r.width * k,
        height: r.height * k,
        child: GestureDetector(
          key: const ValueKey('street_gate_banner'),
          behavior: HitTestBehavior.opaque,
          onTap: open,
          child: ChampionGateBanner(
            k: k,
            title: live ? l10n.streetGateLeader(month) : l10n.streetGateChampion(month),
            name: champ.shownName(_launcher.store.seasonHidden),
            score: l10n.streetGateScore(champ.entry.score),
          ),
        ),
      ),
      // 小木牌
      Positioned(
        left: (r.left - 2) * k,
        top: (r.bottom + 6) * k,
        width: 128 * k,
        height: 20 * k,
        child: GestureDetector(
          key: const ValueKey('street_gate_board'),
          behavior: HitTestBehavior.opaque,
          onTap: open,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Wood.light, Wood.edge]),
              borderRadius: BorderRadius.circular(6 * k),
              border: Border.all(color: Wood.outline, width: 1.3 * k),
              boxShadow: [BoxShadow(color: const Color(0x66000000), blurRadius: 3 * k, offset: Offset(0, 1.5 * k))],
            ),
            padding: EdgeInsets.symmetric(horizontal: 5 * k),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('👆 ${live ? l10n.streetGateBoardNow : l10n.streetGateBoard(month)}',
                  style: TextStyle(
                      color: const Color(0xFFFFF1D6),
                      fontSize: 12 * k,
                      fontWeight: FontWeight.w900,
                      shadows: [Shadow(color: Wood.outline, offset: Offset(0, 1 * k))])),
            ),
          ),
        ),
      ),
    ];
  }

  /// 坐著的客人最高多高、板凳腳底（以圖高 576 計）：點餐泡泡要避開坐著的人頭頂。
  static const _sitHeight = StallDiners.stoolImageHeight;
  double get _stoolFeetY => switch (StallLook.of(_launcher.store.stallLevel)) {
        StallLook.cart || StallLook.bigCart => 392,
        _ => 402, // 店面前面有台階：板凳放在台階外面
      };

  /// 三張板凳的中心 x。左邊那張生意熱鬧才有人坐；右邊那張的位置是排隊第一位站的，沒人排隊才有人坐。
  /// 右邊兩位面對面，中間多留一點，膝蓋才不會碰在一起。
  static const _seats = [224.0, 279.0, 350.0];

  /// 右邊那張的人（圖預設朝右）翻過來朝左，三個人才都面向攤位中間；空板凳也一起翻，坐下時才不會變樣。
  static bool _seatFlipped(int i) => i == _seats.length - 1;

  List<String> get _seatLines =>
      [l10n.street72, l10n.seatLine1, l10n.street74, l10n.seatLine2, l10n.street75, l10n.seatLine3];

  /// 三張板凳現在的客人。
  final _seated = [_Seat(), _Seat(), _Seat()];

  /// 正在排隊的每一位（看圖認人）站在哪、是不是還在走過來。null 是還沒開始看。
  Map<String, _Queued>? _queued;

  /// 離開攤位、還在街上走的人。
  final _leavers = <String, _Leaver>{};

  /// 街上每位路人現在的位置（[_Passerby] 自己回報）；去排隊、坐著吃的時候停在離開散步的地方，吃完走回那裡接著逛。
  final _walkerAt = <String, Offset>{};

  /// 拿到菜往左走出畫面的那位。
  String? _servedImage;

  /// 畫面左右兩邊外面一點（插畫座標）。
  double get _leftOut => (_scroll.hasClients ? _scroll.offset : 0) / _scale - 50;
  double get _rightOut => ((_scroll.hasClients ? _scroll.offset : 0) + _viewport) / _scale + 50;

  /// 這位平常在街上的哪裡：路人是散步的地方，粉絲是站的地方；其他人不在街上（null）。
  ({Offset? at, double laneY, double laneScale}) _spotOf(String image) {
    if (_crowd.of(image) case final v?) return (at: _walkerAt[image], laneY: v.laneY, laneScale: 1);
    const fanY = _Passerby._fanFeetY + 1;
    if (_fans.where((f) => f.image == image).firstOrNull case final f? when _fansHere) {
      return (at: Offset(f.x, fanY), laneY: fanY, laneScale: 0.84);
    }
    // 每個人走的位置前後錯開一點
    return (at: null, laneY: 498.0 + image.length % 4 * 7, laneScale: 1);
  }

  /// [image] 這位看到攤位，從現在的地方走到 [to]。人不在畫面上就從畫面外走進來。
  StreetTrip _comeOver(String image, Offset to, {double within = 7, double behind = 0}) {
    final spot = _spotOf(image);
    var from = _leavers[image]?.trip.at(_queueSec).at ?? spot.at;
    for (final s in _seated) {
      if (s.who?.image == image) from = s.trip?.at(_queueSec).at ?? s.feet;
    }
    from ??= Offset(_dinerRandom.nextBool() ? _leftOut : _rightOut, spot.laneY);
    // 同一批的後面幾位跟在後面走，不要疊在一起
    final x = from.dx <= _leftOut
        ? _leftOut - behind
        : from.dx >= _rightOut
            ? _rightOut + behind
            : from.dx;
    return StreetTrip.toStall(
        start: _queueSec,
        from: Offset(x, from.dy),
        to: to,
        laneY: spot.laneY,
        laneScale: spot.laneScale,
        within: within);
  }

  /// 這位離開 [from]：路人走回原本散步的地方，其他人往左或往右走出畫面。
  void _walkOff(String image, double height, bool facesLeft, Offset from) {
    final spot = _spotOf(image);
    _leavers[image] = _Leaver(
        height,
        facesLeft,
        StreetTrip.leave(
            start: _queueSec,
            from: from,
            to: spot.at,
            laneY: spot.laneY,
            laneScale: spot.laneScale,
            toLeft: _dinerRandom.nextBool()));
  }

  /// 照現在的時間更新客人：誰走過來、坐下、起身、離開。每一格和每次重畫都會做，做幾次結果都一樣。
  void _syncStreet() {
    if (_launcher.store.stallOpened) _syncStall();
    _syncCrowd();
  }

  void _syncStall() {
    final still = MediaQuery.of(context).disableAnimations;
    final now = _queueSec;
    final customers = _customers;
    if (still) _leavers.clear();
    _leavers.removeWhere((_, l) {
      final step = l.trip.at(now);
      return step.done && (l.trip.drift == 0 || step.at.dx < _leftOut || step.at.dx > _rightOut);
    });
    if (!still) _syncFans();
    _syncQueue(customers, now, still);
    for (var i = 0; i < _seats.length; i++) {
      _syncSeat(i, customers, now, still);
    }
    _seatsReady = true;
  }

  /// 粉絲來了又走：正在逛街的那位直接走到粉絲站的地方；加持結束，粉絲各自走開。
  void _syncFans() {
    final here = _fansHere;
    if (here == _fansWere) return;
    final first = _fansWere == null;
    _fansWere = here;
    for (final f in _fans) {
      final visit = _crowd.of(f.image);
      final busy = _leavers.containsKey(f.image) ||
          _seated.any((s) => s.who?.image == f.image) ||
          (_queued?.containsKey(f.image) ?? false);
      final at = _walkerAt[f.image];
      if (visit != null && here) _dropVisit(visit);
      if (first || busy) continue;
      if (!here) {
        _walkOff(f.image, f.height, false, Offset(f.x, _Passerby._fanFeetY + 1));
      } else if (visit != null && at != null && at.dx > _leftOut && at.dx < _rightOut) {
        _walkOff(f.image, f.height, false, at);
      }
    }
  }

  bool? _fansWere;

  void _syncQueue(List<StallCustomer> customers, double now, bool still) {
    final serving = _servedFood != null;
    final known = _queued;
    final queued = _queued ??= {};
    if (known == null || still || _opening) {
      queued
        ..clear()
        ..addAll({for (final (i, c) in customers.indexed) c.image: _Queued(c, i, _slot(i.toDouble()))});
    } else {
      final here = {for (final c in customers) c.image};
      for (final gone in queued.keys.where((image) => !here.contains(image)).toList()) {
        final q = queued.remove(gone)!;
        if (gone != _servedImage) {
          _walkOff(gone, q.who.height, q.who.facesLeft, q.at);
        } else if (_crowd.of(gone) != null) {
          // 拿著雞排走出畫面的路人，再慢慢逛回來
          _walkOff(gone, q.who.height, q.who.facesLeft, Offset(_leftOut - 20, _spotOf(gone).laneY));
        }
      }
      var fresh = 0;
      for (final (i, c) in customers.indexed) {
        final slot = _slot(i.toDouble());
        final q = queued[c.image];
        if (serving && i == 0) {
          queued[c.image] = _Queued(c, i, slot);
        } else if (q == null) {
          queued[c.image] = _Queued(c, i, slot)..trip = _comeOver(c.image, slot, within: 5, behind: fresh++ * 45);
          _leavers.remove(c.image);
          for (final s in _seated) {
            if (s.who?.image == c.image) s.clear(now + 6);
          }
        } else if (q.slot != i) {
          q.slot = i;
          if ((q.at - slot).distance > 2) q.trip = StreetTrip.straight(start: now, from: q.at, to: slot);
        }
      }
    }
    _servedImage = serving ? customers.firstOrNull?.image : null;
    for (final q in queued.values) {
      if (q.trip?.at(now).done ?? false) q.trip = null;
      q.at = q.trip?.at(now).at ?? _slot(q.slot - (q.slot > 0 ? _serveShift : 0));
    }
  }

  /// 第一次看的時候板凳上已經坐著人了，不用從頭等。
  bool _seatsReady = false;

  void _syncSeat(int i, List<StallCustomer> customers, double now, bool still) {
    final seat = _seated[i];
    seat.feet = Offset(_seats[i], _stoolFeetY + 4);
    final open = _seatOpen(i, customers);
    final pause = 6 + _dinerRandom.nextDouble() * 10;
    if (still || !_seatsReady) {
      if (!open) {
        seat.clear(now + i * 2);
      } else if (seat.who == null) {
        seat
          ..who = _pickDiner(i)
          ..trip = null
          ..since = now - const [8.0, 3.0, 5.5][i]
          ..until = now + _lingerSeconds(3 + i * 8, seat.round) - const [11.0, 6.0, 8.5][i];
      }
      return;
    }
    final who = seat.who;
    if (who == null) {
      if (!open || now < seat.until) return;
      final next = _pickDiner(i);
      seat
        ..trip = _comeOver(next.image, seat.feet)
        ..who = next;
    } else if (!open || (seat.trip == null && now >= seat.until)) {
      // 吃完了，或攤位不能坐了（賣光、警察來、有人來排隊）：起身走開
      _walkOff(who.image, who.height, who.facesLeft, seat.trip?.at(now).at ?? seat.feet);
      seat.clear(now + pause);
    } else if (seat.trip?.at(now).done ?? false) {
      seat
        ..trip = null
        ..since = now
        ..until = now + _lingerSeconds(3 + i * 8, seat.round);
    }
  }

  /// 最近坐過的人先不選，才不會老是那幾位。
  final _recentDiners = <String>[];
  late final _dinerRandom = _launcher.random == null ? Random() : Random(7);

  /// 隨機挑一位來坐板凳 [i]：不選另外兩張坐著的、正在排隊的、站在街上的粉絲和記者；
  /// 快輪到他排隊的、最近才坐過的也盡量不選。
  StallDiner _pickDiner(int i) {
    final first = _launcher.store.stallCustomer;
    final taken = {
      for (var j = 0; j < _seated.length; j++)
        if (j != i) _seated[j].who?.image,
      ..._leavers.keys,
      for (final c in _customers) c.image,
      if (_fansHere)
        for (final f in _fans) f.image,
    };
    final soon = {for (var n = 0; n < 8; n++) StallCustomers.of(first + n).image};
    final free = StallDiners.all.where((d) => !taken.contains(d.image)).toList();
    final fresh = free.where((d) => !soon.contains(d.image) && !_recentDiners.contains(d.image)).toList();
    // 常常就是正在攤位附近逛的人走過來坐
    final near = fresh.where((d) {
      final x = _crowd.of(d.image) == null ? null : _walkerAt[d.image]?.dx;
      return x != null && x > _leftOut && x < _rightOut;
    }).toList();
    final from = near.isNotEmpty && _dinerRandom.nextInt(3) > 0 ? near : (fresh.isEmpty ? free : fresh);
    final who = from[_dinerRandom.nextInt(from.length)];
    _recentDiners.add(who.image);
    if (_recentDiners.length > 5) _recentDiners.removeAt(0);
    return who;
  }

  /// 板凳 [i] 現在能不能坐人。
  bool _seatOpen(int i, List<StallCustomer> customers) {
    final store = _launcher.store;
    if (!store.stallOpened || _opening || store.stallPausedUntil != null || store.stallStats.deserted) return false;
    return switch (i) { 0 => _mineBusy, 1 => true, _ => customers.isEmpty };
  }

  /// 現在坐在板凳上（含走過來、走開途中）的人：街上散步的、站著的粉絲同時就不畫，才不會有兩個他。
  Set<String> _diningNow() {
    if (!_launcher.store.stallOpened) return const {};
    return {
      for (final s in _seated)
        if (s.who case final who?) who.image,
      ..._leavers.keys
    };
  }

  Set<String> _shownDining = const {};
  Set<String> _shownQueue = const {};
  int _shownVisits = 0;

  /// 輪到哪張板凳說話；同時只有一位說話，泡泡才不會疊在一起。
  int? _seatTalker;
  final _seatWants = [false, false, false];

  /// 每一格看有沒有換人（街上的人要跟著出現、消失）、輪到誰說話。
  void _watchSeats() {
    _syncStreet();
    final dining = _diningNow();
    final queue = {...?_queued?.keys};
    if (!setEquals(dining, _shownDining) || !setEquals(queue, _shownQueue) || _crowd.visits.length != _shownVisits) {
      setState(() {
        _shownDining = dining;
        _shownQueue = queue;
      });
    }
    for (var i = 0; i < _seats.length; i++) {
      final wants = _seated[i].talking(_queueSec);
      if (wants && !_seatWants[i]) {
        _seatTalker ??= i; // 別人正在說就算了，不搶話
      } else if (!wants && _seatTalker == i) {
        _seatTalker = null;
      }
      _seatWants[i] = wants;
    }
  }

  /// 街景太矮（小螢幕）時放不下兩層泡泡：坐著的客人不說話，點餐泡泡也不用往上讓。
  static bool _roomToTalk(double k) => k > 0.65;

  /// 板凳 [i] 沒人坐時的樣子；有人坐著就不畫（坐姿圖上已經有板凳）。
  Widget _emptyStool(int i, double k) {
    final height = StallDiners.stoolImageHeight * _patronScale;
    final width = height * 248 / 400;
    return Positioned(
      left: (_seats[i] - width / 2) * k,
      top: (_stoolFeetY - height) * k,
      width: width * k,
      height: height * k,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _queueAnim,
          builder: (context, child) => _seatTaken(i) ? const SizedBox.shrink() : child!,
          child: Transform.flip(
            flipX: _seatFlipped(i),
            child: Image.asset('assets/street/stool.png',
                key: ValueKey('street_stool_$i'), fit: BoxFit.fill, excludeFromSemantics: true),
          ),
        ),
      ),
    );
  }

  /// 現在有人坐在板凳 [i] 上。
  bool _seatTaken(int i) => _launcher.store.stallOpened && !_opening && _seated[i].sitting;

  /// 坐在板凳 [i] 上吃的客人。走過來、走開的由 [_strollers] 畫。
  Widget _diningSeat(int i, double k) {
    if (!_launcher.store.stallOpened || _opening) return const SizedBox.shrink();
    final still = MediaQuery.of(context).disableAnimations;
    if (!still && !_queueAnim.isAnimating) _queueAnim.repeat();
    const boxW = 130.0;
    return AnimatedBuilder(
      key: ValueKey('street_seat_$i'),
      animation: _queueAnim,
      builder: (context, _) {
        final seat = _seated[i];
        final who = seat.who;
        if (who == null || !seat.sitting) return const Positioned(left: 0, top: 0, child: SizedBox.shrink());
        final sitH = who.sitHeight * k * _patronScale;
        final bye = seat.leavingSoon(_queueSec);
        final line = _seatLines[(seat.round * 2 + i * 3 + (bye ? 1 : 0)) % _seatLines.length];
        return Positioned(
          left: (_seats[i] + (_seatFlipped(i) ? -who.sitShift : who.sitShift) * _patronScale) * k - boxW / 2,
          width: boxW,
          top: _stoolFeetY * k - sitH - 26,
          child: IgnorePointer(
            child: Column(
              children: [
                SizedBox(
                  height: 26,
                  child: !still && _seatTalker == i && seat.talking(_queueSec) && _roomToTalk(k)
                      ? FittedBox(
                          fit: BoxFit.scaleDown, child: SpeechBubble(line, key: ValueKey('street_seat_line_$i')))
                      : null,
                ),
                Transform.scale(
                  scaleY: still ? 1 : 1 + 0.012 * sin(_queueSec * pi + i),
                  alignment: Alignment.bottomCenter,
                  child: Transform.flip(
                    flipX: _seatFlipped(i),
                    child: Image.asset(who.sit,
                        key: ValueKey('street_seat_sit_$i'), height: sitH, excludeFromSemantics: true),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 牌樓前面的柱子再畫一次，蓋在從牌樓下穿過的人上面。
  Widget _gatePillarLayer(double k, {Key? key}) => Positioned.fill(
        child: IgnorePointer(
          child: ClipPath(
            key: key,
            clipper: _PolygonClipper(_gatePillar, k),
            child: Image(image: streetArtImage(context, streetArtWidth * k), fit: BoxFit.fill, excludeFromSemantics: true),
          ),
        ),
      );

  /// 走過來和走開的客人，只畫腳的位置在 [from]～[to] 之間的（分前後幾層，才不會穿過粉絲和主角）。
  Widget _strollers(double k, {double from = 0, double to = double.infinity}) {
    if (!_launcher.store.stallOpened || _opening) return const SizedBox.shrink();
    const boxW = 190.0;
    const bubbleH = 26.0;
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _queueAnim,
          builder: (context, _) {
            final now = _queueSec;
            final people = [
              for (final s in _seated)
                if ((s.who, s.trip) case (final who?, final trip?))
                  (image: who.image, height: who.height, facesLeft: who.facesLeft, trip: trip, says: l10n.streetSeeSit),
              for (final q in (_queued ?? const <String, _Queued>{}).values)
                if (q.trip case final trip?)
                  (
                    image: q.who.image,
                    height: q.who.height,
                    facesLeft: q.who.facesLeft,
                    trip: trip,
                    says: l10n.streetSeeQueue
                  ),
              for (final MapEntry(key: image, value: l) in _leavers.entries)
                (image: image, height: l.height, facesLeft: l.facesLeft, trip: l.trip, says: ''),
            ];
            final shown = [
              for (final p in people)
                if (p.trip.at(now) case final step when step.at.dy >= from && step.at.dy < to) (p: p, step: step),
            ]..sort((a, b) => a.step.at.dy.compareTo(b.step.at.dy));
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (:p, :step) in shown)
                  Positioned(
                    key: ValueKey('street_stroll_${p.image}'),
                    left: step.at.dx * k - boxW / 2,
                    width: boxW,
                    top: step.at.dy * k - p.height * k * p.trip.scaleAt(step.at.dy, atCounter: _patronScale) - bubbleH,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: bubbleH,
                          child: step.noticing && !_intro
                              ? FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SpeechBubble(p.says, key: const ValueKey('street_notice')))
                              : null,
                        ),
                        _WalkBob(
                          walking: step.walking,
                          stride: const Duration(milliseconds: 1000),
                          child: Transform.flip(
                            flipX: step.facingLeft != p.facesLeft,
                            child: Image.asset(p.image,
                                height: p.height * k * p.trip.scaleAt(step.at.dy, atCounter: _patronScale), excludeFromSemantics: true),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// 櫃台前排隊的第 [i] 位（還在走過來的由 [_strollers] 畫）；前一位拿到菜走掉時往前補一格；
  /// 等不耐煩會原地踮腳，第一位剩不到 5 分鐘踮得更急。頭上的泡泡另外畫在最上層（[_orderWaitBubble]）。
  Widget _queueCustomer(int i, StallCustomer c, double k) {
    final h = _customerHeight(c, k);
    final still = MediaQuery.of(context).disableAnimations;
    if (!still && !_queueAnim.isAnimating) _queueAnim.repeat();
    const boxW = 80.0;
    return AnimatedBuilder(
      key: ValueKey('street_queue_$i'),
      animation: Listenable.merge([_queueAnim, _serveAnim]),
      builder: (context, _) {
        final store = _launcher.store;
        // 正在遞菜：第一位由 [_serveLayer] 畫
        if (_servedFood != null && i == 0) return const SizedBox.shrink();
        if (_queued?[c.image]?.trip != null) return const SizedBox.shrink();
        final sec = _queueSec;
        // 開張動畫：從畫面右邊外面走進來，後面的晚一點到
        final p = still || !_opening ? 1.0 : _openPhase(0.3 + i * 0.05, 0.9 + i * 0.05);
        final away = (1 - Curves.easeOut.transform(p)) * max(260.0, _rightOut - _queueX);
        // 前一位走開後往前補
        final shift = _serveShift;
        final left = i == 0 ? store.stallOrder?.left(store.now) : null;
        final hurry = left != null && left < const Duration(minutes: 5);
        // 每隔一陣子踮兩下腳，每個人錯開
        final beat = (sec / (hurry ? 1.2 : 2.6) + i * 0.37) % 1;
        final walking = p < 1 || (shift > 0 && shift < 1);
        final hop = still
            ? 0.0
            : walking
                ? 3 * k * sin((p + shift) * 22).abs()
                : beat > 0.4
                    ? 0.0
                    : (hurry ? 7.0 : 3.0) * sin(beat / 0.4 * 2 * pi).abs();
        return Positioned(
          left: (_queueX + (i - shift) * _queueGap + away) * k - boxW / 2,
          width: boxW,
          top: _counterY * k - h - hop,
          child: IgnorePointer(
            child: Transform.flip(
              // 面向攤位（左邊）站著等
              flipX: !c.facesLeft,
              child: Image.asset(c.image,
                  key: i == 0 && store.stallOrder != null ? const ValueKey('street_queue_waiting') : null,
                  height: h,
                  excludeFromSemantics: true),
            ),
          ),
        );
      },
    );
  }

  /// 等菜客人頭上的泡泡：點的菜和剩下的時間，剩不到 5 分鐘變紅。
  /// 畫在所有人上面、坐板凳的人說話的泡泡再上去一點，才不會互相蓋住。
  Widget? _orderWaitBubble(double k) {
    final store = _launcher.store;
    final order = store.stallOrder;
    if (order == null || _opening || _customers.isEmpty || _servedFood != null) return null;
    // 新客人走到了才開口點
    if (_queued?[_customers.first.image]?.trip != null) return null;
    final left = order.left(store.now);
    final hurry = left < const Duration(minutes: 5);
    final food = foods.firstWhere((f) => f.id == order.foodId);
    final time = '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}';
    final ink = hurry ? StreetColors.redInk : Wood.ink;
    const boxW = 160.0;
    const boxH = 28.0;
    // 多層樓外觀：泡泡貼在一樓屋簷上，不蓋住樓上；攤車照舊浮在客人頭上
    final look = StallLook.of(store.stallLevel);
    return Positioned(
      left: _queueX * k - boxW / 2,
      width: boxW,
      top: look.tall
          ? look.lightsTopOnStreet * k - boxH + 4
          : _stoolFeetY * k - _sitHeight * k - (_roomToTalk(k) ? 26 : 0) - boxH - 6,
      height: boxH,
      child: IgnorePointer(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            key: const ValueKey('street_order_wait'),
            padding: const EdgeInsets.fromLTRB(4, 2, 8, 2),
            decoration: BoxDecoration(
              color: hurry ? const Color(0xFFFFE3DC) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: hurry ? StreetColors.redInk : Wood.outline, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (order.flavor case final flavor?)
                  FlavorCutlet(flavor, size: 20)
                else if (food.image != null)
                  Image.asset(food.image!, height: 18, excludeFromSemantics: true),
                const SizedBox(width: 3),
                Text(l10n.cook46(order.nameWithCount, time),
                    style: TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 網紅加持（客人加倍）的那兩小時：看到貼文的粉絲來排隊、記者來採訪。網紅還在街上時先不出現。
  bool get _fansHere {
    final store = _launcher.store;
    return store.stallOpened &&
        store.stallBoostUntil != null &&
        store.stallPausedUntil == null &&
        _guest == null &&
        _tour == null;
  }

  /// 粉絲擠在排隊客人後面（攤位右前方，略為交疊像一小群）；記者站在攤位左邊、櫃台前，面向攤位。[line] 是輪到他時說的話。
  static const _fans = [
    (image: 'assets/street/fan_cap.png', x: 384.0, height: 112.0, baseY: 532.0, flip: true),
    (image: 'assets/street/fan_girl.png', x: 422.0, height: 106.0, baseY: 524.0, flip: true),
    (image: 'assets/street/fan_office.png', x: 458.0, height: 114.0, baseY: 530.0, flip: true),
    (image: 'assets/street/reporter.png', x: 200.0, height: 111.0, baseY: 536.0, flip: false),
  ];

  String _fanLine(int i) => switch (i) {
        0 => l10n.event26,
        1 => l10n.event27,
        2 => l10n.event28,
        _ => l10n.event29,
      };

  Widget _fan(int i, double k) {
    final c = _fans[i];
    final h = c.height * k * (1 - (c.baseY - _counterY) / 576 * 0.8);
    final still = MediaQuery.of(context).disableAnimations;
    if (!still && !_queueAnim.isAnimating) _queueAnim.repeat();
    const boxW = 150.0;
    return AnimatedBuilder(
      key: ValueKey(i == 3 ? 'street_reporter' : 'street_fan_$i'),
      animation: Listenable.merge([_queueAnim, _fansIn]),
      builder: (context, _) {
        // 從畫面右邊外面走進來，後面的晚一點到
        final arrive = Curves.easeOut.transform(((_fansIn.value - i * 0.12) / 0.64).clamp(0.0, 1.0));
        final v = still ? 0.0 : _queueAnim.value;
        // 四個人輪流說話，一人一段、不重疊
        // 一圈 20 秒裡輪兩輪（約 10 秒一輪），四個人輪流說話，一人一段、不重疊
        var talking = !still && arrive >= 1 && (v * 2 + i * 0.25) % 1 < 0.2;
        final breathe = still ? 1.0 : 1 + 0.015 * sin((v * 10 + i * 0.3) * 2 * pi);
        final left = (c.x + (1 - arrive) * max(300.0, _rightOut + 40 - c.x)) * k - boxW / 2;
        // 站在畫面右緣附近：泡泡往左挪，不要被切掉（泡泡寬約 boxW）
        final onScreenRight = left + boxW - (_scroll.hasClients ? _scroll.offset : 0);
        // 人不在畫面上就不說話（不然泡泡挪進畫面，看起來像旁邊的人在說）
        final onScreenCenter = onScreenRight - boxW / 2;
        if (onScreenCenter < 10 || onScreenCenter > _viewport - 10) talking = false;
        final nudge = talking ? -(onScreenRight - _viewport + 4).clamp(0.0, boxW) : 0.0;
        return Positioned(
          left: left,
          width: boxW,
          top: _counterY * k - h - 26 + (c.baseY - _counterY) * k * 0.35,
          child: IgnorePointer(
            child: SizedBox(
              child: Column(
                children: [
                  SizedBox(
                    height: 26,
                    child: talking
                        ? Transform.translate(
                            offset: Offset(nudge, 0),
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SpeechBubble(_fanLine(i), key: ValueKey('street_fan_line_$i'))),
                          )
                        : null,
                  ),
                  _WalkBob(
                    walking: arrive < 1,
                    stride: const Duration(milliseconds: 900),
                    child: Transform.flip(
                      flipX: c.flip,
                      child: Transform.scale(
                        scaleY: breathe,
                        alignment: Alignment.bottomCenter,
                        child: Image.asset(c.image, height: h, excludeFromSemantics: true),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// 我的攤位旁的擂台小旗子：這週還在比是「擂台中」，收入超過對手是「領先」。沒在比回傳 null。
  Widget? _rivalFlag() {
    final store = _launcher.store;
    final week = store.rivalWeek;
    if (week == null) return null;
    final ahead = week.earned > 0 && week.earned >= week.rivalEarned(store.now);
    return Container(
      key: ValueKey(ahead ? 'street_rival_ahead' : 'street_rival_on'),
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 2),
      decoration: BoxDecoration(
        color: ahead ? StreetColors.gold : const Color(0xFFFFF4DC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: StreetColors.goldEdge, width: 2),
      ),
      child: Text(ahead ? l10n.rival25 : l10n.rival24, style: _badgeText),
    );
  }

  /// 我的攤位人氣：1～3 團火加小字（冷清／普通／熱門）；沒開張、賣完改寫字。
  Widget _popularityBadge() {
    final store = _launcher.store;
    final stats = store.stallStats;
    final Widget content;
    final String label;
    if (!store.stallOpened) {
      // 存夠開張費時換成綠色的「可以開張了！」
      label = store.canOpenStall ? l10n.street58 : l10n.street52;
      content = Text(label, style: store.canOpenStall ? _badgeText.copyWith(color: StreetColors.greenInk) : _badgeText);
    } else if (store.stallPausedUntil != null) {
      label = l10n.event15;
      content = Text(label, key: const ValueKey('street_mine_paused'), style: _badgeText);
    } else if (stats.stock == 0) {
      label = l10n.street53;
      content = Text(label, style: _badgeText);
    } else {
      final heat = stats.busy ? _Heat.hot : (stats.quiet ? _Heat.cold : _Heat.warm);
      label = l10n.street54(_heatWord(heat));
      content = _heatRow(heat);
    }
    return Semantics(
      label: label,
      child: Container(
        key: const ValueKey('street_mine_popularity'),
        padding: const EdgeInsets.fromLTRB(6, 3, 6, 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4DC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: StreetColors.goldEdge, width: 2),
        ),
        child: ExcludeSemantics(child: content),
      ),
    );
  }

  String _heatWord(_Heat h) => switch (h) {
        _Heat.hot => l10n.street55,
        _Heat.warm => l10n.street56,
        _Heat.cold => l10n.street57,
      };

  /// 火焰越多越熱門（用系統的 🔥，不加字）；冷清時是一團轉成灰色、快熄掉的火。
  Widget _heatRow(_Heat heat) {
    final flames = switch (heat) { _Heat.hot => 3, _Heat.warm => 2, _Heat.cold => 1 };
    Widget flame(int i) =>
        Text('🔥', key: ValueKey('street_flame_$i'), style: const TextStyle(fontSize: 13, height: 1.1));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < flames; i++)
          if (heat == _Heat.cold)
            const ColorFiltered(
                colorFilter: _greyscale,
                child: Opacity(
                    opacity: 0.7,
                    child: Text('🔥', key: ValueKey('street_flame_0'), style: TextStyle(fontSize: 13, height: 1.1))))
          else
            flame(i),
      ],
    );
  }

  static const _greyscale = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  static const _badgeText = TextStyle(color: StreetColors.goldInk, fontSize: 11, fontWeight: FontWeight.w900);

  Widget _coinBubble(int coins) => Container(
        key: const ValueKey('street_stall_pending'),
        padding: const EdgeInsets.fromLTRB(8, 2, 9, 3),
        decoration: BoxDecoration(
          color: StreetColors.gold,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: StreetColors.goldEdge, width: 2),
        ),
        child: CoinText('${CoinText.marker} $coins',
            style: const TextStyle(color: StreetColors.goldInk, fontSize: 13, fontWeight: FontWeight.w900)),
      );

  /// 一排圓點代表整條街，點了直接走過去。
  Widget _miniMap() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Row(
          children: [
            for (final s in StreetStall.values) ...[
              if (s.index > 0)
                Expanded(
                    child: Container(
                        height: 3, margin: const EdgeInsets.only(bottom: 16), color: StreetColors.panelBorder)),
              GestureDetector(
                key: ValueKey('street_dot_${s.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _goTo(s),
                child: Semantics(
                  button: true,
                  selected: s == _at,
                  label: name(s),
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: s == _at ? 18 : 12,
                          height: s == _at ? 18 : 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: s == _at ? StreetColors.gold : (_closed(s) ? StreetColors.shutter : _awning(s)),
                            border: Border.all(color: s == _at ? StreetColors.goldEdge : StreetColors.ink, width: 2),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(_short(s),
                            style: TextStyle(
                              color: s == _at ? StreetColors.gold : StreetColors.mist,
                              fontSize: 11,
                              fontWeight: s == _at ? FontWeight.w900 : FontWeight.w700,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );

  /// 下面的木頭視窗：目前站的這一攤可以做什麼。
  /// 每一攤的視窗都先排好（看不到、按不到），高度取最高的那個：街景撐滿剩下的空間，
  /// 視窗高度固定，走到哪一攤街景都一樣大，不會忽遠忽近。
  /// 矮的攤位視窗撐到一樣高，多出來的空間放這攤的小資訊（[_Fill]）。
  Widget _panel() => IndexedStack(
        alignment: Alignment.bottomCenter,
        sizing: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              layoutBuilder: (current, previous) =>
                  Stack(fit: StackFit.expand, children: [...previous, if (current != null) current]),
              child: KeyedSubtree(key: ValueKey('street_panel_${_at.name}'), child: _panelBox(_at)),
            ),
          ),
          for (final s in StreetStall.values)
            TickerMode(enabled: false, child: ExcludeSemantics(child: _panelBox(s, measure: true))),
        ],
      );

  /// [measure] 是只拿來量高度的那份。
  Widget _panelBox(StreetStall at, {bool measure = false}) => WoodPanel(
        seed: 11,
        radius: 16,
        depth: 5,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(
            mainAxisSize: measure ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _panelTitle(at),
              const SizedBox(height: 2),
              for (final w in _panelBody(at, measure: measure))
                if (w is _Fill)
                  // 量高度時照原本大小排；看得到的那份把剩下的空間給它、置中
                  measure
                      ? Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: w.child)
                      : Expanded(child: Center(child: w.child))
                else
                  w,
            ],
          ),
        ),
      );

  /// 下方視窗的攤位名稱：置中；我的攤位旁邊有鉛筆可以改名（左邊留同寬的空位，名字才會在正中間）。
  Widget _panelTitle(StreetStall at) {
    final mine = at == StreetStall.mine;
    const side = 34.0;
    return SizedBox(
      height: side,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (mine) const SizedBox(width: side),
          Flexible(
            child: Text(
              name(at),
              key: const ValueKey('street_panel_title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                shadows: outline(Wood.outline),
              ),
            ),
          ),
          // 翻牌攤：大胃王賽季（有賽季的月份才顯示）
          if (at == StreetStall.cards && _launcher.store.season != null)
            GestureDetector(
              key: const ValueKey('street_season'),
              onTap: () async {
                await showSeasonInfo(context, _launcher.store,
                    onBoard: _launcher.seasonBoard.available ? _openBoard : null);
                if (mounted) setState(() {});
              },
              child: Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: StreetColors.gold,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Wood.outline, width: 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                        '🏆 ${switch (_launcher.seasonBoard.cachedMe(_launcher.store.season!)) {
                          final me? => l10n.seasonPillRank(me.rank),
                          null => l10n.seasonPill,
                        }}',
                        style: const TextStyle(color: Wood.outline, fontSize: 14, fontWeight: FontWeight.w900)),
                    const Icon(Icons.info_outline_rounded, color: Wood.outline, size: 14),
                  ],
                ),
              ),
            ),
          // 撈金魚攤等級（開幕後才顯示）
          if (at == StreetStall.fish && _launcher.store.boothOpen(GameBooth.goldfish))
            GestureDetector(
              key: const ValueKey('street_fish_level'),
              onTap: () => showFishStallInfo(context, _launcher.store),
              child: Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                color: StreetColors.gold,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Wood.outline, width: 2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Lv.${_launcher.store.fishStallLevel}',
                      style: const TextStyle(color: Wood.outline, fontSize: 14, fontWeight: FontWeight.w900)),
                  // 告訴玩家可以點
                  const Icon(Icons.info_outline_rounded, color: Wood.outline, size: 14),
                ],
              ),
            ),
            ),
          // 有賣東西的攤位：直接打開這攤的商店
          if (_shopTap(at) case final onTap?)
            GestureDetector(
              key: ValueKey('street_shop_${at.name}'),
              onTap: onTap,
              child: Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: StreetColors.gold,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Wood.outline, width: 2),
                ),
                child: Text('🛒 ${l10n.streetShop}',
                    style: const TextStyle(color: Wood.outline, fontSize: 14, fontWeight: FontWeight.w900)),
              ),
            ),
          if (mine)
            SizedBox.square(
              dimension: side,
              child: IconButton(
                key: const ValueKey('street_rename'),
                tooltip: l10n.stall34,
                padding: EdgeInsets.zero,
                onPressed: () async {
                  await renameStall(context, _launcher);
                  if (mounted) setState(() {});
                },
                icon: const Icon(Icons.edit_rounded, color: StreetColors.gold, size: 20),
              ),
            ),
        ],
      ),
    );
  }

  /// 面板標題旁「商店」按鈕要做的事：撈金魚、射氣球、套圈圈、彈珠台（開幕後）打開這攤的商店，
  /// 金幣攤打開商店的金幣攤分頁。
  VoidCallback? _shopTap(StreetStall at) => switch (at) {
        StreetStall.fish when _launcher.store.boothOpen(GameBooth.goldfish) => () => _openShop(ShopStall.goldfish),
        StreetStall.balloons when _launcher.store.boothOpen(GameBooth.balloons) => () => _openShop(ShopStall.balloons),
        StreetStall.rings when _launcher.store.boothOpen(GameBooth.rings) => () => _openShop(ShopStall.rings),
        StreetStall.pinball when _launcher.store.boothOpen(GameBooth.pinball) => () => _openShop(ShopStall.pinball),
        StreetStall.coins when widget.onTopUp != null => _topUp,
        _ => null,
      };

  Future<void> _openShop(ShopStall stall) async {
    _launcher.sounds.play(Sfx.flip);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ShopScreen(
        store: _launcher.store,
        sounds: _launcher.sounds,
        purchases: _launcher.purchases,
        ads: _launcher.ads,
        stall: stall,
      ),
    ));
    if (mounted) setState(() {});
  }

  List<Widget> _panelBody(StreetStall at, {bool measure = false}) {
    const desc = TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w700, height: 1.35);
    Widget note(String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Wood.plaque,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Wood.plaqueEdge, width: 1.2),
          ),
          child: CoinText(text, style: desc),
        );
    // 固定行數的說明：不自動換行，窄螢幕整段等比縮小，每支手機都是一樣的行數
    Widget fixedNote(String text) => Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Wood.plaque,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Wood.plaqueEdge, width: 1.2),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(text, softWrap: false, style: desc),
          ),
        );
    final store = _launcher.store;
    switch (at) {
      case StreetStall.mine:
        final pending = store.stallPendingPreview;
        const cost = StallStats.openCost;
        if (!store.stallOpened) {
          final can = store.canOpenStall;
          return [
            note(l10n.street30(cost)),
            const SizedBox(height: 8),
            _bigButton(
              key: 'open_stall',
              label: can ? l10n.street59(cost) : l10n.street60(cost, min(store.coins, cost)),
              color: can ? StreetColors.green : Wood.mid,
              edge: can ? StreetColors.greenInk : Wood.edge,
              // 金幣不夠：走去翻牌攤賺
              onTap: can ? _enterStall : () => _goTo(StreetStall.cards),
            ),
          ];
        }
        final stats = store.stallStats;
        return [
          note(l10n.street19),
          _Fill(Row(children: [
            Expanded(
                child: _InfoTile(
                    key: const ValueKey('street_info_level'),
                    icon: '🏮',
                    label: l10n.streetInfoLevel,
                    value: 'Lv.${store.stallLevel}')),
            const SizedBox(width: 8),
            Expanded(
                child: _InfoTile(
                    key: const ValueKey('street_info_heat'),
                    icon: '🔥',
                    label: l10n.stall02,
                    value: '${stats.popularity}%')),
            const SizedBox(width: 8),
            Expanded(
                child: _InfoTile(
                    key: const ValueKey('street_info_stock'),
                    icon: Image.asset('assets/foods/chicken_cutlet.png',
                        width: 22, height: 20, excludeFromSemantics: true),
                    label: l10n.streetInfoStock,
                    value: l10n.streetInfoStockValue(store.stallStock),
                    warn: store.stallStock <= 0)),
          ])),
          _bigButton(
            key: 'open_stall',
            label: pending > 0 ? l10n.street20(pending) : l10n.street31,
            color: StreetColors.green,
            edge: StreetColors.greenInk,
            onTap: _enterStall,
            // 攤位裡有事可做（客人點餐、領收入拿擂台獎牌、新的裝潢）
            dot: store.stallOrder != null || store.rivalDot || store.decorDot,
          ),
        ];
      case StreetStall.cards:
        final daily = store.dailyChallengePlayed;
        return [
          note(l10n.street12),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: TutorialTarget(
                    // 新手導覽第 2 步：從大胃王開始（一進去就能翻牌，不用先選關卡）
                    active: !measure && !store.tutorialDone,
                    text: l10n.tutorial02,
                    onSkip: _skipTutorial,
                    alignLeft: true,
                    child: _ModeCard(
                    buttonKey: 'endless',
                    image: HomeArt.bowl,
                    title: l10n.street13,
                    subtitle: store.endlessBest > 0 ? l10n.street16(store.endlessBest) : l10n.street17,
                    color: StreetColors.red,
                    edge: StreetColors.redInk,
                    badge: l10n.ticket09(store.playTickets),
                    onTap: () => _openWithTicket(_launcher.endless),
                  ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeCard(
                    buttonKey: 'daily_challenge',
                    image: HomeArt.dart,
                    title: l10n.street14,
                    subtitle: daily ? l10n.home05(store.dailyChallengeBest) : store.dailyRule.title,
                    color: const Color(0xFFF2A53A),
                    edge: const Color(0xFF8A4F0A),
                    dot: !daily,
                    dim: daily,
                    badge: store.dailyStreak > 0 ? l10n.home20(store.dailyStreak) : null,
                    onTap: daily ? () => _toast(l10n.home14) : () => _open(_launcher.endless(daily: true)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeCard(
                    buttonKey: 'start',
                    image: HomeArt.map,
                    title: l10n.street15,
                    subtitle: l10n.street18(_launcher.latestLevel + 1),
                    color: StreetColors.green,
                    edge: StreetColors.greenInk,
                    onTap: () => _open(_launcher.levelSelect()),
                  ),
                ),
              ],
            ),
          ),
        ];
      case StreetStall.fish || StreetStall.balloons || StreetStall.rings || StreetStall.pinball
          when !_boothOpen(_boothAt(at)!):
        final booth = _boothAt(at)!;
        final (String goLabel, VoidCallback go, String icon, String label) = switch (booth.goal) {
          BoothGoal.tour => (l10n.boothGoTour, () => _open(_launcher.levelSelect()), '🗺️', l10n.street15),
          BoothGoal.fishStall => (l10n.boothGoFish, () => _goTo(StreetStall.fish), '🐟', l10n.street05),
          BoothGoal.myStall => (l10n.boothGoStall, () => _goTo(StreetStall.mine), '🏮', l10n.street03),
        };
        return [
          note(_boothSoon(booth)),
          _Fill(Row(children: [
            Expanded(
              child: _InfoTile(
                key: const ValueKey('street_info_booth'),
                icon: icon,
                label: label,
                value: _boothProgressText(booth),
              ),
            ),
          ])),
          _bigButton(
            key: 'booth_go_${booth.goal.name}',
            label: goLabel,
            color: StreetColors.green,
            edge: StreetColors.greenInk,
            onTap: go,
          ),
        ];
      case StreetStall.fish:
        return [
          note(l10n.fish23),
          _Fill(Row(children: [
            Expanded(
              child: _InfoTile(
                key: const ValueKey('street_info_tickets'),
                icon: const TicketIcon(width: 26, mark: '玩'),
                label: l10n.ticket04,
                value: '×${store.playTickets}',
                action: l10n.streetInfoBuyTicket,
                onTap: measure ? null : _buyTicket,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoTile(
                key: const ValueKey('street_info_fish_best'),
                icon: '🐟',
                label: l10n.streetInfoBest,
                value: store.fishBest > 0 ? l10n.streetInfoFishValue(store.fishBest) : l10n.streetInfoNone,
              ),
            ),
          ])),
          _bigButton(
            key: 'start_fish',
            label: store.boothFreePlay(GameBooth.goldfish) ? '🎁 ${l10n.boothFreePlay}' : l10n.fish24,
            color: const Color(0xFF3F8FD6),
            edge: const Color(0xFF1D4E80),
            onTap: () => _openBooth(GameBooth.goldfish),
            dot: store.boothFreePlay(GameBooth.goldfish),
          ),
        ];
      case StreetStall.coins:
        final claim = store.dailyClaimableCount;
        final adLeft = store.shopAdCoinsLeft;
        return [
          fixedNote(l10n.street70),
          _Fill(Row(children: [
            Expanded(
              child: _InfoTile(
                key: const ValueKey('street_info_daily'),
                icon: '📅',
                label: l10n.home09,
                value: claim > 0 ? l10n.streetInfoDailyReady(claim) : l10n.streetInfoDailyDone,
                dot: claim > 0,
                onTap: measure ? null : _openDaily,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoTile(
                key: const ValueKey('street_info_ad_coins'),
                icon: '📺',
                label: l10n.streetInfoAdCoins(shopAdCoins),
                value: adLeft > 0 ? l10n.streetInfoAdCoinsLeft(adLeft) : l10n.streetInfoWheelDone,
                action: l10n.streetInfoAdCoinsTap,
                onTap: measure || adLeft <= 0 ? null : _watchAdForCoins,
              ),
            ),
          ])),
          if (widget.onTopUp != null) ...[
            _bigButton(
              key: 'start_coins',
              label: l10n.shop02,
              color: const Color(0xFFE39410),
              edge: const Color(0xFF8C5300),
              onTap: _topUp,
            ),
          ],
        ];
      case StreetStall.champion:
        final champ = _shownChampion;
        final canBoard = store.season != null && _launcher.seasonBoard.available;
        final board = _bigButton(
          key: 'champion_board',
          label: l10n.streetChampionBoard,
          color: const Color(0xFFE0A21C),
          edge: const Color(0xFF7A4A00),
          onTap: _openBoard,
        );
        if (champ == null) return [fixedNote(l10n.streetChampionEmpty), if (canBoard) board];
        return [
          _Fill(Row(children: [
            Expanded(
              child: _InfoTile(
                key: const ValueKey('street_info_champion'),
                icon: '👑',
                label: champ.season.title,
                value: champ.shownName(store.seasonHidden),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoTile(
                key: const ValueKey('street_info_champion_score'),
                icon: '🏆',
                label: _leaderShown ? l10n.streetLeaderScore : l10n.streetChampionScore,
                value: l10n.streetChampionScoreValue(champ.entry.score, champ.stall?.level ?? 1),
              ),
            ),
          ])),
          if (_leaderShown) fixedNote(l10n.streetLeaderNote),
          if (canBoard) board else fixedNote(l10n.streetChampionNote),
        ];
      case StreetStall.balloons || StreetStall.rings || StreetStall.pinball:
        final booth = _boothAt(at)!;
        final best = store.boothBest(booth);
        final (String intro, String start, Color color, Color edge, String icon) = switch (booth) {
          GameBooth.balloons => (
              l10n.balloonIntro,
              l10n.balloonStart,
              const Color(0xFF8B6BD6),
              const Color(0xFF4A3590),
              '🎈'
            ),
          GameBooth.rings => (l10n.ringIntro, l10n.ringStart, StreetColors.green, StreetColors.greenInk, '⭕'),
          _ => (l10n.pinIntro, l10n.pinStart, const Color(0xFFE39410), const Color(0xFF8C5300), '🔮'),
        };
        return [
          note(intro),
          _Fill(Row(children: [
            Expanded(
              child: _InfoTile(
                key: ValueKey('street_info_tickets_${booth.name}'),
                icon: const TicketIcon(width: 26, mark: '玩'),
                label: l10n.ticket04,
                value: '×${store.playTickets}',
                action: l10n.streetInfoBuyTicket,
                onTap: measure ? null : _buyTicket,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoTile(
                key: ValueKey('street_info_best_${booth.name}'),
                icon: icon,
                label: l10n.streetInfoBest,
                value: best > 0 ? l10n.boothBestValue(best) : l10n.streetInfoNone,
              ),
            ),
          ])),
          _bigButton(
            key: 'start_${booth.name}',
            label: store.boothFreePlay(booth) ? '🎁 ${l10n.boothFreePlayAny}' : start,
            color: color,
            edge: edge,
            onTap: () => _openBooth(booth),
            dot: store.boothFreePlay(booth),
          ),
        ];
      case StreetStall.soonA || StreetStall.soonB:
        return [note(l10n.street23)];
    }
  }

  Widget _bigButton(
          {required String key,
          required String label,
          required Color color,
          required Color edge,
          required VoidCallback onTap,
          bool dot = false}) =>
      PressScale(
        key: ValueKey(key),
        onTap: onTap,
        child: _withDot(dot, key, Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: edge, width: 2.5),
            boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 4))],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: CoinText(label,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    shadows: outline(edge, width: 1.2))),
          ),
        )),
      );

  /// 按鈕右上角的紅點（有事可做）。
  static Widget _withDot(bool dot, String key, Widget child) => !dot
      ? child
      : Stack(
          clipBehavior: Clip.none,
          children: [
            child,
            Positioned(
              right: 6,
              top: -4,
              child: Container(
                key: ValueKey('${key}_dot'),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                    color: StreetColors.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
              ),
            ),
          ],
        );
}

/// 翻牌攤裡的一種玩法：彩色方塊，上面玩法名稱、下面一行小字。
/// 攤位視窗裡撐滿剩下空間的那一塊。
class _Fill extends StatelessWidget {
  const _Fill(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// 攤位視窗裡的小資訊格：圖示、名稱、數字；可以按的話下面有一行小字。
class _InfoTile extends StatelessWidget {
  const _InfoTile(
      {super.key,
      required this.icon,
      required this.label,
      required this.value,
      this.action,
      this.onTap,
      this.dot = false,
      this.warn = false});

  /// 標題前的小圖：表情符號字串或圖。
  final Object icon;
  final String label;
  final String value;

  /// 可以按時下面的小字；沒給就用「點我看看」。
  final String? action;
  final VoidCallback? onTap;
  final bool dot;
  final bool warn;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: Wood.plaque,
        borderRadius: BorderRadius.circular(10),
        // 邊框一樣粗：量高度那份不能按，高度也要一樣
        border: Border.all(color: onTap != null ? StreetColors.gold : Wood.plaqueEdge, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon case final Widget w)
                SizedBox(height: 20, child: Center(child: w))
              else
                Text('$icon', style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Wood.ink, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            // 值裡有 🪙（遊戲攤的個人紀錄）畫成金幣圖示
            child: CoinText(value,
                style:
                    TextStyle(color: warn ? StreetColors.redInk : Wood.ink, fontSize: 17, fontWeight: FontWeight.w900)),
          ),
          if (onTap != null)
            Text(action ?? l10n.streetInfoOpen,
                maxLines: 1,
                style: const TextStyle(color: Color(0xFF8A4F0A), fontSize: 11, fontWeight: FontWeight.w800)),
        ],
      ),
    );
    final body = dot
        ? Stack(clipBehavior: Clip.none, children: [
            tile,
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                      color: StreetColors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2))),
            ),
          ])
        : tile;
    if (onTap == null) return body;
    return PressScale(onTap: onTap!, child: body);
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.buttonKey,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.edge,
    required this.onTap,
    this.dot = false,
    this.dim = false,
    this.badge,
  });

  final String buttonKey;

  /// 上面的插圖（跟首頁原本的三個玩法按鈕同一套）。
  final String image;
  final String title;
  final String subtitle;
  final Color color;
  final Color edge;
  final VoidCallback onTap;
  final bool dot;
  final bool dim;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      key: ValueKey(buttonKey),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Opacity(
            opacity: dim ? 0.6 : 1,
            child: Container(
              // 撐滿分到的寬度，三格一樣寬
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 68),
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: edge, width: 2.5),
                boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 4))],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(image, height: 50, excludeFromSemantics: true),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(title,
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                          shadows: outline(edge, width: 1.3),
                        )),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(subtitle,
                        maxLines: 1,
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                  if (badge != null) ...[
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(badge!,
                          key: ValueKey('${buttonKey}_badge'),
                          maxLines: 1,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (dot)
            Positioned(
              top: -5,
              right: -5,
              child: Container(
                key: ValueKey('${buttonKey}_dot'),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5473B),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 所在攤位頭上上下跳的金色箭頭。
class _BouncingMarker extends StatefulWidget {
  const _BouncingMarker();

  @override
  State<_BouncingMarker> createState() => _BouncingMarkerState();
}

class _BouncingMarkerState extends State<_BouncingMarker> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    // 減少動態效果時不跳
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.of(context).disableAnimations) _c.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Transform.translate(offset: Offset(0, -6 * _c.value), child: child),
        child: const Icon(Icons.arrow_drop_down_circle_rounded, size: 28, color: StreetColors.gold, shadows: [
          Shadow(color: StreetColors.goldEdge, offset: Offset(0, 2)),
        ]),
      );
}

/// 一張板凳：誰在坐、走過來的路上（[trip]）還是坐下了、坐到什麼時候。時間都是 [_StreetScreenState._queueSec]。
class _Seat {
  StallDiner? who;
  StreetTrip? trip;
  int round = 0;

  /// 坐下的時間；[until] 是吃完的時間，空著時是下一位最早什麼時候來。
  double since = 0, until = 0;

  /// 坐下前最後站的位置。
  Offset feet = Offset.zero;

  bool get sitting => who != null && trip == null;

  static const _talk = 3.0;
  bool leavingSoon(double now) => sitting && now > until - _talk;

  /// 坐下 2 秒後說一句，離開前再說一句。
  bool talking(double now) => leavingSoon(now) || (sitting && now > since + 2 && now < since + 2 + _talk);

  void clear(double next) {
    if (who != null) round++;
    who = null;
    trip = null;
    until = next;
  }
}

/// 排隊的一位：排第幾、現在的位置、還在走就有 [trip]。
class _Queued {
  _Queued(this.who, this.slot, this.at);
  final StallCustomer who;
  int slot;
  Offset at;
  StreetTrip? trip;
}

/// 離開攤位、走在街上的一位。
class _Leaver {
  const _Leaver(this.height, this.facesLeft, this.trip);
  final double height;
  final bool facesLeft;
  final StreetTrip trip;
}

/// 走路的樣子：每一步身體輕輕上下、微微左右擺；停下來就站好。開了減少動態效果時不晃。
class _WalkBob extends StatefulWidget {
  const _WalkBob({required this.walking, required this.child, this.stride = const Duration(milliseconds: 600)});
  final bool walking;
  final Widget child;

  /// 左右各踏一步的時間：走得慢的人步伐也慢，才不會像在原地發抖。
  final Duration stride;

  @override
  State<_WalkBob> createState() => _WalkBobState();
}

class _WalkBobState extends State<_WalkBob> with SingleTickerProviderStateMixin {
  /// 一個循環是左右各踏一步。
  late final _c = AnimationController(vsync: this, duration: widget.stride);

  @override
  void initState() {
    super.initState();
    // 一出現就在走（路人）
    if (widget.walking) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.walking && !MediaQuery.of(context).disableAnimations) _c.repeat();
      });
    }
  }

  @override
  void didUpdateWidget(_WalkBob old) {
    super.didUpdateWidget(old);
    if (widget.walking == old.walking) return;
    if (widget.walking && !MediaQuery.of(context).disableAnimations) {
      _c.repeat();
    } else {
      _c.animateTo(0, duration: const Duration(milliseconds: 120));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final t = _c.value * 2 * pi;
          // 一個循環兩步：每一步平順地起伏一次（不是硬彈跳），身體隨步伐微微左右擺
          final bob = (1 - cos(t * 2)) / 2;
          final sway = sin(t) * 0.03;
          return Transform.translate(
            offset: Offset(0, -2.5 * bob),
            child: Transform.rotate(angle: sway, alignment: Alignment.bottomCenter, child: child),
          );
        },
        child: widget.child,
      );
}

/// 我的攤位人氣的三種熱度。
enum _Heat { hot, warm, cold }

/// 路人在攤位前停下來說的話。
enum _Line { mine, cards, cardsToo, fish, coins, comingSoon, balloons, rings, pinball, champion }

/// 路人行程的一站：走到 [x]（以圖寬 1728 計，是路人的中心）後停 [pause] 秒；有 [line] 就冒泡泡說話。
/// [y] 是腳踩的位置（以圖高 576 計），沒給就走在自己平常那條線上；給比較小的值就是往上走到攤位前面。

/// 在攤位板凳待多久（秒）：約 20、40 或 60 秒（再隨機加減 3 秒），照 [who]、第幾輪固定亂數，每次玩都一樣。
double _lingerSeconds(int who, int round) {
  final r = Random(who * 7919 + round * 104729);
  return const [20.0, 40.0, 60.0][r.nextInt(3)] + (r.nextDouble() * 6 - 3);
}

class _Stop {
  const _Stop(this.x, {this.y, this.pause = 0, this.line, this.turn = 0});
  final double x;
  final double? y;
  final double pause;
  final _Line? line;

  /// 第幾次有人來這裡（換台詞用）。
  final int turn;
}

/// 一位路人的設定：照 [stops] 的順序走一趟。
class _Walker {
  const _Walker(this.image,
      {required this.stops,
      required this.feetY,
      required this.speed,
      required this.height,
      this.startX,
      this.facesLeft = false});
  final String image;

  /// 圖本身就面向左邊（其他人的圖面向右邊）。
  final bool facesLeft;
  final List<_Stop> stops;
  final double feetY;

  /// 每秒走多少（以圖寬 1728 計）。
  final double speed;

  /// 一開始就走到這個 x；null 是從頭走。
  final double? startX;

  /// 身高（以圖高 576 計）。
  final double height;
}

/// 行程裡的一段：走路（從 [from] 走到 [to]）或停下（兩點一樣，可能在說話）。位置是（x, 腳踩的 y）。
class _Leg {
  _Leg(this.from, this.to, this.seconds, {this.line, this.turn = 0, required this.facingLeft});
  final Offset from;
  final Offset to;
  final double seconds;
  final _Line? line;
  final int turn;

  final bool facingLeft;
  bool get walking => from != to;
}

/// 在街上照行程走的路人：一步一步地走，到攤位前停下來看看、說句話。開了減少動態效果時站著不動、不說話。
class _Passerby extends StatefulWidget {
  const _Passerby({
    super.key,
    required this.walker,
    required this.scale,
    required this.say,
    this.quiet = false,
    this.alarmAt,
    this.alarmLine = '',
    this.nearer,
    required this.seenAt,
    this.onDone,
    this.away = false,
  });

  /// 正在我的攤位排隊、坐著吃，或在走過去、走回來的路上：這裡先不畫，也停在原地，走回來後接著逛。
  final bool away;

  /// 走完一趟、離開街上了。
  final VoidCallback? onDone;

  /// 把現在的位置記在這裡（看圖認人）。
  final Map<String, Offset> seenAt;
  final _Walker walker;
  final double scale;

  /// 警察跑過來了，停在這個 x（以圖寬 1728 計）：路人停下來轉頭，走在前排的往後退讓出路，靠近的會喊一聲。null 是沒有警察。
  final double? alarmAt;

  /// 跟粉絲比前後：null 一律畫；false 只在比粉絲後面（腳的 y 小於 [_fanFeetY]）時畫；true 只在比粉絲前面時畫。
  final bool? nearer;

  /// 粉絲腳的 y（以圖高 576 計），見 [_StreetScreenState._fan]。
  static const _fanFeetY = 457.0;

  /// 閃開時靠近的路人喊的話。
  final String alarmLine;

  /// 台詞：同一個地方有好幾句，每繞一圈（[round]）換一句；我的攤位那句要看攤位生意好不好。
  final String Function(_Line line, int round) say;

  /// 先不說話（主角在說開場白）。
  final bool quiet;

  @override
  State<_Passerby> createState() => _PasserbyState();
}

class _PasserbyState extends State<_Passerby> with TickerProviderStateMixin {
  late final List<_Leg> _legs = _plan(widget.walker);
  late final double _total = _legs.fold(0.0, (t, l) => t + l.seconds);
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (_total * 1000).round()),
    value: _startAt(),
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone?.call();
    });
  bool _still = false;

  /// 看到警察往旁邊閃：0 是照常走，1 是閃好了。
  late final _dodge = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  /// 這次要往後退、往旁邊讓多少（以插畫座標計；已經在攤位前面的不用退）、要不要喊一聲。
  double _dodgeBack = 0;
  double _dodgeSide = 0;
  bool _shout = false;

  /// 前排（腳的 y 超過這裡）才需要退。
  static const _frontLane = 480.0;
  static const _dodgeDistance = 60.0;

  /// 警察停的地方左右這麼近的路人要讓位，讓到警察左邊這麼遠（主角左邊的空地，手機畫面看得到）。
  static const _clearance = 150.0;
  static const _stepAside = 180.0;

  /// 離警察停的地方多近會喊。
  static const _shoutRange = 260.0;

  /// 一開始就在街上的人：第一次走到 [_Walker.startX] 是行程的哪裡（0～1）。
  double _startAt() {
    final x = widget.walker.startX;
    if (x == null) return 0;
    var t = 0.0;
    for (final l in _legs) {
      final a = l.from.dx, b = l.to.dx;
      if (a != b && (x - a) * (x - b) <= 0) return (t + l.seconds * (x - a) / (b - a)) / _total;
      t += l.seconds;
    }
    return 0; // 走不到那裡就從頭走
  }

  @override
  void didUpdateWidget(_Passerby old) {
    super.didUpdateWidget(old);
    if (old.away != widget.away && !_still) {
      if (widget.away) {
        _c.stop();
      } else if (widget.alarmAt == null && !_dodge.isAnimating) {
        _c.forward();
      }
    }
    if ((old.alarmAt == null) != (widget.alarmAt == null)) _onAlarm();
  }

  static List<_Leg> _plan(_Walker w) {
    final legs = <_Leg>[];
    var left = false;
    Offset at(_Stop s) => Offset(s.x, s.y ?? w.feetY);
    for (var i = 0; i < w.stops.length - 1; i++) {
      final a = at(w.stops[i]);
      final next = w.stops[i + 1];
      final b = at(next);
      if (a != b) {
        if (a.dx != b.dx) left = b.dx < a.dx;
        legs.add(_Leg(a, b, (b - a).distance / w.speed, facingLeft: left));
      }
      if (next.pause > 0) {
        legs.add(_Leg(b, b, next.pause, line: next.line, turn: next.turn, facingLeft: left));
      }
    }
    return legs;
  }

  /// 警察來了：停下來、往後退；警察走了（或小遊戲結束）：退回原位繼續走。
  void _onAlarm() {
    final at = widget.alarmAt;
    if (at != null) {
      final (leg, p) = _now();
      final pos = Offset.lerp(leg.from, leg.to, p)!;
      final front = pos.dy > _frontLane;
      final d = pos.dx - at;
      // 擋在警察要停的地方：往左讓開；在警察跑過來的路上（右邊前排）：往後退
      _dodgeSide = d.abs() < _clearance ? at - _stepAside - pos.dx : 0;
      _dodgeBack = front && d >= _clearance ? _dodgeDistance : 0;
      _shout = (pos.dx + _dodgeSide - at).abs() < _shoutRange;
      _c.stop();
      if (_still) {
        _dodge.value = 1;
      } else {
        _dodge.forward();
      }
      return;
    }
    if (_still) {
      _dodge.value = 0;
      return;
    }
    _dodge.reverse().then((_) {
      if (mounted && widget.alarmAt == null && !widget.away && !_still) _c.forward();
    }, onError: (_) {});
  }

  /// 現在走到哪一段、這段走了多少。
  (_Leg, double) _now() {
    var t = _c.value * _total;
    for (final l in _legs) {
      if (t <= l.seconds) return (l, l.seconds == 0 ? 1 : t / l.seconds);
      t -= l.seconds;
    }
    return (_legs.last, 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.of(context).disableAnimations;
    if (_still) {
      _c.stop();
    } else if (!_c.isAnimating && !widget.away) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    _dodge.dispose();
    super.dispose();
  }

  Widget _street(Widget child) => widget.away ? const SizedBox.shrink() : IgnorePointer(child: child);

  @override
  Widget build(BuildContext context) {
    final w = widget.walker;
    final k = widget.scale;
    const bubbleH = 26.0;
    const boxW = 190.0;
    return AnimatedBuilder(
      animation: Listenable.merge([_c, _dodge]),
      builder: (context, _) {
        final (leg, p) = _now();
        final d = Curves.easeOut.transform(_dodge.value);
        final dodging = _dodge.value > 0;
        final pos = Offset.lerp(leg.from, leg.to, p)! + Offset(_dodgeSide * d, -_dodgeBack * d);
        widget.seenAt[w.image] = pos;
        final x = pos.dx * k;
        // 往上走到攤位前面＝離得比較遠，人稍微變小
        final h = w.height * k * (1 - (w.feetY - pos.dy) / 576 * 0.8);
        if (widget.nearer case final nearer? when nearer != (pos.dy >= _Passerby._fanFeetY)) {
          return const Positioned(left: 0, top: 0, child: SizedBox.shrink());
        }
        final alarmed = widget.alarmAt != null && _dodge.value >= 1;
        final line = _still || widget.quiet ? null : (dodging ? null : leg.line);
        final shout = alarmed && _shout ? widget.alarmLine : null;
        return Positioned(
          left: x - boxW / 2,
          top: pos.dy * k - h - bubbleH,
          width: boxW,
          child: _street(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: bubbleH,
                  child: AnimatedOpacity(
                    opacity: line == null && shout == null ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: shout != null
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SpeechBubble(shout, key: const ValueKey('street_passerby_shout')))
                        : line == null
                            ? const SizedBox.shrink()
                            : FittedBox(fit: BoxFit.scaleDown, child: SpeechBubble(widget.say(line, leg.turn))),
                  ),
                ),
                _WalkBob(
                  // 閃開的途中也是在走
                  walking: !_still && (dodging ? _dodge.isAnimating : leg.walking),
                  stride: const Duration(milliseconds: 1100),
                  child: Transform.flip(
                    // 閃開時轉頭看右邊跑來的警察
                    flipX: (!dodging && leg.facingLeft) != w.facesLeft,
                    child: Image.asset(w.image, height: h, excludeFromSemantics: true),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 照插畫座標的多邊形裁切（[scale]＝插畫到畫面的比例）。
class _PolygonClipper extends CustomClipper<Path> {
  const _PolygonClipper(this.points, this.scale);
  final List<Offset> points;
  final double scale;

  @override
  Path getClip(Size size) => Path()..addPolygon([for (final p in points) p * scale], true);

  @override
  bool shouldReclip(_PolygonClipper old) => old.scale != scale;
}

/// 開張時在攤位上方炸開的一發煙火。
class _OpenBurst {
  _OpenBurst(this.at, this.intensity, this.seed);
  final Offset at;
  final int intensity;
  final int seed;
}

/// 把 [child] 的邊緣淡掉（0 = 不淡；數字是佔寬高的比例），疊在街景上看不出方框。
class SoftEdges extends StatelessWidget {
  const SoftEdges({super.key, required this.child, this.horizontal = 0, this.top = 0, this.bottom = 0});

  final Widget child;
  final double horizontal;
  final double top;
  final double bottom;

  static Shader _ramp(Rect r, Alignment from, Alignment to, double start, double end) => LinearGradient(
        begin: from,
        end: to,
        colors: const [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
        stops: [0, start, 1 - end, 1],
      ).createShader(r);

  @override
  Widget build(BuildContext context) {
    var c = child;
    if (horizontal > 0) {
      c = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => _ramp(r, Alignment.centerLeft, Alignment.centerRight, horizontal, horizontal),
        child: c,
      );
    }
    if (top > 0 || bottom > 0) {
      c = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => _ramp(r, Alignment.topCenter, Alignment.bottomCenter, top, bottom),
        child: c,
      );
    }
    return c;
  }
}

/// 夜市街上的一攤攤位圖（[_StreetScreenState._boothArts]）。
class _BoothArt {
  const _BoothArt(this.name,
      {required this.awning,
      required this.bottom,
      required this.cropTop,
      required this.cropHeight,
      this.shutter = const Rect.fromLTWH(138, 452, 588, 456),
      this.shutterArt = 'assets/street/booth_shutter.png'});

  final String name;
  final double awning;
  final double bottom;
  final double cropTop;
  final double cropHeight;
  final Rect shutter;
  final String shutterArt;

  String get art => 'assets/street/booth_$name.png';
}
