import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/goldfish_game.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/haptics.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/game_widgets.dart';
import '../widgets/goldfish_art.dart';
import '../widgets/night_scaffold.dart';
import 'game_launcher.dart';

/// 撈金魚：按住水面放下紙網，拖著靠近金魚，放開撈起來。一局三支紙網、最多 60 秒。
class GoldfishScreen extends StatefulWidget {
  const GoldfishScreen({super.key, required this.launcher});

  final GameLauncher launcher;

  /// 每玩幾局播一次插頁廣告（跟翻牌一樣）。
  static const interstitialEvery = 3;

  /// 紙網畫在手指上方這麼多，才不會被手指擋住。
  static const fingerOffset = 56.0;

  @override
  State<GoldfishScreen> createState() => GoldfishScreenState();
}

class _Flying {
  _Flying(this.fish, this.from, this.size, this.delay);
  final Goldfish fish;
  final Offset from;
  final double size;
  final double delay;
  double age = 0;
}

class _Pop {
  _Pop(this.id, this.text, this.at, {this.bad = false});
  final int id;
  final String text;
  final Offset at;
  final bool bad;
}

@visibleForTesting
class GoldfishScreenState extends State<GoldfishScreen> with SingleTickerProviderStateMixin {
  late GoldfishGame game = _newGame();
  late final Ticker _ticker = createTicker(_onTick);
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;
  double _time = 0;

  LiftedNet? _lifted;
  final List<Ripple> _ripples = [];
  final List<_Flying> _flying = [];
  final List<_Pop> _pops = [];
  int _popId = 0;
  int? _pointer;

  /// 已經飛進碗裡的金魚。
  final List<FishKind> _bowl = [];
  bool _closing = false;
  Timer? _endTimer;

  /// 水盆的大小（像素），排版時更新。
  Size _pool = const Size(300, 400);

  static const _barHeight = 96.0;
  static const _rim = 9.0;
  static const _flySeconds = 0.65;

  SoundService get _sounds => widget.launcher.sounds;

  GoldfishGame _newGame() => GoldfishGame(random: widget.launcher.random ?? Random(), height: _pool.height / _scale);

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _endTimer?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  double get _scale => _pool.width / GoldfishGame.width;

  void _onTick(Duration now) {
    // 切到背景再回來時不要一次跳很久
    final dt = min(0.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (dt <= 0) return;
    _time += dt;
    final before = game.net;
    final seconds = game.timeLeft.ceil();
    if (game.tick(dt)) {
      _tore(before!);
      setState(() {});
    }
    final left = game.timeLeft.ceil();
    if (left != seconds) {
      setState(() {});
      // 最後幾秒像時鐘一樣滴、答
      if (left > 0 && left <= hurrySeconds) _sounds.play(left.isOdd ? Sfx.hurry : Sfx.hurryTock);
    }
    final up = _lifted;
    if (up != null) {
      final age = up.age + dt;
      _lifted = age > 0.45 ? null : (at: up.at, paper: up.paper, torn: up.torn, age: age);
    }
    for (var i = _ripples.length - 1; i >= 0; i--) {
      final r = _ripples[i];
      r.age + dt > 0.7 ? _ripples.removeAt(i) : _ripples[i] = (at: r.at, age: r.age + dt);
    }
    for (var i = _flying.length - 1; i >= 0; i--) {
      final f = _flying[i]..age += dt;
      if (f.age - f.delay >= _flySeconds) {
        _flying.removeAt(i);
        setState(() => _bowl.add(f.fish.kind));
      }
    }
    if (game.isEnded && !_closing) _finish();
    _frame.value++;
  }

  // ---------- 操作 ----------

  Point<double> _toPool(Offset local) {
    final p = local - const Offset(_rim, _rim + GoldfishScreen.fingerOffset);
    return Point(p.dx / _scale, p.dy / _scale);
  }

  void _down(PointerDownEvent e) {
    if (_pointer != null || game.isEnded) return;
    _pointer = e.pointer;
    game.dip(_toPool(e.localPosition));
    final n = game.net;
    if (n == null) return;
    _ripples.add((at: n, age: 0));
    _sounds.play(Sfx.flip);
    setState(() {});
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer == _pointer) game.moveTo(_toPool(e.localPosition));
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    final n = game.net;
    if (n == null) return; // 在水裡就破了
    final paper = game.paper;
    final result = game.lift();
    final at = _poolPoint(n);
    _ripples.add((at: n, age: 0));
    if (result.tore) {
      _tore(n);
    } else {
      _lifted = (at: n, paper: paper, torn: false, age: 0);
    }
    if (result.caught.isNotEmpty) {
      for (final (i, f) in result.caught.indexed) {
        _flying.add(_Flying(f, _poolPoint(f.at), f.kind.size * _scale, i * 0.09));
      }
      final gold = result.caught.any((f) => f.kind == FishKind.gold);
      _sounds.play(gold ? Sfx.win : (result.caught.length > 1 ? Sfx.combo : Sfx.match));
      vibrateOnMatch(widget.launcher.store, strong: gold || result.caught.length > 1);
      _pop(
        result.caught.length > 1
            ? l10n.fish05(result.caught.length, result.coins)
            : l10n.fish06(fishName(result.caught.single.kind), result.coins),
        at - const Offset(0, 40),
      );
    }
    setState(() {});
  }

  Offset _poolPoint(Point<double> p) => Offset(p.x * _scale + _rim, p.y * _scale + _rim);

  void _tore(Point<double> at) {
    _lifted = (at: at, paper: 0, torn: true, age: 0);
    _sounds.play(Sfx.miss);
    _pop(game.netsLeft > 0 ? l10n.fish07(game.netsLeft) : l10n.fish08, _poolPoint(at) + const Offset(0, 6), bad: true);
  }

  void _pop(String text, Offset at, {bool bad = false}) {
    // 靠邊時往中間移，字才不會被切掉
    final x = at.dx.clamp(90.0, max(90.0, _pool.width + _rim * 2 - 90)).toDouble();
    _pops.add(_Pop(_popId++, text, Offset(x, max(24, at.dy)), bad: bad));
  }

  // ---------- 結束 ----------

  void _finish() {
    _closing = true;
    _pointer = null;
    // 等最後一隻飛進碗裡
    _endTimer = Timer(const Duration(milliseconds: 1000), _settle);
  }

  void _onBack() {
    if (_closing) return;
    // 還沒撈到東西就直接離開；撈到了先結算，不會白撈
    if (game.caught.isEmpty) {
      Navigator.of(context).pop();
    } else {
      setState(game.finish);
    }
  }

  Future<T> _duringAd<T>(Future<T> Function() show) async {
    _sounds.pauseMusic();
    try {
      return await show();
    } finally {
      _sounds.resumeMusic();
    }
  }

  /// 每種撈到幾隻，兩種一行。
  String _kinds() {
    final parts = [
      for (final k in FishKind.values)
        if (game.caught.any((f) => f.kind == k)) l10n.fish11(fishName(k), game.caught.where((f) => f.kind == k).length),
    ];
    return [for (var i = 0; i < parts.length; i += 2) parts.skip(i).take(2).join('、')].join('\n');
  }

  Future<void> _settle() async {
    if (!mounted) return;
    final store = widget.launcher.store;
    final count = game.caught.length;
    final coins = game.coins;
    final best = store.fishBest;
    final isBest = await store.recordFishRound(count);
    if (!mounted) return;
    _sounds.play(count > 0 ? Sfx.win : Sfx.lose);
    final choice = await showDialog<ResultChoice>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ResultDialog(
        title: count > 0 ? l10n.fish09 : l10n.fish10,
        emphasisLine: count > 0 ? 1 : null,
        lines: [
          if (count > 0) ...[
            _kinds(),
            l10n.fish12(count, coins),
          ] else
            l10n.fish13,
          if (isBest && best > 0) l10n.fish14 else if (best > 0) l10n.fish15(best),
        ],
        adLabel: coins > 0 ? l10n.game32 : null,
        primaryLabel: coins > 0 ? l10n.fish16(coins) : l10n.fish17,
        primaryAsLink: true,
        leaveLabel: l10n.fish18,
        // 右上角 X 一樣會拿到金幣，不用確認
        closeConfirm: ResultDialog.closeWithoutAsking,
      ),
    );
    if (!mounted) return;

    final doubled = choice == ResultChoice.watchAd && await _duringAd(widget.launcher.ads.showRewarded);
    if (coins > 0) {
      final got = doubled ? coins * 2 : coins;
      await store.addCoins(got, source: CoinSource.goldfish, ad: doubled);
      if (!mounted) return;
      _sounds.play(Sfx.coin);
      if (doubled) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: CoinText(l10n.game36(got)), duration: const Duration(seconds: 2)));
      }
    }
    if (store.fishRounds % GoldfishScreen.interstitialEvery == 0 &&
        choice != ResultChoice.watchAd &&
        !store.adsRemoved) {
      await _duringAd(widget.launcher.ads.showInterstitial);
    }
    if (!mounted) return;
    if (choice == ResultChoice.leave) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      game = _newGame();
      _bowl.clear();
      _flying.clear();
      _pops.clear();
      _ripples.clear();
      _lifted = null;
      _closing = false;
    });
  }

  // ---------- 畫面 ----------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: NightScaffold(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _topBar(),
              const SizedBox(height: 6),
              _timeBar(),
              const SizedBox(height: 10),
              Expanded(child: LayoutBuilder(builder: (context, c) => _playArea(c.biggest))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() => Row(
        children: [
          IconButton(
            key: const ValueKey('back'),
            tooltip: l10n.fish18,
            onPressed: _onBack,
            color: NightColors.paper,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Expanded(
            child: Text(
              l10n.street05,
              style: const TextStyle(
                  color: NightColors.paper, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: NightColors.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: NightColors.cardBorder, width: 2),
            ),
            child: CoinText(
              '🪙 ${game.coins}',
              key: const ValueKey('fish_coins'),
              style: const TextStyle(color: NightColors.glow, fontSize: 20, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      );

  Widget _timeBar() {
    final left = game.timeLeft;
    final hurry = left <= 10;
    return Row(
      children: [
        Icon(Icons.timer_rounded, size: 20, color: hurry ? NightColors.lantern : NightColors.mist),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: AnimatedBuilder(
              animation: _frame,
              builder: (context, _) => LinearProgressIndicator(
                value: game.timeLeft / GoldfishGame.roundSeconds,
                minHeight: 10,
                backgroundColor: NightColors.stall,
                color: hurry ? NightColors.lantern : NightColors.glow,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text(
            '${left.ceil()}',
            key: const ValueKey('fish_time'),
            textAlign: TextAlign.end,
            style: TextStyle(
                color: hurry ? NightColors.lantern : NightColors.paper, fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _playArea(Size area) {
    final poolHeight = area.height - _barHeight;
    _pool = Size(area.width - _rim * 2, poolHeight - _rim * 2);
    game.resize(_pool.height / _scale);
    final bowl = Offset(area.width - 48, poolHeight + 52);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 整塊都能操作：紙網在手指上方，要撈盆底的魚手指會移到水盆外
        Positioned.fill(
          child: Listener(
            key: const ValueKey('fish_pool'),
            behavior: HitTestBehavior.opaque,
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _up,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: poolHeight,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.all(_rim),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF8CCBEF), Color(0xFF4F97CC)],
                ),
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: const Color(0xFF1D4E80), width: 2.5),
                boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 10, offset: Offset(0, 6))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: PoolPainter(
                    game: game,
                    time: () => _time,
                    lifted: () => _lifted,
                    ripples: () => _ripples,
                    repaint: _frame,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (!game.started)
          Positioned(left: 24, right: 24, top: poolHeight * 0.5 - 74, child: IgnorePointer(child: _hint())),
        Positioned(left: 0, right: 0, bottom: 0, height: _barHeight - 8, child: IgnorePointer(child: _bottomBar())),
        for (final p in _pops)
          Positioned(
            key: ValueKey('pop_${p.id}'),
            left: p.at.dx - 90,
            top: p.at.dy - 20,
            width: 180,
            child: IgnorePointer(child: _popText(p)),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: FlyingFishPainter(
                () => [
                  for (final f in _flying)
                    (
                      kind: f.fish.kind,
                      from: f.from,
                      to: bowl,
                      t: ((f.age - f.delay) / _flySeconds).clamp(0.0, 1.0),
                      size: f.size,
                      seed: f.fish.id,
                    ),
                ],
                repaint: _frame,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 還沒開始時的操作說明；第一次放下紙網就收起來、開始倒數。
  Widget _hint() => Container(
        key: const ValueKey('fish_hint'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: NightColors.paper.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: NightColors.glow, width: 2.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, line) in [l10n.fish01, l10n.fish02, l10n.fish03].indexed)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
                child: Text(
                  line,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: i == 0 ? const Color(0xFFC0392B) : NightColors.ink,
                      fontSize: i == 0 ? 18 : 15,
                      fontWeight: i == 0 ? FontWeight.w900 : FontWeight.w700),
                ),
              ),
          ],
        ),
      );

  Widget _popText(_Pop p) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1100),
        onEnd: () {
          if (mounted) setState(() => _pops.remove(p));
        },
        builder: (context, t, child) => Opacity(
          opacity: t < 0.7 ? 1 : (1 - t) / 0.3,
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
      );

  Widget _bottomBar() {
    final used = GoldfishGame.netCount - game.netsLeft;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      decoration: BoxDecoration(
        color: NightColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: NightColors.cardBorder, width: 2),
      ),
      child: Row(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _frame,
              builder: (context, _) => Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < GoldfishGame.netCount; i++)
                        NetIcon(torn: i < used, paper: i == used ? game.paper : 1, size: 32),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(l10n.fish04,
                          style: const TextStyle(color: NightColors.mist, fontSize: 13, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            key: const ValueKey('fish_paper'),
                            value: game.paper.clamp(0, 1),
                            minHeight: 9,
                            backgroundColor: NightColors.stall,
                            color: game.paper > 0.6
                                ? NightColors.jade
                                : (game.paper > 0.3 ? NightColors.glow : NightColors.lantern),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${_bowl.length}',
            key: const ValueKey('fish_count'),
            style: const TextStyle(color: NightColors.paper, fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(width: 6),
          // 每進一隻碗就彈一下
          TweenAnimationBuilder<double>(
            key: ValueKey('bowl_${_bowl.length}'),
            tween: Tween(begin: _bowl.isEmpty ? 1 : 1.18, end: 1),
            duration: const Duration(milliseconds: 250),
            builder: (context, s, child) => Transform.scale(scale: s, child: child),
            child: CustomPaint(size: const Size(70, 70), painter: BowlPainter([..._bowl])),
          ),
        ],
      ),
    );
  }
}

String fishName(FishKind kind) => switch (kind) {
      FishKind.red => l10n.fish19,
      FishKind.calico => l10n.fish20,
      FishKind.black => l10n.fish21,
      FishKind.gold => l10n.fish22,
    };
