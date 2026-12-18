import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/night_market_data.dart';
import '../game/stall.dart';
import '../game/stall_decor.dart';
import '../l10n/l10n.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../widgets/coin.dart';
import '../widgets/home_buttons.dart';
import '../widgets/match_effects.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/rival_card.dart';
import '../widgets/stall_decor_sheet.dart';
import '../widgets/stall_party.dart';
import '../widgets/street_art.dart';
import '../services/leaderboard_service.dart';
import 'game_launcher.dart';

/// 我的攤位：客人排隊（生意好）或冷冷清清、領離線收入（看廣告 2 倍）、升級攤車、上架招牌菜、看食材剩多少。
/// 按「去翻牌補貨」回到夜市街（pop 回傳 true，夜市街走到翻牌攤）。
class StallScreen extends StatefulWidget {
  const StallScreen({super.key, required this.launcher, this.onTopUp});
  final GameLauncher launcher;

  /// 金幣旁的綠色＋：打開商店的儲值分頁（跟首頁、夜市街一樣）。
  final Future<void> Function()? onTopUp;

  @override
  State<StallScreen> createState() => _StallScreenState();
}

class _StallScreenState extends State<StallScreen> with TickerProviderStateMixin {
  ProgressStore get _store => widget.launcher.store;
  Timer? _tick;

  /// 每隔幾秒換一位客人說話（台詞見 [_orderLine]）。
  Timer? _orderTimer;
  int _order = 0;
  static const _orderEvery = Duration(seconds: 3);
  bool _busy = false;
  final _scroll = ScrollController();

  /// 裝潢視窗開著時試擺的東西（還沒買也能先看）。
  ({DecorSlot slot, StallDecor? decor})? _trying;

  /// 攤車換外觀的慶祝：舊攤車搖晃 → 冒煙閃光 → 新攤位長出來、煙火彩帶、橫幅。
  late final _party = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));

  /// 慶祝開始、煙冒出來之前還先畫原本的外觀。
  StallLook? _oldLook;
  StallLook? _newLook;

  /// 剛換上裝潢的登場動畫。
  late final _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  DecorSlot? _entering;
  bool _entranceBought = false;

  final List<({Offset at, int intensity, int seed})> _bursts = [];
  final List<Timer> _partyTimers = [];
  int _burstSeed = 0;

  StallDecor? _decor(DecorSlot slot) => _trying?.slot == slot ? _trying!.decor : _store.decorOn(slot);

  @override
  void initState() {
    super.initState();
    _start();
    // 收入每 30 秒更新一次
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    _orderTimer = Timer.periodic(_orderEvery, (_) {
      if (mounted) setState(() => _order++);
    });
  }

  Future<void> _start() async {
    // 開張（付開張費）在夜市街做，這裡只結算
    await _store.settleStall();
    await _store.syncRival();
    if (!mounted) return;
    setState(() {});
    await _showRivalResult();
  }

  /// 上週的擂台還沒領獎就跳結算。
  Future<void> _showRivalResult() async {
    final result = _store.rivalResult;
    if (result == null) return;
    final ok = await showRivalResult(context, result);
    if (ok != true || !mounted) return;
    final got = await _store.claimRival();
    if (!mounted) return;
    if (got > 0) {
      widget.launcher.sounds.play(Sfx.coin);
      _toast(l10n.rival26(got));
    }
    setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    _orderTimer?.cancel();
    _scroll.dispose();
    _party.dispose();
    _entrance.dispose();
    for (final t in _partyTimers) {
      t.cancel();
    }
    super.dispose();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: CoinText(text), duration: const Duration(seconds: 2)));
  }

  Future<void> _collect({required bool doubled}) async {
    if (_busy) return;
    if (doubled) {
      setState(() => _busy = true);
      final sounds = widget.launcher.sounds;
      sounds.pauseMusic();
      final earned = await widget.launcher.ads.showRewarded();
      sounds.resumeMusic();
      if (!mounted) return;
      setState(() => _busy = false);
      if (!earned) {
        _toast(l10n.stall12);
        return;
      }
    }
    final hadResult = _store.rivalResult != null;
    final got = await _store.collectStall(doubled: doubled);
    final boards = widget.launcher.leaderboards;
    if (got > 0 && boards.available) unawaited(boards.submit(Leaderboard.stallIncome, _store.stallIncomeTotal));
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.stall11(got));
    // 開著攤位頁跨過週一，領收入時才換週：上週的結果這時跳出來
    if (!hadResult) await _showRivalResult();
  }

  Future<void> _topUp() async {
    await widget.onTopUp!();
    if (mounted) setState(() {});
  }

  /// 幫攤位取名字（夜市街的木招牌也會換）。
  Future<void> _rename() async {
    if (await renameStall(context, _store) && mounted) setState(() {});
  }

  void _after(Duration wait, VoidCallback action) => _partyTimers.add(Timer(wait, () {
        if (mounted) action();
      }));

  /// 依序放幾發煙火；位置以攤位場景的左上角為原點。
  void _fireworks(Duration start, List<(Offset, int)> shots) {
    for (final (i, (at, intensity)) in shots.indexed) {
      _after(start + const Duration(milliseconds: 170) * i,
          () => setState(() => _bursts.add((at: at, intensity: intensity, seed: _burstSeed++))));
    }
  }

  void _scrollToTop() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> _celebrateLook(StallLook from, StallLook to) async {
    _scrollToTop();
    if (MediaQuery.of(context).disableAnimations) return;
    setState(() {
      _oldLook = from;
      _newLook = to;
    });
    _after(_party.duration! * 0.19, () {
      widget.launcher.sounds.play(Sfx.win);
      setState(() => _oldLook = null);
    });
    _fireworks(_party.duration! * 0.26, const [
      (Offset(90, 60), 9), (Offset(215, 66), 8), (Offset(300, 84), 9), //
      (Offset(40, 100), 7), (Offset(170, 40), 9), (Offset(265, 50), 7),
    ]);
    await _party.forward(from: 0).orCancel.catchError((_) {});
    if (mounted) setState(() => _newLook = null);
  }

  Future<void> _celebrateDecor(StallDecor decor, {required bool bought}) async {
    widget.launcher.sounds.play(bought ? Sfx.win : Sfx.match);
    if (MediaQuery.of(context).disableAnimations) return;
    setState(() {
      _entering = decor.slot;
      _entranceBought = bought;
    });
    if (bought) {
      _fireworks(_entrance.duration! * 0.3, const [(Offset(60, 70), 7), (Offset(230, 56), 8), (Offset(150, 44), 7)]);
    }
    // 連續換好幾件時，前一段會被取消，由最後一段收尾
    await _entrance.forward(from: 0).orCancel.then((_) {
      if (mounted) setState(() => _entering = null);
    }, onError: (_) {});
  }

  Future<void> _upgrade() async {
    final before = StallLook.of(_store.stallLevel);
    if (!await _store.upgradeStall()) {
      _toast(l10n.stall24);
      return;
    }
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    final stats = _store.stallStats;
    _toast(l10n.stall28(stats.level, stats.price));
    final look = StallLook.of(stats.level);
    if (look != before) _celebrateLook(before, look);
  }

  /// 打開裝潢視窗：先捲回最上面，視窗背後看得到攤位試擺的樣子。
  Future<void> _decorate() async {
    _scrollToTop();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: StreetColors.panel,
      barrierColor: Colors.transparent,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StallDecorSheet(
        store: _store,
        onTry: (slot, decor) => setState(() => _trying = (slot: slot, decor: decor)),
        onUsed: _celebrateDecor,
      ),
    );
    if (mounted) setState(() => _trying = null);
  }

  Future<void> _addDish() async {
    final cost = _store.stallStats.dishCost;
    if (cost == null) return;
    final candidates = _store.stallDishCandidates;
    if (candidates.isEmpty) {
      _toast(l10n.stall26);
      return;
    }
    if (_store.coins < cost) {
      _toast(l10n.stall24);
      return;
    }
    final food = await showModalBottomSheet<Food>(
      context: context,
      backgroundColor: StreetColors.panel,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.stall25,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final f in candidates)
                    InkWell(
                      key: ValueKey('dish_${f.id}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).pop(f),
                      child: Container(
                        width: 92,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Wood.plaque,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Wood.plaqueEdge, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            _foodImage(f, 48),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(f.name,
                                  maxLines: 1,
                                  style: const TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (food == null || !mounted) return;
    if (!await _store.addStallDish(food.id)) {
      _toast(l10n.stall24);
      return;
    }
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.stall27(food.name));
  }

  static Widget _foodImage(Food f, double size) => f.image != null
      ? Image.asset(f.image!, width: size, height: size, excludeFromSemantics: true)
      : SizedBox(
          width: size, height: size, child: Center(child: Text(f.emoji, style: TextStyle(fontSize: size * 0.7))));

  List<Food> get _menu {
    final ids = _store.stallMenu;
    return [for (final id in ids) ...foods.where((f) => f.id == id)];
  }

  @override
  Widget build(BuildContext context) {
    final stats = _store.stallStats;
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
                  // 名稱和改名按鈕一起佔滿剩下的寬度（名稱太長才截斷），右邊的排行榜和金幣靠右
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            _store.stallName ?? l10n.street03,
                            key: const ValueKey('stall_title'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 3,
                              shadows: outline(StreetColors.ink, width: 1.4),
                            ),
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('stall_rename'),
                          tooltip: l10n.stall34,
                          onPressed: _rename,
                          icon: const Icon(Icons.edit_rounded, color: StreetColors.gold, size: 20),
                        ),
                      ],
                    ),
                  ),
                  if (widget.launcher.leaderboards.available)
                    IconButton(
                      key: const ValueKey('stall_leaderboard'),
                      visualDensity: VisualDensity.compact,
                      tooltip: l10n.stall62,
                      onPressed: () => widget.launcher.leaderboards.show(Leaderboard.stallIncome),
                      icon: const Icon(Icons.leaderboard_rounded, color: StreetColors.gold),
                    ),
                  CoinBadge(coins: _store.coins, onTopUp: widget.onTopUp == null ? null : _topUp),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                children: [
                  _hero(stats),
                  const SizedBox(height: 10),
                  _popularity(stats),
                  const SizedBox(height: 10),
                  _income(stats),
                  const SizedBox(height: 10),
                  if (_store.rivalWeek case final week?) ...[
                    RivalCard(week: week, now: _store.now, champion: _store.rivalChampion),
                    const SizedBox(height: 10),
                  ],
                  _upgradeRow(stats),
                  const SizedBox(height: 8),
                  _dishRow(stats),
                  const SizedBox(height: 8),
                  _decorRow(),
                  const SizedBox(height: 8),
                  _stockRow(stats),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 攤位街景：生意好時客人排隊、頭上冒金幣；冷清時燈暗一半，路人走掉。
  Widget _hero(StallStats stats) {
    final menu = _menu;
    final quiet = stats.quiet;
    final soldOut = stats.stock <= 0;
    final pausedUntil = _store.stallPausedUntil;
    final customers = pausedUntil != null ? 0 : (stats.busy ? 3 : (quiet ? 0 : 2));
    final look = _oldLook ?? StallLook.of(stats.level);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        key: ValueKey(quiet ? 'stall_quiet' : (stats.busy ? 'stall_busy' : 'stall_normal')),
        height: 236,
        decoration: BoxDecoration(
          color: quiet ? const Color(0xFF1E1838) : StreetColors.panel,
          border: Border.all(color: StreetColors.panelBorder, width: 2),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(left: 0, right: 0, bottom: 0, height: 58, child: ColoredBox(color: StreetColors.ground)),
            if (_newLook != null)
              Positioned.fill(
                child: _partyPaint((t) => PartyRaysPainter(progress: t, center: const Offset(92, 120)), _party),
              ),
            Positioned(left: 0, right: 0, top: 0, child: _enter(DecorSlot.lights, _lights(quiet))),
            // 攤車
            Positioned(
              left: look == StallLook.cart ? 18 : 10,
              bottom: look == StallLook.cart ? 26 : 22,
              child: ColorFiltered(
                colorFilter: quiet
                    ? const ColorFilter.matrix([0.55, 0, 0, 0, 0, 0, 0.55, 0, 0, 0, 0, 0, 0.6, 0, 0, 0, 0, 0, 1, 0])
                    : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                // 升級換外觀時，新攤位從地面長出來
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 700),
                  layoutBuilder: (current, previous) =>
                      Stack(alignment: Alignment.bottomCenter, children: [...previous, if (current != null) current]),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity:
                        animation.drive(Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: const Interval(0, 0.6)))),
                    child: ScaleTransition(
                        scale:
                            animation.drive(Tween(begin: 0.7, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack))),
                        alignment: Alignment.bottomCenter,
                        child: child),
                  ),
                  child: _shaking(_stallArt(look), key: ValueKey(look)),
                ),
              ),
            ),
            if (soldOut)
              Positioned(
                left: 40,
                top: 46,
                child: Transform.rotate(
                  angle: -0.12,
                  child: Container(
                    key: const ValueKey('stall_sold_out'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Wood.plaque,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: StreetColors.redInk, width: 2),
                    ),
                    child: Text(l10n.stall32,
                        style: const TextStyle(color: StreetColors.redInk, fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            if (pausedUntil != null)
              Positioned(
                left: 24,
                top: soldOut ? 80 : 46,
                child: Transform.rotate(
                  angle: 0.08,
                  child: Container(
                    key: const ValueKey('stall_paused'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Wood.plaque,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: StreetColors.redInk, width: 2),
                    ),
                    child: Text(l10n.event13(_minutesUntil(pausedUntil)),
                        style: const TextStyle(color: StreetColors.redInk, fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            if (_decor(DecorSlot.ornament) case final ornament?)
              Positioned(
                left: 6,
                bottom: 10,
                child: _enter(
                  DecorSlot.ornament,
                  Image.asset(ornament.image,
                      key: const ValueKey('stall_ornament'), height: 64, excludeFromSemantics: true),
                ),
              ),
            Positioned.fill(child: LayoutBuilder(builder: (context, c) => _people(stats, c.maxWidth, customers))),
            // 上架的招牌菜
            if (menu.isNotEmpty)
              Positioned(
                right: 10,
                top: _decor(DecorSlot.lights) == null ? 38 : 48,
                child: Row(
                  children: [for (final f in menu.take(StallStats.maxDishes)) _foodImage(f, 26)],
                ),
              ),
            ..._partyLayers(look),
          ],
        ),
      ),
    );
  }

  Widget _partyPaint(CustomPainter Function(double t) painter, Animation<double> animation, {Key? key}) =>
      IgnorePointer(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) => CustomPaint(key: key, painter: painter(animation.value)),
        ),
      );

  /// 換外觀前，舊攤車左右搖晃、越搖越大。
  Widget _shaking(Widget art, {required Key key}) => AnimatedBuilder(
        key: key,
        animation: _party,
        builder: (context, child) {
          final t = _oldLook == null ? 0.0 : partyPhase(_party.value, 0, 0.19);
          return Transform.rotate(angle: sin(t * 10 * pi) * 0.045 * t, alignment: Alignment.bottomCenter, child: child);
        },
        child: art,
      );

  /// 剛換上的裝潢用登場動畫，其他照常。
  Widget _enter(DecorSlot slot, Widget child) => AnimatedBuilder(
        animation: _entrance,
        builder: (context, child) => _entering != slot
            ? child!
            : switch (slot) {
                DecorSlot.sign => DecorEntrance.swing,
                DecorSlot.lights => DecorEntrance.drape,
                DecorSlot.ornament => DecorEntrance.drop,
              }
                .apply(_entrance.value, child!),
        child: child,
      );

  /// 慶祝的圖層：煙、彩帶、煙火、星星、橫幅。
  List<Widget> _partyLayers(StallLook look) {
    final newLook = _newLook;
    final entering = _entering;
    return [
      if (newLook != null) ...[
        Positioned.fill(
            child: _partyPaint((t) => PartySmokePainter(progress: t, ground: const Offset(92, 206)), _party)),
        Positioned.fill(
          child: _partyPaint((t) => ConfettiPainter(progress: partyPhase(t, 0.24, 1)), _party,
              key: const ValueKey('stall_party')),
        ),
      ],
      if (entering != null) ...[
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, c) => _partyPaint(
                (t) => SparklePainter(
                      progress: t,
                      area: switch (entering) {
                        DecorSlot.sign => Rect.fromCenter(
                            center: Offset(92, look == StallLook.cart ? 112 : 104), width: 120, height: 44),
                        DecorSlot.lights => Rect.fromLTWH(10, 8, c.maxWidth - 20, 38),
                        DecorSlot.ornament => Rect.fromLTWH(4, c.maxHeight - 78, 56, 68),
                      },
                    ),
                _entrance,
                key: const ValueKey('decor_sparkles')),
          ),
        ),
        if (_entranceBought)
          Positioned.fill(
            child: _partyPaint((t) => ConfettiPainter(progress: partyPhase(t, 0.2, 1)), _entrance,
                key: const ValueKey('decor_confetti')),
          ),
      ],
      for (final b in _bursts)
        Positioned(
          left: b.at.dx - MatchBurst.size / 2,
          top: b.at.dy - MatchBurst.size / 2,
          child: IgnorePointer(
            child: MatchBurst(
              key: ValueKey(b.seed),
              intensity: b.intensity,
              seed: b.seed,
              onDone: () {
                if (mounted) setState(() => _bursts.remove(b));
              },
            ),
          ),
        ),
      // 橫幅放在攤位右邊、客人頭上，不擋到新攤位
      if (newLook != null)
        Positioned(
          left: 178,
          right: 6,
          top: 72,
          height: 46,
          child: IgnorePointer(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedBuilder(
                animation: _party,
                builder: (context, _) => PartyBanner(l10n.stall58(newLook.label),
                    key: const ValueKey('stall_party_banner'), progress: _party.value),
              ),
            ),
          ),
        ),
    ];
  }

  /// 場景上方的燈串：原本是彩色燈泡，換上的燈串左右各掛一段；冷清時變暗。
  Widget _lights(bool quiet) {
    final lights = _decor(DecorSlot.lights);
    if (lights == null) return BulbString(dim: quiet);
    return Opacity(
      opacity: quiet ? 0.55 : 1,
      child: Row(
        key: const ValueKey('stall_lights'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < 2; i++) Expanded(child: Image.asset(lights.image, excludeFromSemantics: true)),
        ],
      ),
    );
  }

  /// 攤位的圖加招牌：有換招牌就掛上去，沒有就把名稱寫在升級後外觀的空白木牌上。
  Widget _stallArt(StallLook look) {
    final name = _store.stallName ?? l10n.street03;
    final decor = _decor(DecorSlot.sign);
    final board = look.signOnArt;
    final art = look == StallLook.cart
        ? Image.asset(look.art, height: 150, excludeFromSemantics: true)
        : Image.asset(look.art, width: 161, excludeFromSemantics: true);
    return Stack(
      children: [
        art,
        if (decor != null || board != null)
          Positioned.fill(
            child: LayoutBuilder(builder: (context, c) {
              if (decor != null) {
                final width = look == StallLook.cart ? 88.0 : 104.0;
                final at = look.decorSignOnArt;
                return Stack(
                  children: [
                    Positioned(
                      left: c.maxWidth * at.dx - width / 2,
                      top: c.maxHeight * at.dy - width * 0.16,
                      child: _enter(
                        DecorSlot.sign,
                        StallDecorSign(decor, name, key: const ValueKey('stall_sign'), width: width),
                      ),
                    ),
                  ],
                );
              }
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  c.maxWidth * board!.left,
                  c.maxHeight * board.top,
                  c.maxWidth * (1 - board.right),
                  c.maxHeight * (1 - board.bottom),
                ),
                child: StallSignText(name),
              );
            }),
          ),
      ],
    );
  }

  /// 排隊的客人（和夜市街櫃台前排隊的是同一批人）、冷清時路過的人。
  static const _customers = ['assets/street/walker_8.png', 'assets/street/walker_6.png', 'assets/street/walker_1.png'];
  static const _passerby = 'assets/street/walker_2.png';

  /// 客人依序點菜單上的每一道；菜單未滿時，中間穿插問一道吃過但還沒上架的小吃。
  String _orderLine(List<Food> menu) {
    final wanted = menu.length < StallStats.maxDishes ? _store.stallDishCandidates : const <Food>[];
    if (wanted.isEmpty) return l10n.stall29(menu[_order % menu.length].name);
    final turn = _order ~/ 2;
    return _order.isEven
        ? l10n.stall29(menu[turn % menu.length].name)
        : l10n.stall38(wanted[turn % wanted.length].name);
  }

  Widget _people(StallStats stats, double width, int customers) {
    const personH = 100.0;
    const bottom = 14.0;
    const bubbleW = 130.0;
    final menu = _menu;

    // 圖片預設面向右邊；客人面向左邊的攤車
    Widget person(String image, double x, {required bool facingLeft, Key? key}) => Positioned(
          key: key,
          left: x - 40,
          width: 80,
          bottom: bottom,
          // 攤車換外觀時客人跳起來歡呼，每個人錯開一點
          child: AnimatedBuilder(
            animation: _party,
            builder: (context, child) {
              final t = _newLook == null ? 0.0 : partyPhase(_party.value, 0.28, 0.9);
              return Transform.translate(
                offset: Offset(0, t <= 0 || t >= 1 ? 0 : -14 * sin(t * 6 * pi + x * 0.02).abs() * sin(pi * t)),
                child: child,
              );
            },
            child: Transform.flip(
              flipX: facingLeft,
              child: Image.asset(image, height: personH, excludeFromSemantics: true),
            ),
          ),
        );
    // 泡泡對著說話的人，靠邊時往內縮，不超出場景
    Widget above(double x, Widget child, {double lift = 0}) {
      final left = (x - bubbleW / 2).clamp(0.0, max(0.0, width - bubbleW - 4)).toDouble();
      return Positioned(
        left: left,
        width: bubbleW,
        bottom: bottom + personH + 3 + lift,
        child: Align(
          alignment: Alignment(((x - left) / bubbleW * 2 - 1).clamp(-1.0, 1.0), 1),
          heightFactor: 1,
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      );
    }

    // 冷清或暫停營業（沒有客人）：只有一個路人經過
    if (stats.quiet || customers <= 0) {
      final x = width - 62;
      final line = stats.quiet ? (stats.stock <= 0 ? l10n.stall30 : l10n.stall31) : l10n.event16;
      return Stack(children: [
        person(_passerby, x, facingLeft: false, key: const ValueKey('stall_passerby')),
        above(x, SpeechBubble(line)),
      ]);
    }
    final step = min(58.0, (width - 34 - 206) / 2);
    double x(int i) => 206 + i * step;
    final speaker = _order % customers;
    return Stack(children: [
      for (var i = customers - 1; i >= 0; i--)
        person(_customers[i], x(i), facingLeft: true, key: ValueKey('stall_customer_$i')),
      // 生意好：旁邊的客人剛付完錢
      if (stats.busy && _newLook == null)
        above(x((speaker + 1) % customers),
            const CoinText('+🪙', style: TextStyle(color: StreetColors.gold, fontSize: 14)),
            lift: 22),
      // 慶祝時先不點餐，讓位給橫幅
      if (menu.isNotEmpty && _newLook == null) above(x(speaker), SpeechBubble(_orderLine(menu))),
    ]);
  }

  Widget _card({required Widget child, Key? key}) => Container(
        key: key,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: StreetColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: StreetColors.panelBorder, width: 2),
        ),
        child: child,
      );

  Widget _popularity(StallStats stats) {
    final p = stats.popularity;
    final label = stats.busy ? l10n.stall03 : (stats.quiet ? l10n.stall05 : l10n.stall04);
    final color = stats.busy ? const Color(0xFFF26A3A) : (stats.quiet ? StreetColors.shutter : StreetColors.gold);
    return _card(
      child: Row(
        children: [
          Text(l10n.stall02, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(width: 8),
          Text(label,
              key: const ValueKey('stall_mood'),
              style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: p / 100,
                minHeight: 12,
                color: color,
                backgroundColor: const Color(0xFF241D47),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('$p%', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  /// 到 [until] 還剩幾分鐘（無條件進位）。
  int _minutesUntil(DateTime until) => (until.difference(_store.now).inSeconds / 60).ceil();

  Widget _income(StallStats stats) {
    final pending = _store.stallPendingPreview;
    final minutes = min(StallStats.maxHours * 60, _store.stallPendingMinutes.round());
    const sub = TextStyle(color: StreetColors.mist, fontSize: 12.5, fontWeight: FontWeight.w700);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l10n.stall06,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
              const Spacer(),
              CoinText(
                '${CoinText.marker} $pending',
                key: const ValueKey('stall_pending'),
                style: const TextStyle(color: StreetColors.gold, fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(l10n.stall07(minutes ~/ 60, minutes % 60, StallStats.maxHours), style: sub),
          CoinText(l10n.stall08(stats.incomePerHour), style: sub),
          if (_store.stallBoostUntil case final until?)
            Text(l10n.event14(_minutesUntil(until)),
                key: const ValueKey('stall_boost'),
                style: const TextStyle(color: StreetColors.gold, fontSize: 12.5, fontWeight: FontWeight.w800)),
          if (_store.stallPausedUntil case final until?)
            Text(l10n.event13(_minutesUntil(until)),
                style: const TextStyle(color: Color(0xFFFF9A8A), fontSize: 12.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _button(
                  key: 'stall_collect_ad',
                  label: '▶ ${l10n.stall09}',
                  color: StreetColors.gold,
                  edge: StreetColors.goldEdge,
                  textColor: StreetColors.goldInk,
                  onTap: pending > 0 && !_busy ? () => _collect(doubled: true) : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _button(
                  key: 'stall_collect',
                  label: l10n.stall10,
                  color: StreetColors.green,
                  edge: StreetColors.greenInk,
                  onTap: pending > 0 && !_busy ? () => _collect(doubled: false) : null,
                ),
              ),
            ],
          ),
          if (pending == 0) ...[
            const SizedBox(height: 6),
            Text(l10n.stall33, style: sub),
          ],
        ],
      ),
    );
  }

  Widget _row({
    required String key,
    required Widget icon,
    required String title,
    required String subtitle,
    required String action,
    required VoidCallback? onTap,
    Color color = StreetColors.green,
    Color edge = StreetColors.greenInk,
  }) =>
      _card(
        child: Row(
          children: [
            SizedBox(width: 44, height: 44, child: Center(child: icon)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  CoinText(subtitle,
                      style: const TextStyle(color: StreetColors.mist, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 104,
              child: _button(key: key, label: action, color: color, edge: edge, onTap: onTap, height: 40, fontSize: 14),
            ),
          ],
        ),
      );

  Widget _upgradeRow(StallStats stats) {
    final cost = stats.upgradeCost;
    return _row(
      key: 'stall_upgrade',
      icon: Image.asset(StallLook.of(stats.level).art, width: 44, height: 44, excludeFromSemantics: true),
      title: l10n.stall13(stats.level),
      subtitle: l10n.stall14(stats.price, stats.maxStock),
      action: cost == null ? l10n.stall16 : l10n.stall15(cost),
      onTap: cost == null ? null : _upgrade,
      color: const Color(0xFFF26A3A),
      edge: StreetColors.redInk,
    );
  }

  Widget _dishRow(StallStats stats) {
    final cost = stats.dishCost;
    final menu = _menu;
    return _row(
      key: 'stall_add_dish',
      icon: menu.isEmpty ? const Text('🍽️', style: TextStyle(fontSize: 28)) : _foodImage(menu.last, 40),
      title: l10n.stall17(stats.dishes, StallStats.maxDishes),
      subtitle: l10n.stall18,
      action: cost == null ? l10n.stall20 : l10n.stall19(cost),
      onTap: cost == null ? null : _addDish,
    );
  }

  Widget _decorRow() => _row(
        key: 'stall_decor',
        icon: Image.asset(StallDecor.luckyCat.image, width: 40, height: 40, excludeFromSemantics: true),
        title: l10n.stall39,
        subtitle: l10n.stall40,
        action: l10n.stall41,
        color: StreetColors.gold,
        edge: StreetColors.goldEdge,
        onTap: _decorate,
      );

  Widget _stockRow(StallStats stats) => _row(
        key: 'stall_restock',
        icon: const Text('🧺', style: TextStyle(fontSize: 28)),
        title: l10n.stall21(stats.stock, stats.maxStock),
        subtitle: l10n.stall22(StallStats.restockPerGame),
        action: l10n.stall23,
        color: const Color(0xFF3F8FD6),
        edge: const Color(0xFF1E4F86),
        // 回傳 true：回到夜市街時走到翻牌攤
        onTap: () => Navigator.of(context).pop(true),
      );

  Widget _button({
    required String key,
    required String label,
    required Color color,
    required Color edge,
    required VoidCallback? onTap,
    Color textColor = Colors.white,
    double height = 44,
    double fontSize = 15,
  }) {
    return StreetButton(
      key: ValueKey(key),
      label: label,
      color: color,
      edge: edge,
      onTap: onTap,
      textColor: textColor,
      height: height,
      fontSize: fontSize,
    );
  }
}

/// 跳出取名視窗；有按「好」存下來就回傳 true。我的攤位畫面和夜市街共用。
Future<bool> renameStall(BuildContext context, ProgressStore store) async {
  final name = await showDialog<String>(
    context: context,
    builder: (context) => _RenameDialog(initial: store.stallName ?? ''),
  );
  if (name == null) return false;
  await store.setStallName(name);
  return true;
}

/// 幫攤位取名字的視窗。輸入框的控制器跟著視窗一起釋放（關閉動畫播完才釋放）。
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});
  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(l10n.stall34),
        content: TextField(
          key: const ValueKey('stall_name_field'),
          controller: _controller,
          autofocus: true,
          maxLength: ProgressStore.stallNameMaxLength,
          decoration: InputDecoration(hintText: l10n.street03, helperText: l10n.stall35, helperMaxLines: 2),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.stall36)),
          FilledButton(
            key: const ValueKey('stall_name_save'),
            onPressed: () => Navigator.of(context).pop(_controller.text),
            child: Text(l10n.stall37),
          ),
        ],
      );
}
