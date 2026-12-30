import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/game_booth.dart';
import '../game/ring_shop.dart';
import '../game/ring_toss_game.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/haptics.dart';
import '../services/leaderboard_service.dart';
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

  /// 開局前顯示完整說明卡（只有第一局；之後只剩一行，頂部 ❓ 可以再打開）。
  late bool _fullHint = boothFullHint(widget.launcher.store, GameBooth.rings);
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

  RingTossGame _newGame() {
    final store = widget.launcher.store;
    return RingTossGame(
      random: widget.launcher.random ?? Random(),
      bonusRings: store.ringGearLevel(RingGear.ringBag),
      wobbleScale: RingGear.wobbleScale(store.ringGearLevel(RingGear.steadyHand)),
    );
  }

  RingSkin get _skin => ringSkinById(widget.launcher.store.equippedRingSkin);

  /// 開局前選好的道具（可以兩種一起用），丟出第一個圈圈時用掉。
  final Set<RingItem> _picked = {};

  /// 這局看過廣告領道具了（一局一次）。
  bool _adItemUsed = false;

  /// 這局開始時用掉的道具（顯示在場地下面）。
  final List<RingItem> _used = [];

  /// 點道具：有就選上（再點一次取消），沒有就看廣告領一個（一局一次）。
  Future<void> _tapItem(RingItem item) async {
    if (game.started) return;
    final store = widget.launcher.store;
    if (store.ringItemCount(item) > 0) {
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
    await store.addRingItem(item);
    if (!mounted) return;
    _sounds.play(Sfx.coin);
    setState(() {
      _adItemUsed = true;
      _picked.add(item);
    });
  }

  /// 丟出第一個圈圈時用掉選好的道具。
  void _useItems() {
    final store = widget.launcher.store;
    final use = [
      for (final it in _picked)
        if (store.ringItemCount(it) > 0) it
    ];
    _picked.clear();
    _used
      ..clear()
      ..addAll(use);
    if (use.isEmpty) return;
    for (final it in use) {
      unawaited(store.consumeRingItem(it));
    }
    game.useItems(
      extraRings: use.contains(RingItem.extraRings) ? RingItem.extraCount : 0,
      toleranceScale: use.contains(RingItem.bigRing) ? RingItem.bigScale : null,
    );
    var y = 92.0;
    for (final it in use) {
      _pop(it.usedText, Point(RingTossGame.width / 2, y));
      y -= 12;
    }
  }

  Widget _itemRow() => Row(
        children: [
          for (final (i, item) in RingItem.values.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: BoothItemChip(
                id: 'ring_item_${item.name}',
                emoji: item.emoji,
                label: item.label,
                count: widget.launcher.store.ringItemCount(item),
                picked: _picked.contains(item),
                canAd: widget.launcher.store.ringItemCount(item) == 0 && !_adItemUsed,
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
    for (final l in game.tick(dt)) {
      _landed(l);
    }
    if (game.isEnded && !_closing) _finish();
    _frame.value++;
  }

  Color _colorOf(int n) => _skin.colorOf(n);

  void _fling(DragEndDetails d) {
    if (_closing || game.isEnded || game.flying.isNotEmpty) return;
    final v = d.velocity.pixelsPerSecond;
    if (-v.dy < RingTossScreen.minSpeed) return;
    final starting = !game.started;
    if (starting) _useItems();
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

  Future<void> _onBack() async {
    if (_closing) return;
    // 玩到一半：先問一下，確認框開著時遊戲暫停
    if (game.started && !game.isEnded) {
      _ticker.muted = true;
      final leave = await confirmLeaveBooth(context, scored: game.won.isNotEmpty);
      if (!mounted) return;
      _ticker.muted = false;
      if (!leave || _closing || game.isEnded) return;
    }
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
      ranked: _used.isEmpty,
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
      _fullHint = boothFullHint(widget.launcher.store, GameBooth.rings);
      _ringed.clear();
      _dropped.clear();
      _pops.clear();
      _thrown = 0;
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
                BoothTopBar(title: l10n.street07, coins: game.coins, onBack: _onBack,
                    onBoard: widget.launcher.leaderboards.available
                        ? () => widget.launcher.leaderboards.show(Leaderboard.rings)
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
                  label: l10n.ringRings,
                  value: '${game.ringsLeft}',
                  // 圈圈多（圈圈袋、加購）時整排縮小放得下
                  left: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        for (var i = 0; i < game.totalRings; i++)
                          // 丟掉的圈圈留一個空凹槽
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: i < game.ringsLeft
                                ? RingIcon(color: _colorOf(_thrown + i))
                                : CustomPaint(size: const Size(38, 38), painter: _RingSlotPainter()),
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

  Widget _playArea(Size area) {
    _field = Offset.zero & area;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const ValueKey('ring_field'),
            behavior: HitTestBehavior.opaque,
            // 用一般拖曳：垂直拖曳放開時只給上下速度，左右永遠是 0，會只能往正前方丟
            onPanEnd: _fling,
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
            child: _fullHint ? BoothHint(lines: [l10n.ring01, l10n.ring02, l10n.ring03]) : BoothHintPill(l10n.ring01),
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
  final top = field.top + field.height * 0.15;
  final h = field.height * 0.83;
  return Offset(field.center.dx + (p.x - RingTossGame.width / 2) / RingTossGame.width * field.width * f,
      top + p.y / RingTossGame.depth * h);
}

/// 越後面越小（後排 0.62 倍）。
double depthScale(double y) => 0.62 + 0.38 * (y / RingTossGame.depth).clamp(0.0, 1.0);

/// 底部木板上用掉的圈圈留下的空凹槽。
class _RingSlotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCenter(center: size.center(Offset.zero), width: size.width * 0.8, height: size.height * 0.6);
    canvas.drawOval(r, Paint()..color = const Color(0xFF2E1A0C));
    canvas.drawOval(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFF6B3F1C));
  }

  @override
  bool shouldRepaint(_RingSlotPainter old) => false;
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
    // 大圈圈道具：圈圈畫大一點
    final big = g.toleranceScale;

    _stage(canvas, size, at);

    // 地上沒套中的圈圈（在獎品後面的先畫）
    final items = <(double, void Function())>[];
    for (final d in dropped()) {
      items.add((d.at.y, () => paintRing(canvas, at(d.at), 4.2 * big * unit * depthScale(d.at.y), d.color, flat: 0.32)));
    }
    for (final t in g.targets) {
      final s = 8.2 * unit * depthScale(t.at.y) * (t.prize == RingPrize.jackpot ? 0.8 : 1);
      items.add((
        t.at.y,
        () {
          final base = at(t.at);
          if (t.prize == RingPrize.jackpot) {
            canvas.drawCircle(base - Offset(0, s * 0.8), s * 1.3, Paint()..color = const Color(0x55F2C230));
          }
          paintPrize(canvas, base, s, t.look);
          final c = ringed()[t];
          if (c != null) paintRing(canvas, base + Offset(0, s * 0.1), s * 0.95 * big, c, flat: 0.36);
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
      final s = 4.4 * big * unit * (1.15 - (1.15 - depthScale(r.to.y)) * t);
      paintRing(canvas, p, s, flyingColor(i), flat: 0.3 + 0.12 * sin(t * pi * 3).abs());
    }
    // 手上還沒丟的那一個
    final next = nextColor();
    if (next != null) paintRing(canvas, at(RingTossGame.origin), 5.2 * big * unit, next, flat: 0.45);
  }

  /// 背景：上面紅布幔、木頭後牆和燈籠、兩邊木欄、紅地毯階梯（每排獎品一階）、前面木地板和丟的線。
  void _stage(Canvas canvas, Size size, Offset Function(Point<double>) at) {
    final backY = at(Point(0, _steps.first)).dy;
    // 木頭後牆
    final wall = Rect.fromLTRB(0, 0, size.width, backY);
    canvas.drawRect(
        wall,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF5E3A1C), Color(0xFF8A5A30)],
          ).createShader(wall));
    final plank = Paint()
      ..color = const Color(0x553A2410)
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += size.width / 9) {
      canvas.drawLine(Offset(x, 0), Offset(x, backY), plank);
    }
    // 兩個紅燈籠
    for (final fx in [0.24, 0.76]) {
      _lantern(canvas, Offset(size.width * fx, backY * 0.62), size.width * 0.045);
    }

    // 兩邊的木欄：沿著場地斜邊往外
    final railW = size.width * 0.07;
    for (final left in [true, false]) {
      final topIn = at(Point(left ? 0 : RingTossGame.width, _steps.first));
      final botIn = at(Point(left ? 0 : RingTossGame.width, RingTossGame.depth));
      final d = left ? -1.0 : 1.0;
      final rail = Path()
        ..moveTo(topIn.dx, topIn.dy)
        ..lineTo(topIn.dx + d * railW * 0.6, topIn.dy - railW * 0.4)
        ..lineTo(botIn.dx + d * railW * 1.2, botIn.dy)
        ..lineTo(botIn.dx, botIn.dy)
        ..close();
      canvas.drawPath(
          rail,
          Paint()
            ..shader = LinearGradient(
              begin: left ? Alignment.centerLeft : Alignment.centerRight,
              end: left ? Alignment.centerRight : Alignment.centerLeft,
              colors: const [Color(0xFF6B3F1C), Color(0xFFA06A36)],
            ).createShader(rail.getBounds()));
      canvas.drawPath(
          rail,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFF3E2410));
    }

    // 階梯：每一階上面是紅地毯，前面是較深的豎面和木頭包邊；從後面往前畫
    for (var i = 0; i < _steps.length - 1; i++) {
      final top = _steps[i], tread = _treads[i], bottom = _steps[i + 1];
      Path quad(double y0, double y1) {
        final a = at(Point(0, y0)), b = at(Point(RingTossGame.width, y0));
        final c = at(Point(RingTossGame.width, y1)), d = at(Point(0, y1));
        return Path()
          ..moveTo(a.dx, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(c.dx, c.dy)
          ..lineTo(d.dx, d.dy)
          ..close();
      }

      final treadPath = quad(top, tread);
      canvas.drawPath(
          treadPath,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFB8403A), Color(0xFFCB4F45)],
            ).createShader(treadPath.getBounds()));
      final riser = quad(tread, bottom);
      canvas.drawPath(riser, Paint()..color = const Color(0xFF8E2A24));
      // 包邊（階梯邊緣一條木頭）
      canvas.drawLine(at(Point(0, tread)), at(Point(RingTossGame.width, tread)),
          Paint()
            ..color = const Color(0xFFC08A52)
            ..strokeWidth = 2.5);
    }

    // 前面的木地板
    final floorTop = _steps.last;
    final floor = Path()
      ..moveTo(at(Point(0, floorTop)).dx, at(Point(0, floorTop)).dy)
      ..lineTo(at(Point(RingTossGame.width, floorTop)).dx, at(Point(RingTossGame.width, floorTop)).dy)
      ..lineTo(at(const Point(RingTossGame.width, RingTossGame.depth)).dx, size.height)
      ..lineTo(at(const Point(0, RingTossGame.depth)).dx, size.height)
      ..close();
    canvas.drawPath(
        floor,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9A6A3A), Color(0xFFC0925C)],
          ).createShader(floor.getBounds()));
    final seam = Paint()
      ..color = const Color(0x40311A08)
      ..strokeWidth = 1.5;
    for (var x = 0.0; x <= RingTossGame.width; x += 12.5) {
      canvas.drawLine(at(Point(x, floorTop)), at(Point(x, RingTossGame.depth)), seam);
    }
    // 丟的線
    canvas.drawLine(at(const Point(0, 100)), at(const Point(RingTossGame.width, 100)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.75)
          ..strokeWidth = 3);

    // 最上面的紅布幔（波浪下緣、金色流蘇）
    _valance(canvas, size, backY);
  }

  /// 階梯分界（y）：每排獎品一階，獎品放在每階的地毯上。
  static const _steps = [2.0, 24.0, 43.0, 66.0, 90.0];

  /// 每階地毯和前面豎面的分界：獎品那一排往前一點。
  static const _treads = [21.0, 39.0, 61.0, 84.0];

  void _valance(Canvas canvas, Size size, double backY) {
    final h = min(backY * 0.42, size.height * 0.07);
    const n = 5;
    final w = size.width / n;
    final drape = Path()..moveTo(0, 0);
    drape.lineTo(size.width, 0);
    drape.lineTo(size.width, h * 0.7);
    for (var i = n - 1; i >= 0; i--) {
      drape.quadraticBezierTo(w * i + w / 2, h * 1.25, w * i, h * 0.7);
    }
    drape.close();
    canvas.drawPath(drape.shift(const Offset(0, 3)), Paint()..color = const Color(0x66000000));
    canvas.drawPath(
        drape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFB8322A), Color(0xFF8E2620)],
          ).createShader(Rect.fromLTWH(0, 0, size.width, h)));
    // 布的皺褶
    final fold = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 2;
    for (var i = 1; i < n; i++) {
      canvas.drawLine(Offset(w * i, 0), Offset(w * i, h * 0.7), fold);
    }
    // 金色流蘇
    final fringe = Paint()
      ..color = const Color(0xFFE8B84A)
      ..strokeWidth = 1.6;
    for (var i = 0; i < n; i++) {
      for (var k = 0; k <= 16; k++) {
        final t = k / 16;
        final x = w * i + w * t;
        final y = _curveY(t, h);
        canvas.drawLine(Offset(x, y), Offset(x, y + h * 0.22), fringe);
      }
    }
    canvas.drawPath(
        drape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFE8B84A));
  }

  /// 布幔波浪下緣在一段裡的高度（t 從 0 到 1）。
  static double _curveY(double t, double h) {
    // 二次貝茲：兩端 0.7h、中間控制點 1.25h
    final y0 = h * 0.7, y1 = h * 1.25;
    return (1 - t) * (1 - t) * y0 + 2 * (1 - t) * t * y1 + t * t * y0;
  }

  void _lantern(Canvas canvas, Offset c, double r) {
    canvas.drawLine(c - Offset(0, r * 2.2), c - Offset(0, r * 1.1),
        Paint()
          ..color = const Color(0xFF3A2410)
          ..strokeWidth = 1.5);
    canvas.drawCircle(c, r * 2.4, Paint()..color = const Color(0x33FFB347));
    final body = Rect.fromCenter(center: c, width: r * 2, height: r * 2.3);
    canvas.drawOval(body, Paint()..color = const Color(0xFFD9382B));
    canvas.drawOval(
        body.deflate(r * 0.35),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x66FFE08A));
    final cap = Paint()..color = const Color(0xFF3A2410);
    canvas.drawRect(Rect.fromCenter(center: c - Offset(0, r * 1.15), width: r, height: r * 0.3), cap);
    canvas.drawRect(Rect.fromCenter(center: c + Offset(0, r * 1.15), width: r, height: r * 0.3), cap);
    canvas.drawLine(c + Offset(0, r * 1.3), c + Offset(0, r * 2),
        Paint()
          ..color = const Color(0xFFE8B84A)
          ..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant _RingFieldPainter old) => true;
}
