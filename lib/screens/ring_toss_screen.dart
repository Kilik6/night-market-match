import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/game_booth.dart';
import '../game/ring_toss_game.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/haptics.dart';
import '../services/sound_service.dart';
import '../widgets/booth_art.dart';
import '../widgets/night_scaffold.dart';
import 'booth_round.dart';
import 'game_launcher.dart';

/// 套圈圈：往上滑把圈圈丟出去，滑越快丟越遠、往左右斜就往左右偏。一局 5 個圈圈。
class RingTossScreen extends StatefulWidget {
  const RingTossScreen({super.key, required this.launcher});

  final GameLauncher launcher;

  /// 往上滑多快（每秒幾像素）算丟到最遠。
  static const fullSpeed = 2600.0;

  /// 滑太慢（每秒不到幾像素）不算丟。
  static const minSpeed = 250.0;

  @override
  State<RingTossScreen> createState() => RingTossScreenState();
}

@visibleForTesting
class RingTossScreenState extends State<RingTossScreen> with SingleTickerProviderStateMixin {
  late RingTossGame game = _newGame();
  late final Ticker _ticker = createTicker(_onTick);
  final _frame = ValueNotifier(0);
  Duration _last = Duration.zero;

  /// 套中的獎品上套著哪個顏色的圈圈；沒套中的圈圈掉在哪、什麼顏色。
  final Map<RingTarget, Color> _ringed = {};
  final List<({Point<double> at, Color color})> _dropped = [];
  final List<BoothPop> _pops = [];
  int _popId = 0;
  bool _closing = false;
  int _thrown = 0;

  /// 場地在畫面上的範圍（排版時更新）。
  Rect _field = Rect.zero;

  SoundService get _sounds => widget.launcher.sounds;

  RingTossGame _newGame() => RingTossGame(random: widget.launcher.random ?? Random());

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
    for (final l in game.tick(dt)) {
      _landed(l);
    }
    if (game.isEnded && !_closing) _finish();
    _frame.value++;
  }

  Color _colorOf(int n) => ringColors[n % ringColors.length];

  void _fling(DragEndDetails d) {
    if (_closing || game.isEnded || game.flying.isNotEmpty) return;
    final v = d.velocity.pixelsPerSecond;
    if (-v.dy < RingTossScreen.minSpeed) return;
    final starting = !game.started;
    final power = (-v.dy / RingTossScreen.fullSpeed).clamp(0.0, 1.0);
    // 螢幕上往右斜多少 → 場地上往右偏多少（場地比畫面窄，換算一下）
    final aim = v.dx / -v.dy * (RingTossGame.depth / RingTossGame.width) * 0.8;
    if (game.toss(power, aim) == null) return;
    if (starting) Economy.levelStart(GameBooth.rings.name);
    _thrown++;
    _sounds.play(Sfx.flip);
    setState(() {});
  }

  void _landed(RingLanding l) {
    final color = _colorOf(_thrown - game.flying.length - 1);
    final t = l.target;
    if (t == null) {
      _dropped.add((at: l.at, color: color));
      _sounds.play(Sfx.miss);
      _pop(l10n.ringMiss, l.at, bad: true);
    } else {
      _ringed[t] = color;
      final big = t.prize == RingPrize.jackpot || t.prize == RingPrize.far;
      _sounds.play(big ? Sfx.combo : Sfx.match);
      vibrateOnMatch(widget.launcher.store, strong: big);
      _pop(l10n.ringWon(t.prize.coins), t.at);
    }
    setState(() {});
  }

  void _pop(String text, Point<double> at, {bool bad = false}) {
    final s = fieldToScreen(_field, at);
    final x = s.dx.clamp(90.0, max(90.0, context.size!.width - 90)).toDouble();
    _pops.add(BoothPop(_popId++, text, Offset(x, max(24, s.dy - 50)), bad: bad));
  }

  void _onBack() {
    if (_closing) return;
    if (game.won.isEmpty) {
      _closing = true;
      if (game.started) Economy.levelEnd(GameBooth.rings.name, success: false, score: 0, quit: true);
      if (!boothLeaveEarly(context, widget.launcher, GameBooth.rings, started: game.started)) {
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
    final won = game.won;
    final again = await settleBoothRound(
      context,
      widget.launcher,
      booth: GameBooth.rings,
      coins: game.coins,
      title: won.isNotEmpty ? l10n.ringDone : l10n.ringNone,
      lines: [if (won.isNotEmpty) l10n.ringSummary(won.length, game.coins) else l10n.ringNoneTip],
      againLabel: l10n.ringAgain(game.coins),
      againPlain: l10n.ringAgainPlain,
      decor: const [
        RingSticker(2, size: 76, turns: -0.03),
        RingSticker(1, size: 72, turns: 0.03),
        RingSticker(3, size: 74, turns: -0.02),
      ],
    );
    if (!again || !mounted) return;
    setState(() {
      game = _newGame();
      _ringed.clear();
      _dropped.clear();
      _pops.clear();
      _thrown = 0;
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
                BoothTopBar(title: l10n.street07, coins: game.coins, onBack: _onBack),
                const SizedBox(height: 10),
                Expanded(child: LayoutBuilder(builder: (context, c) => _playArea(c.biggest))),
                const SizedBox(height: 8),
                BoothBottomBar(
                  label: l10n.ringRings,
                  value: '${game.ringsLeft}',
                  left: Row(
                    children: [
                      for (var i = 0; i < RingTossGame.ringsPerRound; i++)
                        Opacity(
                          opacity: i < game.ringsLeft ? 1 : 0.22,
                          child: CustomPaint(
                            size: const Size(34, 34),
                            painter: _RingIconPainter(_colorOf(RingTossGame.ringsPerRound - game.ringsLeft + i)),
                          ),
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
    _field = Offset.zero & area;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const ValueKey('ring_field'),
            behavior: HitTestBehavior.opaque,
            onVerticalDragEnd: _fling,
            child: CustomPaint(
              painter: _RingFieldPainter(
                game: () => game,
                ringed: () => _ringed,
                dropped: () => _dropped,
                nextColor: () => game.ringsLeft > 0 && game.flying.isEmpty ? _colorOf(_thrown) : null,
                flyingColor: (i) => _colorOf(_thrown - game.flying.length + i),
                repaint: _frame,
              ),
            ),
          ),
        ),
        if (!game.started)
          Positioned(
            left: 20,
            right: 20,
            top: area.height * 0.5,
            child: BoothHint(lines: [l10n.ring01, l10n.ring02, l10n.ring03]),
          ),
        ...boothPopLayers(_pops, (p) {
          if (mounted) setState(() => _pops.remove(p));
        }),
      ],
    );
  }
}

/// 場地上的一點在畫面上的位置：後排（y 小）往中間縮，看起來比較遠。
Offset fieldToScreen(Rect field, Point<double> p) {
  final f = depthScale(p.y);
  final top = field.top + field.height * 0.08;
  final h = field.height * 0.86;
  return Offset(field.center.dx + (p.x - RingTossGame.width / 2) / RingTossGame.width * field.width * f,
      top + p.y / RingTossGame.depth * h);
}

/// 越後面越小（後排 0.62 倍）。
double depthScale(double y) => 0.62 + 0.38 * (y / RingTossGame.depth).clamp(0.0, 1.0);

class _RingIconPainter extends CustomPainter {
  _RingIconPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      paintRing(canvas, size.center(Offset.zero), size.width * 0.4, color, flat: 0.75);

  @override
  bool shouldRepaint(_RingIconPainter old) => old.color != color;
}

class _RingFieldPainter extends CustomPainter {
  _RingFieldPainter({
    required this.game,
    required this.ringed,
    required this.dropped,
    required this.nextColor,
    required this.flyingColor,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final RingTossGame Function() game;
  final Map<RingTarget, Color> Function() ringed;
  final List<({Point<double> at, Color color})> Function() dropped;
  final Color? Function() nextColor;
  final Color Function(int) flyingColor;

  @override
  void paint(Canvas canvas, Size size) {
    final g = game();
    final field = Offset.zero & size;
    Offset at(Point<double> p) => fieldToScreen(field, p);
    final unit = size.width / RingTossGame.width;

    // 地板：梯形的木頭平台，越後面越窄
    final floor = Path()
      ..moveTo(at(const Point(0, 0)).dx, at(const Point(0, 0)).dy - 14)
      ..lineTo(at(const Point(RingTossGame.width, 0)).dx, at(const Point(RingTossGame.width, 0)).dy - 14)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
        floor,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7A4A24), Color(0xFFB98A52)],
          ).createShader(field));
    // 木板縫
    final seam = Paint()
      ..color = const Color(0x40311A08)
      ..strokeWidth = 1.5;
    for (var x = 0.0; x <= RingTossGame.width; x += 12.5) {
      canvas.drawLine(at(Point(x, -2)), Offset(x / RingTossGame.width * size.width, size.height), seam);
    }
    // 後面的布幕
    canvas.drawRect(
        Rect.fromLTRB(0, 0, size.width, at(const Point(0, 0)).dy - 14),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFB8322A), Color(0xFF8E2620), Color(0xFFB8322A)],
            stops: [0, 0.5, 1],
          ).createShader(Rect.fromLTRB(0, 0, size.width, 40)));
    // 丟的線
    canvas.drawLine(
        Offset(0, at(const Point(0, 100)).dy),
        Offset(size.width, at(const Point(0, 100)).dy),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..strokeWidth = 3);

    // 地上沒套中的圈圈（在獎品後面的先畫）
    final items = <(double, void Function())>[];
    for (final d in dropped()) {
      items.add((d.at.y, () => paintRing(canvas, at(d.at), 4.2 * unit * depthScale(d.at.y), d.color, flat: 0.32)));
    }
    for (final t in g.targets) {
      final s = 7.0 * unit * depthScale(t.at.y) * (t.prize == RingPrize.jackpot ? 0.8 : 1);
      items.add((
        t.at.y,
        () {
          final base = at(t.at);
          if (t.prize == RingPrize.jackpot) {
            canvas.drawCircle(base - Offset(0, s * 0.8), s * 1.3, Paint()..color = const Color(0x55F2C230));
          }
          paintPrize(canvas, base, s, t.look);
          final c = ringed()[t];
          if (c != null) paintRing(canvas, base + Offset(0, s * 0.1), s * 0.95, c, flat: 0.36);
        }
      ));
    }
    items.sort((a, b) => a.$1.compareTo(b.$1));
    for (final i in items) {
      i.$2();
    }

    // 飛行中的圈圈：拋物線，越飛越小
    for (final (i, r) in g.flying.indexed) {
      final t = r.progress;
      final from = at(RingTossGame.origin);
      final to = at(r.to);
      final lift = sin(t * pi) * (from.dy - to.dy) * 0.45 + 30 * sin(t * pi);
      final p = Offset.lerp(from, to, t)! - Offset(0, lift);
      final s = 4.4 * unit * (1.15 - (1.15 - depthScale(r.to.y)) * t);
      paintRing(canvas, p, s, flyingColor(i), flat: 0.3 + 0.12 * sin(t * pi * 3).abs());
    }
    // 手上還沒丟的那一個
    final next = nextColor();
    if (next != null) paintRing(canvas, at(RingTossGame.origin), 5.2 * unit, next, flat: 0.45);
  }

  @override
  bool shouldRepaint(covariant _RingFieldPainter old) => true;
}
