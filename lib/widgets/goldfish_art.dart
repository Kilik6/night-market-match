import 'dart:math';

import 'package:flutter/material.dart';

import '../game/fish_shop.dart';
import '../game/goldfish_game.dart';

const _ink = Color(0xFF4A2A1C);

/// 從上面往下看的一隻金魚，頭朝右。[s] 是身體半長（像素），[phase] 是尾巴擺動的相位。
void paintGoldfish(Canvas canvas, FishKind kind, double s, double phase, {int seed = 0}) {
  if (kind == FishKind.turtle) return _paintTurtle(canvas, s, phase);
  final (Color body, Color belly, Color fin) = switch (kind) {
    FishKind.red => (const Color(0xFFF26A2E), const Color(0xFFFFA45C), const Color(0xFFFF9257)),
    FishKind.calico => (const Color(0xFFFFF3E2), const Color(0xFFFFFFFF), const Color(0xFFFFD9BC)),
    FishKind.black => (const Color(0xFF3B3944), const Color(0xFF5B5867), const Color(0xFF57536A)),
    FishKind.gold => (const Color(0xFFFFC928), const Color(0xFFFFEB8A), const Color(0xFFFFE27A)),
    FishKind.silver => (const Color(0xFFC9D3DC), const Color(0xFFF4F8FB), const Color(0xFFDCE4EA)),
    FishKind.guppy => (const Color(0xFF9AA27A), const Color(0xFFD8DCC0), const Color(0xFF4FA3E8)),
    FishKind.pearl => (const Color(0xFFFF8A3D), const Color(0xFFFFE2C4), const Color(0xFFFFB07A)),
    FishKind.lionhead => (const Color(0xFFFFF1E6), const Color(0xFFFFFFFF), const Color(0xFFFFD2C0)),
    FishKind.bubbleEye => (const Color(0xFFFF9A2E), const Color(0xFFFFD08A), const Color(0xFFFFB45C)),
    FishKind.koi => (const Color(0xFFFFFBF4), const Color(0xFFFFFFFF), const Color(0xFFFFF0E4)),
    FishKind.turtle => (const Color(0xFF6E9A3A), const Color(0xFF9CC060), const Color(0xFF6E9A3A)),
  };
  // 身體胖瘦、尾巴大小：銀魚、大肚魚、錦鯉細長，珍珠鱗、獅子頭圓滾滾
  final fat = switch (kind) {
    FishKind.black => 0.62,
    FishKind.silver || FishKind.guppy => 0.38,
    FishKind.koi => 0.4,
    FishKind.pearl => 0.82,
    FishKind.lionhead => 0.7,
    FishKind.bubbleEye => 0.58,
    _ => 0.54,
  };
  final tail = switch (kind) {
    FishKind.silver || FishKind.koi => 0.6,
    FishKind.guppy => 0.9,
    FishKind.pearl => 0.85,
    _ => 1.0,
  };
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.2, s * 0.09)
    ..strokeJoin = StrokeJoin.round
    ..color = kind == FishKind.black ? const Color(0xFF17151F) : _ink;
  final fill = Paint();
  final wag = sin(phase);

  void shape(Path p, Color c) {
    canvas
      ..drawPath(p, fill..color = c)
      ..drawPath(p, outline);
  }

  // 尾巴：兩片大尾鰭，跟著擺動
  canvas
    ..save()
    ..translate(-s * 0.62, 0)
    ..rotate(wag * 0.32)
    ..scale(tail, tail);
  for (final side in [-1.0, 1.0]) {
    shape(
      Path()
        ..moveTo(s * 0.1, 0)
        ..cubicTo(-s * 0.35, side * s * 0.1, -s * 0.7, side * s * 0.85, -s * 1.05, side * s * 0.72)
        ..cubicTo(-s * 1.0, side * s * 0.4, -s * 0.8, side * s * 0.12, -s * 0.72, 0)
        ..close(),
      fin,
    );
  }
  canvas.restore();

  // 兩側胸鰭
  for (final side in [-1.0, 1.0]) {
    canvas
      ..save()
      ..translate(s * 0.22, side * s * 0.42)
      ..rotate(side * (0.55 + wag * 0.16));
    shape(
      Path()
        ..moveTo(s * 0.12, 0)
        ..quadraticBezierTo(-s * 0.1, side * s * 0.5, -s * 0.5, side * s * 0.34)
        ..quadraticBezierTo(-s * 0.4, side * s * 0.06, -s * 0.14, 0)
        ..close(),
      fin,
    );
    canvas.restore();
  }

  // 身體：圓滾滾的水滴形
  final bodyPath = Path()
    ..moveTo(s, 0)
    ..cubicTo(s * 0.95, -s * fat * 1.05, s * 0.1, -s * fat * 1.25, -s * 0.8, 0)
    ..cubicTo(s * 0.1, s * fat * 1.25, s * 0.95, s * fat * 1.05, s, 0)
    ..close();
  canvas
    ..drawPath(bodyPath, fill..color = body)
    ..save()
    ..clipPath(bodyPath);
  if (kind == FishKind.calico) {
    final r = Random(seed);
    for (final c in const [Color(0xFFF26A2E), Color(0xFFF26A2E), Color(0xFF3B3944)]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset((r.nextDouble() * 1.4 - 0.7) * s, (r.nextDouble() - 0.5) * s * 0.8),
          width: s * (0.4 + r.nextDouble() * 0.35),
          height: s * (0.32 + r.nextDouble() * 0.25),
        ),
        fill..color = c,
      );
    }
  }
  if (kind == FishKind.koi) {
    // 紅白錦鯉：背上幾塊大紅斑
    final r = Random(seed + 7);
    for (var k = 0; k < 3; k++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset((0.5 - k * 0.55 + r.nextDouble() * 0.15) * s, (r.nextDouble() - 0.5) * s * 0.3),
          width: s * (0.55 + r.nextDouble() * 0.2),
          height: s * (0.45 + r.nextDouble() * 0.15),
        ),
        fill..color = const Color(0xFFE8391E),
      );
    }
  }
  if (kind == FishKind.pearl) {
    // 珍珠鱗：一顆一顆凸起的白點
    for (var row = -2; row <= 2; row++) {
      for (var col = -3; col <= 2; col++) {
        canvas.drawCircle(Offset(col * s * 0.22 + (row.isOdd ? s * 0.11 : 0), row * s * 0.17), s * 0.065,
            fill..color = const Color(0xCCFFF4E6));
      }
    }
  }
  if (kind == FishKind.lionhead) {
    // 獅子頭：身體有紅斑
    canvas.drawOval(Rect.fromCenter(center: Offset(-s * 0.2, s * 0.08), width: s * 0.8, height: s * 0.6),
        fill..color = const Color(0xFFF2552E));
  }
  if (kind == FishKind.guppy) {
    canvas.drawOval(Rect.fromCenter(center: Offset(-s * 0.1, 0), width: s * 0.5, height: s * 0.32),
        fill..color = const Color(0xFFEFA040));
  }
  // 背上的反光
  canvas
    ..drawOval(Rect.fromCenter(center: Offset(s * 0.12, -s * 0.16), width: s * 0.95, height: s * 0.26),
        fill..color = belly.withValues(alpha: 0.75))
    ..restore()
    ..drawPath(bodyPath, outline);

  if (kind == FishKind.lionhead) {
    // 頭上一團一團的肉瘤
    final wen = Paint()..color = const Color(0xFFF2552E);
    for (final (dx, dy, r) in const [(0.5, -0.26, 0.2), (0.5, 0.26, 0.2), (0.66, 0.0, 0.22), (0.8, -0.18, 0.15), (0.8, 0.18, 0.15), (0.34, 0.0, 0.2)]) {
      canvas
        ..drawCircle(Offset(dx * s, dy * s), r * s, wen)
        ..drawCircle(Offset(dx * s, dy * s), r * s, outline..strokeWidth = max(1.0, s * 0.05));
    }
    outline.strokeWidth = max(1.2, s * 0.09);
  }
  if (kind == FishKind.bubbleEye) {
    // 眼睛下面兩個大水泡，跟著擺動晃
    for (final side in [-1.0, 1.0]) {
      final at = Offset(s * 0.58, side * s * (0.66 + sin(phase * 0.5) * 0.03));
      canvas
        ..drawCircle(at, s * 0.38, fill..color = const Color(0xCCFFE9D0))
        ..drawCircle(at, s * 0.38, outline)
        ..drawCircle(at + Offset(-s * 0.08, -side * s * 0.08), s * 0.08, fill..color = const Color(0xCCFFFFFF));
    }
  }
  if (kind == FishKind.koi) {
    // 兩根鬍鬚
    for (final side in [-1.0, 1.0]) {
      canvas.drawPath(
          Path()
            ..moveTo(s * 0.92, side * s * 0.1)
            ..quadraticBezierTo(s * 1.15, side * s * 0.2, s * 1.1, side * s * 0.36),
          outline);
    }
  }
  // 眼睛：黑金魚是凸眼
  final eye = switch (kind) {
    FishKind.black => s * 0.2,
    FishKind.silver || FishKind.guppy => s * 0.16,
    _ => s * 0.13,
  };
  for (final side in [-1.0, 1.0]) {
    final at = Offset(s * 0.66, side * s * (kind == FishKind.black ? 0.4 : 0.3));
    canvas
      ..drawCircle(at, eye, fill..color = Colors.white)
      ..drawCircle(at, eye, outline)
      ..drawCircle(at + Offset(eye * 0.2, 0), eye * 0.55, fill..color = const Color(0xFF1E1410));
  }
}

/// 小烏龜：從上面看是殼、頭、四隻腳，腳跟著划水。
void _paintTurtle(Canvas canvas, double s, double phase) {
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.2, s * 0.08)
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xFF2E3A16);
  final skin = Paint()..color = const Color(0xFF8DB85A);
  final paddle = sin(phase);
  // 四隻腳：前後交替划
  for (final (x, side, k) in const [(0.45, -1.0, 1.0), (0.45, 1.0, -1.0), (-0.45, -1.0, -1.0), (-0.45, 1.0, 1.0)]) {
    canvas
      ..save()
      ..translate(x * s, side * s * 0.55)
      ..rotate(side * (0.5 + k * paddle * 0.35));
    final leg = Rect.fromCenter(center: Offset(0, side * s * 0.2), width: s * 0.32, height: s * 0.48);
    canvas
      ..drawOval(leg, skin)
      ..drawOval(leg, outline)
      ..restore();
  }
  // 頭和小尾巴
  final head = Rect.fromCenter(center: Offset(s * 0.95, 0), width: s * 0.5, height: s * 0.42);
  canvas
    ..drawOval(head, skin)
    ..drawOval(head, outline);
  for (final side in [-1.0, 1.0]) {
    canvas.drawCircle(Offset(s * 1.06, side * s * 0.1), s * 0.05, Paint()..color = const Color(0xFF1E1410));
  }
  canvas.drawPath(
      Path()
        ..moveTo(-s * 0.7, -s * 0.08)
        ..lineTo(-s * 0.98, 0)
        ..lineTo(-s * 0.7, s * 0.08)
        ..close(),
      skin);
  // 殼：橢圓，中間六角形紋路
  final shell = Rect.fromCenter(center: Offset.zero, width: s * 1.6, height: s * 1.3);
  canvas
    ..drawOval(shell, Paint()..color = const Color(0xFF5E8A2E))
    ..drawOval(shell.deflate(s * 0.1), Paint()..color = const Color(0xFF7BA845));
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1.0, s * 0.05)
    ..color = const Color(0xFF3E6420);
  Path hex(Offset c, double r) {
    final p = Path();
    for (var k = 0; k < 6; k++) {
      final a = k * pi / 3;
      final pt = c + Offset(cos(a) * r, sin(a) * r);
      k == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  canvas.drawPath(hex(Offset.zero, s * 0.28), line);
  for (var k = 0; k < 6; k++) {
    final a = k * pi / 3 + pi / 6;
    canvas.drawLine(Offset(cos(a) * s * 0.25, sin(a) * s * 0.25), Offset(cos(a) * s * 0.62, sin(a) * s * 0.5), line);
  }
  canvas
    ..drawOval(Rect.fromCenter(center: Offset(-s * 0.1, -s * 0.28), width: s * 0.6, height: s * 0.16),
        Paint()..color = const Color(0x55FFFFFF))
    ..drawOval(shell, outline);
}

/// 紙網。[paper] 剩多少紙，[torn] 是已經破了的樣子，[skin] 是網框造型。原點在網子中心，握把往右下。
void paintNet(Canvas canvas, double r,
    {required double paper, bool torn = false, double opacity = 1, NetSkin? skin}) {
  skin ??= netSkins.first;
  final fade = Color.fromRGBO(255, 255, 255, opacity);
  if (opacity < 1) {
    canvas.saveLayer(Rect.fromCircle(center: Offset.zero, radius: r * 3.4), Paint()..color = fade);
  }
  final blue = skin.rim;
  final blueInk = skin.ink;
  final handle = Offset(r * 0.5, r * 0.87);
  final end = Offset(r * 1.35, r * 2.35);
  canvas
    ..drawLine(handle, end, _line(blueInk, r * 0.42))
    ..drawLine(handle, end, _line(blue, r * 0.26));

  final circle = Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
  canvas
    ..save()
    ..clipPath(circle);
  if (torn) {
    // 只剩邊緣一圈破碎的紙
    final hole = Path();
    for (var i = 0; i <= 18; i++) {
      final a = i * 2 * pi / 18;
      final d = r * (i.isEven ? 0.82 : 0.56);
      i == 0 ? hole.moveTo(cos(a) * d, sin(a) * d) : hole.lineTo(cos(a) * d, sin(a) * d);
    }
    canvas.drawPath(
      Path.combine(PathOperation.difference, circle, hole..close()),
      Paint()..color = const Color(0xD9FFFDF5),
    );
  } else {
    // 越濕越透明
    canvas.drawPath(circle, Paint()..color = Color.lerp(const Color(0x59D8ECF5), const Color(0xB3FFFDF5), paper)!);
    final rnd = Random(3);
    final crack = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.2, r * 0.05)
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xCC6E8796);
    // 紙剩七成開始出現裂痕，越來越多越長
    final damage = ((0.7 - paper) / 0.7).clamp(0.0, 1.0);
    for (var i = 0; i < 7; i++) {
      final grow = (damage * 7 - i).clamp(0.0, 1.0);
      if (grow <= 0) break;
      var a = rnd.nextDouble() * 2 * pi;
      var p = Offset(cos(a) * r * 0.2, sin(a) * r * 0.2);
      final path = Path()..moveTo(p.dx, p.dy);
      for (var k = 0; k < 4; k++) {
        a += (rnd.nextDouble() - 0.5) * 1.1;
        p += Offset(cos(a), sin(a)) * r * 0.22 * grow;
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, crack);
    }
  }
  canvas
    ..restore()
    ..drawCircle(Offset.zero, r, _line(blueInk, r * 0.26))
    ..drawCircle(Offset.zero, r, _line(blue, r * 0.15));
  final spots = skin.spots;
  if (spots != null) {
    // 錦鯉框：框上幾塊紅斑
    final spot = _line(spots, r * 0.15)..strokeCap = StrokeCap.butt;
    for (final (a, len) in const [(0.3, 0.7), (1.6, 0.45), (2.6, 0.8), (4.0, 0.5), (5.1, 0.6)]) {
      canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: r), a, len, false, spot);
    }
    canvas.drawLine(Offset(r * 0.5, r * 0.87), Offset(r * 0.9, r * 1.56), _line(spots, r * 0.26));
  }
  if (opacity < 1) canvas.restore();
}

Paint _line(Color c, double w) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..color = c;

/// 剛撈起來（或剛破掉）的紙網，往上抬一下再淡掉。[age] 是過了幾秒。
typedef LiftedNet = ({Point<double> at, double paper, bool torn, double age});

/// 水花。[age] 是過了幾秒。
typedef Ripple = ({Point<double> at, double age});

/// 水盆裡：水、金魚、紙網、水花。
class PoolPainter extends CustomPainter {
  PoolPainter(
      {required this.game,
      required this.time,
      required this.lifted,
      required this.ripples,
      this.skin,
      super.repaint});

  final GoldfishGame game;

  /// 網框造型（null 是經典藍框）。
  final NetSkin? skin;

  /// 畫面開了幾秒，水波用。
  final double Function() time;
  final LiftedNet? Function() lifted;
  final List<Ripple> Function() ripples;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / GoldfishGame.width;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.9,
          colors: [Color(0xFFA6E6F2), Color(0xFF6CC7E2), Color(0xFF3E9CCB)],
          stops: [0, 0.6, 1],
        ).createShader(rect),
    );
    _water(canvas, size, time());

    for (final f in game.fish) {
      final at = Offset(f.at.x, f.at.y) * s;
      void fish() => paintGoldfish(canvas, f.kind, f.kind.size * s, f.phase, seed: f.id);
      // 盆底的影子
      canvas
        ..save()
        ..translate(at.dx + s * 1.4, at.dy + s * 2.6)
        ..rotate(f.heading)
        ..drawOval(Rect.fromCenter(center: Offset.zero, width: f.kind.size * s * 2.3, height: f.kind.size * s * 0.95),
            Paint()..color = const Color(0x33083C5A))
        ..restore();
      if (f.kind == FishKind.gold) {
        canvas.drawCircle(
          at,
          f.kind.size * s * 1.9,
          Paint()
            ..shader = const RadialGradient(colors: [Color(0xB3FFF3A8), Color(0x00FFF3A8)])
                .createShader(Rect.fromCircle(center: at, radius: f.kind.size * s * 1.9)),
        );
      }
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(f.heading);
      fish();
      canvas.restore();
    }

    for (final r in ripples()) {
      final t = (r.age / 0.7).clamp(0.0, 1.0);
      for (final k in [1.0, 0.65]) {
        canvas.drawCircle(Offset(r.at.x, r.at.y) * s, game.netR * s * (0.7 + t * 1.1) * k,
            _line(Colors.white.withValues(alpha: 0.7 * (1 - t)), 2.2));
      }
    }

    _feed(canvas, s);
    final net = game.net;
    if (net != null) {
      canvas
        ..save()
        ..translate(net.x * s, net.y * s);
      paintNet(canvas, game.netR * s, paper: game.paper, skin: skin);
      canvas.restore();
    }
    final up = lifted();
    if (up != null) {
      final t = (up.age / 0.45).clamp(0.0, 1.0);
      canvas
        ..save()
        ..translate(up.at.x * s, up.at.y * s - 26 * Curves.easeOut.transform(t))
        ..scale(1 + 0.15 * t);
      paintNet(canvas, game.netR * s, paper: up.paper, torn: up.torn, opacity: 1 - t * t, skin: skin);
      canvas.restore();
    }
  }

  /// 撒在水面的魚飼料（浮在魚上面、散在網子周圍），最後一秒慢慢化掉。
  void _feed(Canvas canvas, double s) {
    final at = game.feedAt;
    if (at == null || game.feedLeft <= 0) return;
    final fade = game.feedLeft.clamp(0.0, 1.0);
    final rnd = Random(7);
    final dot = Paint()..color = Color.fromRGBO(196, 120, 52, 0.9 * fade);
    final light = Paint()..color = Color.fromRGBO(240, 196, 120, 0.9 * fade);
    for (var i = 0; i < 26; i++) {
      final a = rnd.nextDouble() * 2 * pi;
      final d = game.netR * (0.6 + rnd.nextDouble() * 0.9);
      final p = Offset(at.x + cos(a) * d, at.y + sin(a) * d) * s;
      canvas.drawCircle(p, s * 1.1, i.isEven ? dot : light);
    }
  }

  void _water(Canvas canvas, Size size, double t) {
    final paint = _line(Colors.white.withValues(alpha: 0.28), 2.4);
    for (var i = 0; i < 9; i++) {
      final x = size.width * ((i * 0.37 + 0.12) % 1) + sin(t * 0.6 + i) * 7;
      final y = size.height * ((i * 0.23 + 0.08) % 1) + cos(t * 0.5 + i * 2) * 5;
      final w = 20.0 + (i % 3) * 9;
      canvas.drawPath(
        Path()
          ..moveTo(x - w, y)
          ..quadraticBezierTo(x - w / 2, y - 6, x, y)
          ..quadraticBezierTo(x + w / 2, y + 6, x + w, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(PoolPainter old) => true;
}

/// 裝戰利品的碗：撈到的金魚擠在裡面。
class BowlPainter extends CustomPainter {
  BowlPainter(this.fish);
  final List<FishKind> fish;

  static const _shown = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 2;
    canvas
      ..drawCircle(c + const Offset(0, 3), r, Paint()..color = const Color(0x55000000))
      ..drawCircle(c, r, Paint()..color = const Color(0xFFF2789A))
      ..drawCircle(c, r, _line(const Color(0xFF8C2F4E), 2.5))
      ..drawCircle(c, r * 0.83, Paint()..color = const Color(0xFF8ADAEC))
      ..drawCircle(c, r * 0.83, _line(const Color(0xFF8C2F4E), 1.8));
    final show = fish.length > _shown ? fish.sublist(fish.length - _shown) : fish;
    for (final (i, kind) in show.indexed) {
      final a = i * 2.4;
      final d = r * (show.length == 1 ? 0 : 0.2 + 0.3 * ((i % 3) / 2));
      canvas
        ..save()
        ..translate(c.dx + cos(a) * d, c.dy + sin(a) * d)
        ..rotate(a + 1.9);
      paintGoldfish(canvas, kind, r * 0.27, i.toDouble(), seed: i);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(BowlPainter old) => old.fish.length != fish.length;
}

/// 一隻靜止的金魚貼圖（結算視窗的裝飾）。[size] 是外框邊長，[turns] 是旋轉角度（弧度）。
class FishSticker extends StatelessWidget {
  const FishSticker(this.kind, {super.key, this.size = 76, this.turns = 0});
  final FishKind kind;
  final double size;
  final double turns;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _FishStickerPainter(kind, turns));
}

class _FishStickerPainter extends CustomPainter {
  _FishStickerPainter(this.kind, this.turns);
  final FishKind kind;
  final double turns;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..rotate(turns);
    // 頭朝右、尾巴在左，整隻往右挪一點才會置中
    canvas.translate(size.width * 0.08, 0);
    paintGoldfish(canvas, kind, size.width * 0.3, 0.8, seed: kind.index);
  }

  @override
  bool shouldRepaint(_FishStickerPainter old) => old.kind != kind || old.turns != turns;
}

/// 下面剩幾支紙網的小圖示。
class NetIcon extends StatelessWidget {
  const NetIcon({super.key, required this.torn, this.paper = 1, this.size = 34, this.skin});
  final bool torn;
  final double paper;
  final double size;

  /// 網框造型（null 是經典藍框）。
  final NetSkin? skin;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 1.35), painter: _NetIconPainter(torn, paper, skin));
}

class _NetIconPainter extends CustomPainter {
  _NetIconPainter(this.torn, this.paper, this.skin);
  final bool torn;
  final double paper;
  final NetSkin? skin;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width * 0.36;
    canvas.translate(r * 1.15, r * 1.15);
    paintNet(canvas, r, paper: paper, torn: torn, opacity: torn ? 0.45 : 1, skin: skin);
  }

  @override
  bool shouldRepaint(_NetIconPainter old) => old.torn != torn || old.paper != paper || old.skin != skin;
}

/// 撈到的金魚飛進碗裡。
class FlyingFishPainter extends CustomPainter {
  FlyingFishPainter(this.list, {super.repaint});

  /// 每隻：種類、起點、終點、進度 0～1、起始大小。
  final List<({FishKind kind, Offset from, Offset to, double t, double size, int seed})> Function() list;

  @override
  void paint(Canvas canvas, Size size) {
    for (final f in list()) {
      if (f.t <= 0 || f.t >= 1) continue;
      final t = Curves.easeInOut.transform(f.t);
      final at = Offset.lerp(f.from, f.to, t)! - Offset(0, sin(pi * t) * 70);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(-pi / 2 + t * pi * 1.4);
      paintGoldfish(canvas, f.kind, f.size * (1.25 - 0.6 * t), f.t * 30, seed: f.seed);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(FlyingFishPainter old) => true;
}
