import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/game_booth.dart';
import '../game/pinball_game.dart';
import '../game/pinball_shop.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/haptics.dart';
import '../services/leaderboard_service.dart';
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

  /// 開局前顯示完整說明卡（只有第一局；之後只剩一行，頂部 ❓ 可以再打開）。
  late bool _fullHint = boothFullHint(widget.launcher.store, GameBooth.pinball);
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

  PinballGame _newGame() {
    final store = widget.launcher.store;
    return PinballGame(
      random: widget.launcher.random ?? Random(),
      bonusBalls: store.pinballGearLevel(PinballGear.ballBag),
      pocketScale: PinballGear.pocketScale(store.pinballGearLevel(PinballGear.magnetPockets)),
    );
  }

  MarbleSkin get _skin => marbleSkinById(widget.launcher.store.equippedMarbleSkin);

  /// 開局前選好的道具（可以兩種一起用），射出第一顆彈珠時用掉。
  final Set<PinballItem> _picked = {};

  /// 這局看過廣告領道具了（一局一次）。
  bool _adItemUsed = false;

  /// 這局開始時用掉的道具（顯示在台子下面）。
  final List<PinballItem> _used = [];

  /// 點道具：有就選上（再點一次取消），沒有就看廣告領一個（一局一次）。
  Future<void> _tapItem(PinballItem item) async {
    if (game.started) return;
    final store = widget.launcher.store;
    if (store.pinballItemCount(item) > 0) {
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
    await store.addPinballItem(item);
    if (!mounted) return;
    _sounds.play(Sfx.coin);
    setState(() {
      _adItemUsed = true;
      _picked.add(item);
    });
  }

  /// 射出第一顆彈珠時用掉選好的道具。
  void _useItems() {
    final store = widget.launcher.store;
    final use = [
      for (final it in _picked)
        if (store.pinballItemCount(it) > 0) it
    ];
    _picked.clear();
    _used
      ..clear()
      ..addAll(use);
    if (use.isEmpty) return;
    for (final it in use) {
      unawaited(store.consumePinballItem(it));
    }
    game.useItems(
      extraBalls: use.contains(PinballItem.extraBalls) ? PinballItem.extraCount : 0,
      pocketScale: use.contains(PinballItem.bigPockets) ? PinballItem.bigScale : 1,
    );
    var y = 120.0;
    for (final it in use) {
      _pop(it.usedText, Point(45, y));
      y -= 12;
    }
  }

  Widget _itemRow() => Row(
        children: [
          for (final (i, item) in PinballItem.values.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: BoothItemChip(
                id: 'pinball_item_${item.name}',
                emoji: item.emoji,
                label: item.label,
                count: widget.launcher.store.pinballItemCount(item),
                picked: _picked.contains(item),
                canAd: widget.launcher.store.pinballItemCount(item) == 0 && !_adItemUsed,
                onTap: () => _tapItem(item),
              ),
            ),
          ],
        ],
      );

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
    // 拉太小不會發射，道具等真的射出去才用
    if (starting && _pull >= PinballGame.minPower) _useItems();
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

  Future<void> _onBack() async {
    if (_closing) return;
    // 玩到一半：先問一下，確認框開著時遊戲暫停
    if (game.started && !game.isEnded) {
      _ticker.muted = true;
      final leave = await confirmLeaveBooth(context, scored: game.score > 0);
      if (!mounted) return;
      _ticker.muted = false;
      if (!leave || _closing || game.isEnded) return;
    }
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
      ranked: _used.isEmpty,
      coins: game.score,
      title: l10n.pinDone,
      lines: [l10n.pinSummary(game.score)],
      againLabel: l10n.pinAgain(game.score),
      againPlain: l10n.pinAgainPlain,
      decor: [MarbleSticker(size: 56, skin: _skin), MarbleSticker(size: 66, skin: _skin), MarbleSticker(size: 56, skin: _skin)],
    );
    if (!again || !mounted) return;
    setState(() {
      game = _newGame();
      _fullHint = boothFullHint(widget.launcher.store, GameBooth.pinball);
      _pops.clear();
      _litSlot = null;
      _litPocket = null;
      _lit = 0;
      _picked.clear();
      _used.clear();
      _adItemUsed = false;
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
                BoothTopBar(title: l10n.street08, coins: game.score, onBack: _onBack,
                    onBoard: widget.launcher.leaderboards.available
                        ? () => widget.launcher.leaderboards.show(Leaderboard.pinball)
                        : null, onHelp: game.started ? null : () => setState(() => _fullHint = !_fullHint)),
                const SizedBox(height: 10),
                Expanded(child: LayoutBuilder(builder: (context, c) => _playArea(c.biggest))),
                const SizedBox(height: 8),
                // 開局前選道具；開始以後顯示這局用了什麼
                SizedBox(
                  height: 44,
                  child: game.started ? Center(child: BoothUsedItems([for (final it in _used) it.usedText])) : _itemRow(),
                ),
                const SizedBox(height: 8),
                BoothBottomBar(
                  wood: true,
                  label: l10n.pinBalls,
                  value: '${game.ballsLeft}',
                  left: Wrap(
                    spacing: 2,
                    runSpacing: 2,
                    children: [
                      for (var i = 0; i < max(game.totalBalls, game.ballsLeft); i++)
                        // 用掉的彈珠留一個空凹槽
                        i < game.ballsLeft ? MarbleSticker(size: 22, skin: _skin) : const _MarbleSlot(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _playArea(Size area) {
    // 台面下面留一段放發射桿；四周留給木框
    const extra = 18.0;
    const frame = 14.0;
    _scale = min((area.width - frame * 2) / PinballGame.width, (area.height - frame) / (PinballGame.height + extra));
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
                skin: _skin,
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
            child: _fullHint ? BoothHint(lines: [l10n.pin01, l10n.pin02, l10n.pin03]) : BoothHintPill(l10n.pin01),
          ),
        ...boothPopLayers(_pops, (p) {
          if (mounted) setState(() => _pops.remove(p));
        }),
      ],
    );
  }
}

/// 底部木板上用掉的彈珠留下的空凹槽。
class _MarbleSlot extends StatelessWidget {
  const _MarbleSlot();

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: 22,
        child: Center(
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2E1A0C),
              border: Border.all(color: const Color(0xFF6B3F1C), width: 1.5),
            ),
          ),
        ),
      );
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
    required this.skin,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final PinballGame Function() game;
  final Offset Function() origin;
  final double Function() scale;
  final double Function() pull;
  final (int?, PinballPocket?, double) Function() lit;
  final String pullLabel;
  final String title;
  final MarbleSkin skin;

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

  /// 標題：紅色大字加金色描邊。
  void _title(Canvas canvas, String text, Offset c, double size) {
    TextPainter tp(Paint? stroke) => TextPainter(
          text: TextSpan(
              text: text,
              style: TextStyle(
                  fontFamily: 'Huninn',
                  fontSize: size,
                  fontWeight: FontWeight.w900,
                  letterSpacing: size * 0.08,
                  foreground: stroke,
                  color: stroke == null ? const Color(0xFFB0281E) : null)),
          textDirection: TextDirection.ltr,
        )..layout();
    final outline = tp(Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size * 0.1
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFFF2C230));
    final fill = tp(null);
    final at = c - Offset(fill.width / 2, fill.height / 2);
    outline.paint(canvas, at);
    fill.paint(canvas, at);
  }

  /// 台面上淡淡的小花。
  void _flower(Canvas canvas, Offset c, double r) {
    final petal = Paint()..color = const Color(0x66E5735B);
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4;
      canvas.drawOval(
          Rect.fromCenter(center: c + Offset(cos(a) * r, sin(a) * r), width: r * 0.9, height: r * 0.9), petal);
    }
    canvas.drawCircle(c, r * 0.45, Paint()..color = const Color(0x88E5735B));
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

    // 木頭外框（上面是圓頂）：厚木頭、木紋、內圈深色邊、黃銅鉚釘
    const fw = 13.0;
    final outerRect = Rect.fromCircle(center: at(PinballGame.arcCenter), radius: PinballGame.arcRadius * k + fw);
    final outer = Path()
      ..addArc(outerRect, pi, pi)
      ..lineTo(board.right + fw, board.bottom + 18 * k)
      ..lineTo(board.left - fw, board.bottom + 18 * k)
      ..close();
    // 兩根木腳
    final legPaint = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFF5E3A1C), Color(0xFF8A5A30), Color(0xFF5E3A1C)])
          .createShader(Rect.fromLTWH(board.left, 0, board.width, 1));
    for (final fx in [0.18, 0.82]) {
      final x = board.left + board.width * fx;
      canvas.drawRect(Rect.fromLTRB(x - 3.5 * k, board.bottom + 16 * k, x + 3.5 * k, size.height + 30), legPaint);
    }
    canvas.drawPath(outer.shift(const Offset(0, 5)), Paint()..color = const Color(0x80000000));
    canvas.drawPath(
        outer,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF7A4A24), Color(0xFFA8743F), Color(0xFF7A4A24)],
          ).createShader(outer.getBounds()));
    canvas.save();
    canvas.clipPath(outer);
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x334A2A10);
    for (var i = 1; i < 4; i++) {
      canvas.drawArc(outerRect.deflate(fw * i / 4), pi, pi, false, grain);
      final dx = fw * i / 4;
      canvas.drawLine(Offset(board.left - dx, at(PinballGame.arcCenter).dy), Offset(board.left - dx, board.bottom), grain);
      canvas.drawLine(
          Offset(board.right + dx, at(PinballGame.arcCenter).dy), Offset(board.right + dx, board.bottom), grain);
    }
    canvas.restore();
    canvas.drawPath(
        outer,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF3E2410));
    // 鉚釘
    void rivet(Offset c) {
      canvas.drawCircle(c, 2.6, Paint()..color = const Color(0xFF6B4A12));
      canvas.drawCircle(c - const Offset(0.6, 0.6), 1.9, Paint()..color = const Color(0xFFE0B050));
    }

    final arcC = at(PinballGame.arcCenter);
    final arcR = PinballGame.arcRadius * k + fw / 2;
    for (var i = 0; i <= 6; i++) {
      final a = pi + pi * i / 6;
      rivet(arcC + Offset(cos(a) * arcR, sin(a) * arcR));
    }
    for (var y = arcC.dy + 30; y < board.bottom; y += 44) {
      rivet(Offset(board.left - fw / 2, y));
      rivet(Offset(board.right + fw / 2, y));
    }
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
      canvas.drawPath(ray, Paint()..color = (i.isEven ? const Color(0x38E5735B) : const Color(0x22F2A030)));
    }
    // 上面的小花
    for (final (x, y) in [(18.0, 22.0), (32.0, 12.0), (68.0, 12.0), (82.0, 22.0), (12.0, 38.0), (88.0, 38.0)]) {
      _flower(canvas, xy(x, y), 2.2 * k);
    }
    _title(canvas, title, xy(45, 40), 8.5 * k);
    // 底下的格子
    final slotTop = PinballGame.slotTop;
    for (var i = 0; i < PinballGame.slotPoints.length; i++) {
      final x0 = PinballGame.slotEdges[i], x1 = PinballGame.slotEdges[i + 1];
      final r = Rect.fromPoints(xy(x0, slotTop + 4), xy(x1, PinballGame.height));
      final on = litSlot == i && litT > 0;
      final base = Color.lerp(_slotColors[i], Colors.white, on ? 0.5 * (sin(litT * 30).abs()) : 0)!;
      canvas.drawRect(r, Paint()..color = base);
      // 立體方塊：上緣亮、下緣暗
      canvas.drawRect(Rect.fromLTWH(r.left, r.top, r.width, 1.4 * k),
          Paint()..color = Color.lerp(base, Colors.white, 0.35)!);
      canvas.drawRect(Rect.fromLTRB(r.left, r.bottom - 1.6 * k, r.right, r.bottom),
          Paint()..color = Color.lerp(base, Colors.black, 0.25)!);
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
      final post = Rect.fromPoints(xy(x - 0.8, slotTop), xy(x + 0.8, PinballGame.height));
      canvas.drawRect(post, Paint()..color = const Color(0xFFC08A52));
      canvas.drawRect(
          post,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = const Color(0xFF6B3F1C));
      canvas.drawCircle(xy(x, slotTop), 0.9 * k, Paint()..color = const Color(0xFFB8860B));
    }
    // 洞
    for (final p in PinballGame.pockets) {
      final c = at(p.at);
      final on = litPocket == p && litT > 0;
      canvas.drawCircle(
          c,
          (g.pocketRadius(p) + 2.6) * k,
          Paint()
            ..shader = RadialGradient(
              colors: on
                  ? const [Color(0xFFFFF2B0), Color(0xFFFFD34D)]
                  : const [Color(0xFFE8C26A), Color(0xFF9A6A1E)],
            ).createShader(Rect.fromCircle(center: c - Offset(k, k), radius: (g.pocketRadius(p) + 3) * k)));
      canvas.drawCircle(
          c,
          (g.pocketRadius(p) + 2.6) * k,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6 * k
            ..color = const Color(0xFF9A6A00));
      canvas.drawCircle(c, (g.pocketRadius(p) + 0.4) * k, Paint()..color = const Color(0xFF2A1A14));
      _label(canvas, '${p.points}', c + Offset(0, (g.pocketRadius(p) + 5) * k), 4.6 * k, const Color(0xFFC0392B));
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
    // 台面下的木板
    final plank = Rect.fromLTRB(board.left, board.bottom, board.right, board.bottom + 16 * k);
    canvas.drawRect(
        plank,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFA8743F), Color(0xFF7A4A24)],
          ).createShader(plank));
    canvas.drawLine(plank.topLeft, plank.topRight,
        Paint()
          ..color = const Color(0xFF3E2410)
          ..strokeWidth = 2);
    for (final f in [0.35, 0.7]) {
      canvas.drawLine(Offset(plank.left, plank.top + plank.height * f), Offset(plank.right, plank.top + plank.height * f),
          Paint()
            ..color = const Color(0x334A2A10)
            ..strokeWidth = 1);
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
      paintMarble(canvas, xy(laneMid, PinballGame.height - PinballGame.ballRadius - 1), PinballGame.ballRadius * k,
          skin: skin);
      if (p == 0) {
        // 「往下拉」做成奶油色小木牌
        final c = xy(laneMid - 19, PinballGame.height + 8);
        final tag = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: 24 * k, height: 8 * k), Radius.circular(4 * k));
        canvas.drawRRect(tag, Paint()..color = const Color(0xFFFFF1D6));
        canvas.drawRRect(
            tag,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = const Color(0xFF6B3F1C));
        _label(canvas, '⬇ $pullLabel', c, 4.4 * k, const Color(0xFF5A3418));
      }
    }
    // 掉進格子停住的彈珠（一顆顆疊起來）
    for (final q in g.resting) {
      paintMarble(canvas, at(q), PinballGame.ballRadius * k, skin: skin);
    }
    // 洞裡的彈珠：看得到一顆卡在洞裡，多顆時旁邊寫顆數
    for (final MapEntry(key: pocket, value: n) in g.inPocket.entries) {
      final c = at(pocket.at);
      paintMarble(canvas, c, min(g.pocketRadius(pocket) + 0.2, PinballGame.ballRadius) * k, skin: skin);
      if (n > 1) _label(canvas, '×$n', c + Offset((g.pocketRadius(pocket) + 5.5) * k, -0.5 * k), 3.8 * k, const Color(0xFF5A3418));
    }
    final ball = g.ball;
    if (ball != null) paintMarble(canvas, at(ball), PinballGame.ballRadius * k, skin: skin);
  }

  @override
  bool shouldRepaint(covariant _PinballPainter old) => true;
}
