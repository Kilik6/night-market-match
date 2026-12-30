import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/balloon_game.dart';
import '../game/balloon_shop.dart';
import '../game/game_booth.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/haptics.dart';
import '../services/sound_service.dart';
import '../theme.dart';
import '../widgets/booth_art.dart';
import '../widgets/coin.dart';
import '../widgets/night_scaffold.dart';
import 'booth_round.dart';
import 'game_launcher.dart';

/// 射氣球：點牆上的氣球射飛鏢。一局 10 支飛鏢、30 秒（第一支射出去才開始倒數）。
class BalloonScreen extends StatefulWidget {
  const BalloonScreen({super.key, required this.launcher});

  final GameLauncher launcher;

  @override
  State<BalloonScreen> createState() => BalloonScreenState();
}

/// 射破的氣球炸開（畫碎片用）。
typedef _Burst = ({Point<double> at, BalloonKind kind, double age});

@visibleForTesting
class BalloonScreenState extends State<BalloonScreen> with SingleTickerProviderStateMixin {
  late BalloonGame game = _newGame();
  late final Ticker _ticker = createTicker(_onTick);
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;

  final List<_Burst> _bursts = [];

  /// 射空的飛鏢插在牆上（慢慢淡掉）。
  final List<({Point<double> at, double age})> _stuck = [];
  final List<BoothPop> _pops = [];
  int _popId = 0;
  bool _closing = false;

  /// 牆在畫面上的位置和比例（排版時更新）。
  Offset _origin = Offset.zero;
  double _scale = 3;

  SoundService get _sounds => widget.launcher.sounds;

  BalloonGame _newGame() {
    final store = widget.launcher.store;
    return BalloonGame(
      random: widget.launcher.random ?? Random(),
      bonusDarts: store.balloonGearLevel(BalloonGear.dartBag),
      flightScale: BalloonGear.flightScale(store.balloonGearLevel(BalloonGear.lightDart)),
    );
  }

  /// 開局前選好的道具（可以兩種一起用），射出第一支飛鏢時用掉。
  final Set<BalloonItem> _picked = {};

  /// 這局看過廣告領道具了（一局一次）。
  bool _adItemUsed = false;

  DartSkin get _skin => dartSkinById(widget.launcher.store.equippedDartSkin);

  /// 點道具：有就選上（再點一次取消），沒有就看廣告領一個（一局一次）。
  Future<void> _tapItem(BalloonItem item) async {
    if (game.started) return;
    final store = widget.launcher.store;
    if (store.balloonItemCount(item) > 0) {
      _sounds.play(Sfx.flip);
      setState(() => _picked.contains(item) ? _picked.remove(item) : _picked.add(item));
      return;
    }
    if (_adItemUsed) return;
    final earned = await boothDuringAd(widget.launcher, widget.launcher.ads.showRewarded);
    if (!mounted) return;
    if (!earned) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.shop14), duration: const Duration(seconds: 2)));
      return;
    }
    await store.addBalloonItem(item);
    if (!mounted) return;
    _sounds.play(Sfx.coin);
    setState(() {
      _adItemUsed = true;
      _picked.add(item);
    });
  }

  /// 道具按鈕：有幾個、選上了沒有；沒有就顯示「看廣告領」（這局領過就變灰）。
  Widget _itemChip(BalloonItem item) {
    final count = widget.launcher.store.balloonItemCount(item);
    final picked = _picked.contains(item);
    final canAd = count == 0 && !_adItemUsed;
    return Material(
      color: picked ? NightColors.glow : const Color(0xFFF3E2C4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: picked ? const Color(0xFFA2580A) : const Color(0xFFD9B98A), width: picked ? 2.5 : 1.5),
      ),
      child: InkWell(
        key: ValueKey('balloon_item_${item.name}'),
        borderRadius: BorderRadius.circular(12),
        onTap: count > 0 || canAd ? () => _tapItem(item) : null,
        child: Opacity(
          opacity: count > 0 || canAd ? 1 : 0.45,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text('${item.emoji} ${item.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: NightColors.ink, fontSize: 14, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(width: 6),
                Text(
                  picked ? '✓ ×$count' : (count > 0 ? '×$count' : '▶ ${l10n.fish27}'),
                  key: ValueKey('balloon_item_${item.name}_count'),
                  style: const TextStyle(color: Color(0xFF8A4F22), fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 射出第一支飛鏢時用掉選好的道具。
  void _useItems() {
    final store = widget.launcher.store;
    final use = [
      for (final it in _picked)
        if (store.balloonItemCount(it) > 0) it
    ];
    _picked.clear();
    if (use.isEmpty) return;
    for (final it in use) {
      unawaited(store.consumeBalloonItem(it));
    }
    game.useItems(
      extraDarts: use.contains(BalloonItem.extraDarts) ? BalloonItem.extraDartsCount : 0,
      scope: use.contains(BalloonItem.scope),
    );
    var y = BalloonGame.height - 14;
    for (final it in use) {
      _pop(
          it == BalloonItem.extraDarts
              ? l10n.balloonItemDartsUsed(BalloonItem.extraDartsCount)
              : l10n.balloonItemScopeUsed,
          Point(BalloonGame.width / 2, y));
      y -= 12;
    }
  }

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _onTick(Duration now) {
    final dt = min(0.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (dt <= 0) return;
    final seconds = game.timeLeft.ceil();
    for (final hit in game.tick(dt)) {
      _landed(hit);
    }
    if (game.timeLeft.ceil() != seconds) {
      final left = game.timeLeft.ceil();
      if (left > 0 && left <= hurrySeconds) _sounds.play(left.isOdd ? Sfx.hurry : Sfx.hurryTock);
      setState(() {});
    }
    for (var i = _bursts.length - 1; i >= 0; i--) {
      final b = _bursts[i];
      b.age + dt > 0.5 ? _bursts.removeAt(i) : _bursts[i] = (at: b.at, kind: b.kind, age: b.age + dt);
    }
    for (var i = _stuck.length - 1; i >= 0; i--) {
      final s = _stuck[i];
      s.age + dt > 1.6 ? _stuck.removeAt(i) : _stuck[i] = (at: s.at, age: s.age + dt);
    }
    if (game.isEnded && !_closing) _finish();
    _frame.value++;
  }

  Offset _toScreen(Point<double> p) => _origin + Offset(p.x * _scale, p.y * _scale);

  /// 開局前的說明卡還開著：第一下點擊只關掉說明，不射飛鏢、不開始計時。
  bool _hintOpen = true;

  void _tap(TapDownDetails d) {
    if (_closing || game.isEnded) return;
    if (_hintOpen) {
      setState(() => _hintOpen = false);
      return;
    }
    final p = (d.localPosition - _origin) / _scale;
    final starting = !game.started;
    if (starting && game.dartsLeft > 0) _useItems();
    if (!game.throwAt(Point(p.dx, p.dy))) return;
    if (starting) Economy.levelStart(GameBooth.balloons.name);
    _sounds.play(Sfx.flip);
    setState(() {});
  }

  /// 上次提示「加速！」時的速度倍數。
  double _speedShown = 1;

  void _landed(DartHit hit) {
    final b = hit.balloon;
    if (b == null) {
      _stuck.add((at: hit.at, age: 0));
      _sounds.play(Sfx.miss);
      _pop(l10n.balloonMiss, hit.at, bad: true);
      setState(() {});
      return;
    }
    final kind = hit.kind ?? b.kind;
    if (hit.cracked) {
      // 大氣球只射裂
      _sounds.play(Sfx.match);
      vibrateOnMatch(widget.launcher.store, strong: false);
      _pop(l10n.balloonCrack, hit.at);
      setState(() {});
      return;
    }
    _bursts.add((at: hit.at, kind: kind, age: 0));
    for (final n in hit.chain) {
      _bursts.add((at: game.centerOf(n), kind: n.kind, age: 0));
    }
    if (b.kind == BalloonKind.bomb || b.kind == BalloonKind.ink) {
      _sounds.play(Sfx.lose);
      vibrateOnMatch(widget.launcher.store, strong: true);
      final text = b.kind == BalloonKind.ink
          ? l10n.balloonInk
          : hit.coins < 0
              ? l10n.balloonBomb(-hit.coins)
              : l10n.balloonBombNoCoins;
      _pop(text, hit.at, bad: true);
      setState(() {});
      return;
    }
    if (game.speedUp > _speedShown) {
      _speedShown = game.speedUp;
      _pop(l10n.balloonFaster, Point(BalloonGame.width / 2, BalloonGame.height - 8));
    }
    final big = kind == BalloonKind.gold || b.kind.rare || game.combo >= 3;
    _sounds.play(big ? Sfx.combo : Sfx.match);
    vibrateOnMatch(widget.launcher.store, strong: big);
    _pop(game.combo >= 3 ? l10n.balloonCombo(game.combo, hit.coins) : l10n.balloonHit(hit.coins), hit.at);
    final below = Point(hit.at.x, hit.at.y + 12);
    final effect = switch (b.kind) {
      BalloonKind.freeze => l10n.balloonFrozen(BalloonGame.freezeSeconds.round()),
      BalloonKind.firework => l10n.balloonFirework,
      BalloonKind.double2 => l10n.balloonDouble(BalloonGame.doubleDarts),
      BalloonKind.magnet => l10n.balloonMagnet,
      _ => null,
    };
    if (effect != null) _pop(effect, below);
    if (hit.extraDart) _pop(l10n.balloonExtraDart, Point(hit.at.x, hit.at.y + (effect == null ? 12 : 24)));
    setState(() {});
  }

  void _pop(String text, Point<double> at, {bool bad = false}) {
    final s = _toScreen(at);
    final x = s.dx.clamp(90.0, max(90.0, context.size!.width - 90)).toDouble();
    _pops.add(BoothPop(_popId++, text, Offset(x, max(24, s.dy - 20)), bad: bad));
  }

  void _onBack() {
    if (_closing) return;
    if (game.hits == 0) {
      _closing = true;
      if (game.started) Economy.levelEnd(GameBooth.balloons.name, success: false, score: 0, quit: true);
      if (!boothLeaveEarly(context, widget.launcher, GameBooth.balloons, started: game.started)) {
        Navigator.of(context).pop();
      }
    } else {
      setState(game.finish);
    }
  }

  Future<void> _finish() async {
    _closing = true;
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    final hits = game.hits;
    final again = await settleBoothRound(
      context,
      widget.launcher,
      booth: GameBooth.balloons,
      coins: game.coins,
      title: hits > 0 ? l10n.balloonDone : l10n.balloonNone,
      lines: [if (hits > 0) l10n.balloonSummary(hits, game.coins) else l10n.balloonNoneTip],
      againLabel: l10n.balloonAgain(game.coins),
      againPlain: l10n.balloonAgainPlain,
      decor: const [
        BalloonSticker(BalloonKind.red, size: 70, turns: -0.05),
        BalloonSticker(BalloonKind.gold, size: 74, turns: 0.04),
        BalloonSticker(BalloonKind.blue, size: 70, turns: -0.02),
      ],
    );
    if (!again || !mounted) return;
    setState(() {
      game = _newGame();
      _hintOpen = true;
      _picked.clear();
      _adItemUsed = false;
      _speedShown = 1;
      _bursts.clear();
      _stuck.clear();
      _pops.clear();
      _closing = false;
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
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
                BoothTopBar(title: l10n.street06, coins: game.coins, onBack: _onBack),
                const SizedBox(height: 6),
                _timeBar(),
                const SizedBox(height: 10),
                Expanded(child: LayoutBuilder(builder: (context, c) => _playArea(c.biggest))),
                const SizedBox(height: 8),
                BoothBottomBar(
                  label: l10n.balloonDarts,
                  value: '${game.dartsLeft}',
                  left: AnimatedBuilder(
                    animation: _frame,
                    builder: (context, _) => Wrap(
                      spacing: 2,
                      children: [
                        for (var i = 0; i < max(BalloonGame.dartsPerRound + game.bonusDarts, game.dartsLeft); i++)
                          Opacity(
                            opacity: i < game.dartsLeft ? 1 : 0.22,
                            child: CustomPaint(size: const Size(12, 40), painter: DartIconPainter(skin: _skin)),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _timeBar() {
    final left = game.timeLeft;
    final hurry = game.started && left <= 10;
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
                value: game.timeLeft / BalloonGame.roundSeconds,
                minHeight: 10,
                backgroundColor: NightColors.stall,
                color: hurry ? NightColors.lantern : NightColors.glow,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 34,
          child: Text('${left.ceil()}',
              key: const ValueKey('balloon_time'),
              textAlign: TextAlign.end,
              style: TextStyle(
                  color: hurry ? NightColors.lantern : NightColors.paper, fontSize: 17, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }

  Widget _playArea(Size area) {
    _scale = min(area.width / BalloonGame.width, area.height / BalloonGame.height);
    final board = Size(BalloonGame.width * _scale, BalloonGame.height * _scale);
    _origin = Offset((area.width - board.width) / 2, (area.height - board.height) / 2);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const ValueKey('balloon_wall'),
            behavior: HitTestBehavior.opaque,
            onTapDown: _tap,
            child: CustomPaint(
              painter: _BalloonWallPainter(
                game: () => game,
                origin: () => _origin,
                scale: () => _scale,
                bursts: () => _bursts,
                stuck: () => _stuck,
                skin: _skin,
                repaint: _frame,
              ),
            ),
          ),
        ),
        // 開局前：道具（有就選、沒有看廣告領）。放在牆上面的空位，才不會被說明卡蓋住；小螢幕沒空位就放牆最下面
        if (!game.started)
          Positioned(
            left: _origin.dx + 8,
            width: board.width - 16,
            top: _origin.dy >= 48 ? _origin.dy - 46 : _origin.dy + board.height - 44,
            child: Row(
              children: [
                for (final (i, item) in BalloonItem.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _itemChip(item)),
                ],
              ],
            ),
          ),
        // 冰凍、×2、磁鐵的狀態（牆最下面）
        Positioned(
          left: _origin.dx,
          width: board.width,
          top: _origin.dy + board.height - 30,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _frame,
              builder: (context, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (game.frozen > 0) _status('❄️ ${game.frozen.toStringAsFixed(1)}', const Color(0xFF2B87B5)),
                  if (game.doubleLeft > 0) _status(l10n.balloonDoubleLeft(game.doubleLeft), const Color(0xFFB0309B)),
                  if (game.magnetReady)
                    _status('🧲 ${l10n.balloonLegendMagnet.replaceAll('\n', '')}', const Color(0xFFB03A2E)),
                ],
              ),
            ),
          ),
        ),
        if (!game.started && _hintOpen)
          Positioned(
            left: 12,
            right: 12,
            top: _origin.dy + board.height * 0.06,
            child: BoothHint(
              lines: [l10n.balloon01, l10n.balloon02, l10n.balloon03],
              footer: l10n.boothTapToStart,
              legend: Wrap(
                alignment: WrapAlignment.center,
                runSpacing: 6,
                children: [
                  _legend(BalloonKind.gold, l10n.balloonLegendGold(BalloonKind.gold.coins)),
                  _legend(BalloonKind.star, l10n.balloonLegendStar),
                  _legend(BalloonKind.bomb, l10n.balloonLegendBomb(BalloonGame.bombPenalty)),
                  _legend(BalloonKind.ink, l10n.balloonLegendInk),
                  _legend(BalloonKind.freeze, l10n.balloonLegendFreeze(BalloonGame.freezeSeconds.round())),
                  _legend(BalloonKind.firework, l10n.balloonLegendFirework),
                  _legend(BalloonKind.double2, l10n.balloonLegendDouble(BalloonGame.doubleDarts)),
                  _legend(BalloonKind.magnet, l10n.balloonLegendMagnet),
                  _legend(BalloonKind.big, l10n.balloonLegendBig(BalloonKind.big.coins)),
                  _legend(BalloonKind.mini, l10n.balloonLegendMini(BalloonKind.mini.coins)),
                  _legend(BalloonKind.chameleon, l10n.balloonLegendChameleon(BalloonGame.chameleonGold)),
                ],
              ),
            ),
          ),
        ...boothPopLayers(_pops, (p) {
          if (mounted) setState(() => _pops.remove(p));
        }),
      ],
    );
  }
}

/// 牆下面的一個狀態小標籤。
Widget _status(String text, Color color) => Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
      child: CoinText(text, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800)),
    );

/// 說明卡上的一個圖示：氣球 + 它的作用。
Widget _legend(BalloonKind kind, String text) => SizedBox(
      key: ValueKey('balloon_legend_${kind.name}'),
      width: 76,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 固定高度：大顆、迷你的圖示大小不同，下面的字還是對齊
          SizedBox(
            height: 54,
            child: Center(child: BalloonSticker(kind, size: 52 * BalloonGame.sizeOf(kind).clamp(0.8, 1.15))),
          ),
          CoinText(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: kind.trap ? const Color(0xFFC0392B) : NightColors.ink,
              fontSize: 12.5,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );

/// 射氣球的牆：木框、洞洞板、一排排氣球、飛鏢。
class _BalloonWallPainter extends CustomPainter {
  _BalloonWallPainter({
    required this.game,
    required this.origin,
    required this.scale,
    required this.bursts,
    required this.stuck,
    required this.skin,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final BalloonGame Function() game;
  final Offset Function() origin;
  final double Function() scale;
  final List<_Burst> Function() bursts;
  final List<({Point<double> at, double age})> Function() stuck;
  final DartSkin skin;

  @override
  void paint(Canvas canvas, Size size) {
    final g = game();
    final k = scale();
    final o = origin();
    Offset at(Point<double> p) => o + Offset(p.x * k, p.y * k);
    final wall = o & Size(BalloonGame.width * k, BalloonGame.height * k);

    // 木框和洞洞板
    final frame = RRect.fromRectAndRadius(wall.inflate(6), const Radius.circular(14));
    canvas.drawRRect(frame.shift(const Offset(0, 5)), Paint()..color = const Color(0x80000000));
    canvas.drawRRect(frame, Paint()..color = const Color(0xFF7A4A24));
    canvas.drawRRect(
        frame.deflate(2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF4A2A12));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(wall, const Radius.circular(9)));
    canvas.drawRect(
        wall,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF1DDB4), Color(0xFFDDBE8A)],
          ).createShader(wall));
    final hole = Paint()..color = const Color(0x33603A16);
    for (var y = 4.0; y < BalloonGame.height; y += 6) {
      for (var x = (y ~/ 6).isEven ? 3.0 : 6.0; x < BalloonGame.width; x += 6) {
        canvas.drawCircle(at(Point(x, y)), 0.55 * k, hole);
      }
    }
    // 每一排的繩子
    final rope = Paint()
      ..color = const Color(0xFF8C5A2B)
      ..strokeWidth = max(1.5, 0.5 * k);
    for (var r = 0; r < BalloonGame.rows; r++) {
      final y = BalloonGame.rowY(r) + BalloonGame.radius + 4;
      canvas.drawLine(at(Point(0, y)), at(Point(BalloonGame.width, y)), rope);
    }
    // 射空插在牆上的飛鏢
    for (final s in stuck()) {
      final fade = (1 - (s.age - 1.0).clamp(0.0, 0.6) / 0.6);
      paintDart(canvas, at(s.at), k * 2.6, opacity: fade, stuck: true, skin: skin);
    }
    // 氣球
    for (final b in g.balloons) {
      if (b.popped > 0) continue;
      final c = at(g.centerOf(b));
      final r = BalloonGame.radius * k;
      // 金氣球快飛走前閃一閃；飛走時往上飄、慢慢變淡
      var alpha = 1.0;
      if (b.flyAway > 0) {
        alpha = b.flyAway / BalloonGame.flyAwaySeconds;
      } else if (b.kind == BalloonKind.gold && b.age > BalloonGame.goldSeconds - 0.8) {
        alpha = (b.age * 8).floor().isEven ? 1.0 : 0.45;
      }
      final rr = r * BalloonGame.sizeOf(b.kind);
      void draw() => paintBalloon(canvas, c, rr, g.shownKind(b),
          mark: b.kind == BalloonKind.chameleon ? BalloonKind.chameleon : null,
          cracked: b.kind == BalloonKind.big && b.hp == 1);
      if (alpha >= 1) {
        draw();
      } else {
        canvas.saveLayer(Rect.fromCircle(center: c, radius: rr * 2.2), Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
        draw();
        canvas.restore();
      }
    }
    // 炸開的碎片
    for (final b in bursts()) {
      final t = b.age / 0.5;
      final c = balloonColor(b.kind);
      final p = Paint()
        ..color = c.withValues(alpha: 1 - t)
        ..strokeWidth = max(2, 0.8 * k)
        ..strokeCap = StrokeCap.round;
      final center = at(b.at);
      for (var i = 0; i < 8; i++) {
        final a = i * pi / 4 + 0.3;
        final r0 = (2 + 6 * t) * k, r1 = (4 + 9 * t) * k;
        canvas.drawLine(center + Offset(cos(a), sin(a)) * r0, center + Offset(cos(a), sin(a)) * r1, p);
      }
    }
    // 冰凍：整面牆蒙一層淡藍
    if (g.frozen > 0) {
      canvas.drawRect(
          wall, Paint()..color = const Color(0xFF8FDDF2).withValues(alpha: 0.22 * min(1.0, g.frozen / 0.4)));
    }
    // 墨汁：一大塊墨加幾滴噴濺，最後半秒淡掉
    if (g.inkLeft > 0) {
      final ink = Paint()..color = const Color(0xFF14183A).withValues(alpha: 0.93 * min(1.0, g.inkLeft / 0.5));
      final c = at(g.inkAt);
      final r = BalloonGame.inkRadius * k;
      canvas.drawCircle(c, r, ink);
      for (var i = 0; i < 9; i++) {
        final a = i * 2.4 + 0.5;
        final d = r * (0.85 + 0.35 * ((i * 37) % 5) / 5);
        canvas.drawCircle(c + Offset(cos(a), sin(a)) * d, r * (0.16 + 0.1 * (i % 3)), ink);
      }
    }
    canvas.restore();
    // 準星：飛行中的飛鏢落點畫一個紅色十字圈（範圍跟命中範圍一樣大）
    if (g.scopeOn) {
      final ring = Paint()
        ..color = const Color(0xCCE5473B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.5, 0.45 * k);
      for (final d in g.flying) {
        final c = at(d.to);
        final r = BalloonGame.hitRadius * g.hitScale * k;
        canvas.drawCircle(c, r, ring);
        canvas.drawLine(c - Offset(r * 1.3, 0), c - Offset(r * 0.5, 0), ring);
        canvas.drawLine(c + Offset(r * 0.5, 0), c + Offset(r * 1.3, 0), ring);
        canvas.drawLine(c - Offset(0, r * 1.3), c - Offset(0, r * 0.5), ring);
        canvas.drawLine(c + Offset(0, r * 0.5), c + Offset(0, r * 1.3), ring);
      }
    }
    // 飛行中的飛鏢：從底下中間飛過去，越飛越小（往牆裡面飛）
    for (final d in g.flying) {
      final t = Curves.easeOut.transform(d.progress);
      final from = at(BalloonGame.launch);
      final to = at(d.to);
      paintDart(canvas, Offset.lerp(from, to, t)!, k * (4.2 - 1.6 * t), skin: skin);
    }
  }

  @override
  bool shouldRepaint(covariant _BalloonWallPainter old) => true;
}
