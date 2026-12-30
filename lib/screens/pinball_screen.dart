import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/game_booth.dart';
import '../game/pinball_game.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/haptics.dart';
import '../services/sound_service.dart';
import '../widgets/booth_art.dart';
import '../widgets/night_scaffold.dart';
import 'booth_round.dart';
import 'game_launcher.dart';

/// 彈珠台：在台面上往下拉（拉發射桿），放開就把彈珠射出去。一局 10 顆彈珠。
class PinballScreen extends StatefulWidget {
  const PinballScreen({super.key, required this.launcher});

  final GameLauncher launcher;

  /// 往下拉台面高度的幾成算拉滿。
  static const fullPull = 0.3;

  @override
  State<PinballScreen> createState() => PinballScreenState();
}

@visibleForTesting
class PinballScreenState extends State<PinballScreen> with SingleTickerProviderStateMixin {
  late PinballGame game = _newGame();
  late final Ticker _ticker = createTicker(_onTick);
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;

  /// 發射桿拉了多少（0～1）；放開後彈回去的動畫也用它。
  double _pull = 0;
  bool _pulling = false;

  /// 剛得分的格子／洞亮一下。
  int? _litSlot;
  PinballPocket? _litPocket;
  double _lit = 0;

  final List<BoothPop> _pops = [];
  int _popId = 0;
  bool _closing = false;

  Offset _origin = Offset.zero;
  double _scale = 3;

  SoundService get _sounds => widget.launcher.sounds;

  PinballGame _newGame() => PinballGame(random: widget.launcher.random ?? Random());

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
    if (!_pulling && _pull > 0) _pull = max(0, _pull - dt * 8);
    if (_lit > 0) _lit = max(0, _lit - dt);
    final r = game.tick(dt);
    if (r != null) _settled(r);
    if (game.isEnded && !_closing) _finish();
    _frame.value++;
  }

  Offset _toScreen(Point<double> p) => _origin + Offset(p.x * _scale, p.y * _scale);

  void _dragStart(DragStartDetails d) {
    if (_closing || game.isEnded || game.rolling) return;
    setState(() => _pulling = true);
  }

  void _drag(DragUpdateDetails d) {
    if (!_pulling) return;
    _pull = (_pull + d.delta.dy / (PinballGame.height * _scale * PinballScreen.fullPull)).clamp(0.0, 1.0);
  }

  void _release(DragEndDetails d) {
    if (!_pulling) return;
    _pulling = false;
    final starting = !game.started;
    if (game.launch(_pull)) {
      if (starting) Economy.levelStart(GameBooth.pinball.name);
      _sounds.play(Sfx.flip);
    }
    setState(() {});
  }

  void _settled(PinballResult r) {
    if (r.returned) {
      _sounds.play(Sfx.miss);
      _pop(l10n.pinReturned, const Point(70, 140), bad: true);
    } else {
      _litSlot = r.slot;
      _litPocket = r.pocket;
      _lit = 0.8;
      final big = r.pocket != null || r.points >= 5;
      _sounds.play(big ? Sfx.combo : Sfx.match);
      vibrateOnMatch(widget.launcher.store, strong: big);
      _pop(r.pocket != null ? l10n.pinPocket(r.points) : l10n.pinPoints(r.points), r.at);
    }
    setState(() {});
  }

  void _pop(String text, Point<double> at, {bool bad = false}) {
    final s = _toScreen(at);
    final x = s.dx.clamp(90.0, max(90.0, context.size!.width - 90)).toDouble();
    _pops.add(BoothPop(_popId++, text, Offset(x, max(24, s.dy - 30)), bad: bad));
  }

  void _onBack() {
    if (_closing) return;
    if (game.score == 0) {
      _closing = true;
      if (game.started) Economy.levelEnd(GameBooth.pinball.name, success: false, score: 0, quit: true);
      if (!boothLeaveEarly(context, widget.launcher, GameBooth.pinball, started: game.started)) {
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
    final again = await settleBoothRound(
      context,
      widget.launcher,
      booth: GameBooth.pinball,
      coins: game.score,
      title: l10n.pinDone,
      lines: [l10n.pinSummary(game.score)],
      againLabel: l10n.pinAgain(game.score),
      againPlain: l10n.pinAgainPlain,
      decor: const [MarbleSticker(size: 56), MarbleSticker(size: 66), MarbleSticker(size: 56)],
    );
    if (!again || !mounted) return;
    setState(() {
      game = _newGame();
      _pops.clear();
      _litSlot = null;
      _litPocket = null;
      _lit = 0;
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
                BoothTopBar(title: l10n.street08, coins: game.score, onBack: _onBack),
                const SizedBox(height: 10),
                Expanded(child: LayoutBuilder(builder: (context, c) => _playArea(c.biggest))),
                const SizedBox(height: 8),
                BoothBottomBar(
                  label: l10n.pinBalls,
                  value: '${game.ballsLeft}',
                  left: Wrap(
                    spacing: 2,
                    runSpacing: 2,
                    children: [
                      for (var i = 0; i < max(PinballGame.ballsPerRound, game.ballsLeft); i++)
                        Opacity(
                          opacity: i < game.ballsLeft ? 1 : 0.22,
                          child: const MarbleSticker(size: 22),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _playArea(Size area) {
    // 台面下面留一段放發射桿
    const extra = 18.0;
    _scale = min(area.width / PinballGame.width, area.height / (PinballGame.height + extra));
    final board = Size(PinballGame.width * _scale, PinballGame.height * _scale);
    _origin = Offset((area.width - board.width) / 2, (area.height - board.height - extra * _scale) / 2);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const ValueKey('pinball_board'),
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: _dragStart,
            onVerticalDragUpdate: _drag,
            onVerticalDragEnd: _release,
            child: CustomPaint(
              painter: _PinballPainter(
                game: () => game,
                origin: () => _origin,
                scale: () => _scale,
                pull: () => _pull,
                lit: () => (_litSlot, _litPocket, _lit),
                pullLabel: l10n.pinPull,
                title: l10n.street08,
                repaint: _frame,
              ),
            ),
          ),
        ),
        if (!game.started)
          Positioned(
            left: 20,
            right: 20,
            top: _origin.dy + board.height * 0.28,
            child: BoothHint(lines: [l10n.pin01, l10n.pin02, l10n.pin03]),
          ),
        ...boothPopLayers(_pops, (p) {
          if (mounted) setState(() => _pops.remove(p));
        }),
      ],
    );
  }
}

class _PinballPainter extends CustomPainter {
  _PinballPainter({
    required this.game,
    required this.origin,
    required this.scale,
    required this.pull,
    required this.lit,
    required this.pullLabel,
    required this.title,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final PinballGame Function() game;
  final Offset Function() origin;
  final double Function() scale;
  final double Function() pull;
  final (int?, PinballPocket?, double) Function() lit;
  final String pullLabel;
  final String title;

  static const _slotColors = [
    Color(0xFF3F8FD6),
    Color(0xFF8B6BD6),
    Color(0xFF3FAE5A),
    Color(0xFFE5473B),
    Color(0xFF3FAE5A),
    Color(0xFF8B6BD6),
    Color(0xFF3F8FD6),
  ];

  void _label(Canvas canvas, String text, Offset c, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(fontFamily: 'Huninn', color: color, fontSize: size, fontWeight: FontWeight.w900)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final g = game();
    final k = scale();
    final o = origin();
    Offset at(Point<double> p) => o + Offset(p.x * k, p.y * k);
    Offset xy(double x, double y) => o + Offset(x * k, y * k);
    final board = o & Size(PinballGame.width * k, PinballGame.height * k);
    final (litSlot, litPocket, litT) = lit();

    // 木頭外框（上面是圓頂）
    final outer = Path()
      ..addArc(Rect.fromCircle(center: at(PinballGame.arcCenter), radius: PinballGame.arcRadius * k + 8), pi, pi)
      ..lineTo(board.right + 8, board.bottom + 18 * k)
      ..lineTo(board.left - 8, board.bottom + 18 * k)
      ..close();
    canvas.drawPath(outer.shift(const Offset(0, 5)), Paint()..color = const Color(0x80000000));
    canvas.drawPath(outer, Paint()..color = const Color(0xFF8C3B22));
    // 台面
    final face = Path()
      ..addArc(Rect.fromCircle(center: at(PinballGame.arcCenter), radius: PinballGame.arcRadius * k), pi, pi)
      ..lineTo(board.right, board.bottom)
      ..lineTo(board.left, board.bottom)
      ..close();
    canvas.drawPath(
        face,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF3D6), Color(0xFFF7D9A6)],
          ).createShader(board));
    canvas.save();
    canvas.clipPath(face);
    // 台面上的花紋：幾道彩色的放射光
    final c0 = xy(45, 60);
    for (var i = 0; i < 12; i++) {
      final a = i * pi / 6;
      final ray = Path()
        ..moveTo(c0.dx, c0.dy)
        ..lineTo(c0.dx + cos(a) * 200 * k, c0.dy + sin(a) * 200 * k)
        ..lineTo(c0.dx + cos(a + 0.18) * 200 * k, c0.dy + sin(a + 0.18) * 200 * k)
        ..close();
      canvas.drawPath(ray, Paint()..color = (i.isEven ? const Color(0x18E5473B) : const Color(0x14F2C230)));
    }
    _label(canvas, title, xy(45, 40), 7 * k, const Color(0xFFC0392B));
    // 底下的格子
    final slotTop = PinballGame.slotTop;
    for (var i = 0; i < PinballGame.slotPoints.length; i++) {
      final x0 = PinballGame.slotEdges[i], x1 = PinballGame.slotEdges[i + 1];
      final r = Rect.fromPoints(xy(x0, slotTop + 4), xy(x1, PinballGame.height));
      final on = litSlot == i && litT > 0;
      canvas.drawRect(
          r,
          Paint()
            ..color = Color.lerp(_slotColors[i], Colors.white, on ? 0.5 * (sin(litT * 30).abs()) : 0)!
                .withValues(alpha: 0.85));
      _label(canvas, '${PinballGame.slotPoints[i]}', r.center + Offset(0, 2 * k), 6 * k, Colors.white);
    }
    canvas.restore();
    // 上面的弧（金屬軌道）
    canvas.drawArc(
        Rect.fromCircle(center: at(PinballGame.arcCenter), radius: PinballGame.arcRadius * k),
        pi,
        pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 * k
          ..color = const Color(0xFF9AA4AE));
    // 發射軌道的隔板
    final rail = Paint()
      ..strokeWidth = 1.0 * k
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF9AA4AE);
    canvas.drawLine(xy(PinballGame.laneX, PinballGame.laneTop), xy(PinballGame.laneX, PinballGame.height), rail);
    // 格子隔板
    for (final x in PinballGame.slotEdges.skip(1).take(PinballGame.slotEdges.length - 2)) {
      canvas.drawLine(xy(x, slotTop), xy(x, PinballGame.height), rail);
      canvas.drawCircle(xy(x, slotTop), 0.8 * k, Paint()..color = const Color(0xFFB8860B));
    }
    // 洞
    for (final p in PinballGame.pockets) {
      final c = at(p.at);
      final on = litPocket == p && litT > 0;
      canvas.drawCircle(
          c, (p.radius + 2.6) * k, Paint()..color = on ? const Color(0xFFFFE27A) : const Color(0xFFF2C230));
      canvas.drawCircle(
          c,
          (p.radius + 2.6) * k,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6 * k
            ..color = const Color(0xFF9A6A00));
      canvas.drawCircle(c, (p.radius + 0.4) * k, Paint()..color = const Color(0xFF2A1A14));
      _label(canvas, '${p.points}', c + Offset(0, (p.radius + 5) * k), 4.6 * k, const Color(0xFFC0392B));
    }
    // 釘子（黃銅）
    for (final p in PinballGame.pins) {
      final c = at(p);
      canvas.drawCircle(
          c + Offset(0.3 * k, 0.4 * k), PinballGame.pinRadius * k, Paint()..color = const Color(0x55000000));
      canvas.drawCircle(
          c,
          PinballGame.pinRadius * k,
          Paint()
            ..shader = const RadialGradient(colors: [Color(0xFFFFE9A8), Color(0xFFB8860B)])
                .createShader(Rect.fromCircle(center: c, radius: PinballGame.pinRadius * k)));
    }
    // 發射桿（在軌道最下面，拉越多彈簧越短）
    final laneMid = (PinballGame.laneX + PinballGame.width) / 2;
    final p = pull();
    final rodTop = PinballGame.height + 1 + p * 12;
    canvas.drawRect(Rect.fromPoints(xy(laneMid - 0.6, rodTop), xy(laneMid + 0.6, PinballGame.height + 16)),
        Paint()..color = const Color(0xFF9AA4AE));
    final spring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5 * k
      ..color = const Color(0xFF5B6670);
    final coils = Path();
    for (var i = 0; i <= 8; i++) {
      final y = rodTop + 1 + (PinballGame.height + 14 - rodTop - 1) * i / 8;
      final pt = xy(laneMid + (i.isEven ? -2.4 : 2.4), y);
      i == 0 ? coils.moveTo(pt.dx, pt.dy) : coils.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(coils, spring);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: xy(laneMid, PinballGame.height + 16.5), width: 7 * k, height: 3 * k),
            Radius.circular(1.5 * k)),
        Paint()..color = const Color(0xFFE5473B));
    if (!g.rolling && !g.isEnded && g.ballsLeft > 0) {
      // 等著發射的彈珠，和「往下拉」
      paintMarble(canvas, xy(laneMid, PinballGame.height - PinballGame.ballRadius - 1), PinballGame.ballRadius * k);
      if (p == 0) _label(canvas, '⬇ $pullLabel', xy(laneMid - 14, PinballGame.height + 11), 4.6 * k, Colors.white);
    }
    final ball = g.ball;
    if (ball != null) paintMarble(canvas, at(ball), PinballGame.ballRadius * k);
  }

  @override
  bool shouldRepaint(covariant _PinballPainter old) => true;
}
