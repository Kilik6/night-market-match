import 'dart:math';

import 'package:flutter/material.dart';

import '../game/balloon_game.dart';
import '../game/balloon_shop.dart';

/// 射氣球、套圈圈、彈珠台用到的小圖（全部用畫的）。

// ── 射氣球 ──────────────────────────────

Color balloonColor(BalloonKind kind) => switch (kind) {
      BalloonKind.red => const Color(0xFFE5473B),
      BalloonKind.blue => const Color(0xFF3F8FD6),
      BalloonKind.green => const Color(0xFF3FAE5A),
      BalloonKind.purple => const Color(0xFF8B6BD6),
      BalloonKind.gold => const Color(0xFFF2C230),
      BalloonKind.star => const Color(0xFFFF8FB8),
      BalloonKind.bomb => const Color(0xFF34303A),
      BalloonKind.freeze => const Color(0xFF8FDDF2),
      BalloonKind.firework => const Color(0xFFFF7A2F),
      BalloonKind.double2 => const Color(0xFFE04FC8),
      BalloonKind.magnet => const Color(0xFFB7C0CA),
      BalloonKind.big => const Color(0xFFFF9F1C),
      BalloonKind.mini => const Color(0xFF1FC2A7),
      BalloonKind.chameleon => const Color(0xFFE5473B),
      BalloonKind.ink => const Color(0xFF1E3A8A),
    };

/// 一顆氣球：圓身體、亮面、底下打結、一小段線。[r] 是半徑。
/// [mark] 是畫在身上的記號（變色氣球用目前的顏色畫身體、用 chameleon 畫記號）；[cracked] 是大氣球射裂了。
void paintBalloon(Canvas canvas, Offset c, double r, BalloonKind kind, {BalloonKind? mark, bool cracked = false}) {
  final color = balloonColor(kind);
  final dark = Color.lerp(color, Colors.black, 0.35)!;
  // 線
  final string = Path()
    ..moveTo(c.dx, c.dy + r * 1.12)
    ..quadraticBezierTo(c.dx + r * 0.25, c.dy + r * 1.45, c.dx, c.dy + r * 1.75);
  canvas.drawPath(
      string,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1, r * 0.09)
        ..color = const Color(0xFF6B4A2A));
  // 結
  final knot = Path()
    ..moveTo(c.dx - r * 0.16, c.dy + r * 1.16)
    ..lineTo(c.dx + r * 0.16, c.dy + r * 1.16)
    ..lineTo(c.dx, c.dy + r * 0.98)
    ..close();
  canvas.drawPath(knot, Paint()..color = dark);
  // 身體（上面圓、下面稍微尖）
  final body = Path()
    ..moveTo(c.dx, c.dy + r * 1.02)
    ..cubicTo(c.dx - r * 0.75, c.dy + r * 0.9, c.dx - r * 1.05, c.dy + r * 0.25, c.dx - r, c.dy - r * 0.15)
    ..cubicTo(c.dx - r * 0.95, c.dy - r * 0.8, c.dx - r * 0.5, c.dy - r * 1.05, c.dx, c.dy - r * 1.05)
    ..cubicTo(c.dx + r * 0.5, c.dy - r * 1.05, c.dx + r * 0.95, c.dy - r * 0.8, c.dx + r, c.dy - r * 0.15)
    ..cubicTo(c.dx + r * 1.05, c.dy + r * 0.25, c.dx + r * 0.75, c.dy + r * 0.9, c.dx, c.dy + r * 1.02)
    ..close();
  canvas.drawPath(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.45),
          radius: 0.95,
          colors: [Color.lerp(color, Colors.white, 0.35)!, color, dark],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.1)));
  canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1, r * 0.1)
        ..color = Color.lerp(dark, Colors.black, 0.3)!);
  // 亮面
  canvas.drawOval(Rect.fromCenter(center: c + Offset(-r * 0.38, -r * 0.45), width: r * 0.34, height: r * 0.55),
      Paint()..color = Colors.white.withValues(alpha: 0.7));
  final m = mark ?? kind;
  if (m == BalloonKind.star) _paintStar(canvas, c + Offset(0, r * 0.05), r * 0.5, Colors.white);
  final white = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = max(1.2, r * 0.13);
  switch (m) {
    case BalloonKind.freeze:
      // 雪花：三條線交叉，末端小分岔
      for (var i = 0; i < 3; i++) {
        final a = i * pi / 3 + pi / 2;
        final d = Offset(cos(a), sin(a)) * r * 0.5;
        canvas.drawLine(c - d, c + d, white);
        for (final e in [c + d, c - d]) {
          final back = (c - e) * 0.35;
          canvas.drawLine(e + back, e + back + Offset(-back.dy, back.dx) * 0.6, white);
          canvas.drawLine(e + back, e + back + Offset(back.dy, -back.dx) * 0.6, white);
        }
      }
    case BalloonKind.firework:
      // 煙火：中間一點、八條放射線
      canvas.drawCircle(c, r * 0.1, Paint()..color = Colors.white);
      for (var i = 0; i < 8; i++) {
        final a = i * pi / 4;
        final u = Offset(cos(a), sin(a));
        canvas.drawLine(
            c + u * r * 0.25, c + u * r * 0.55, white..color = i.isEven ? Colors.white : const Color(0xFFFFE066));
      }
    case BalloonKind.double2:
      _paintLabel(canvas, c, r, '×2', Colors.white);
    case BalloonKind.magnet:
      // U 形磁鐵：紅色身體、白色兩端
      final u = Path()
        ..moveTo(c.dx - r * 0.38, c.dy - r * 0.42)
        ..lineTo(c.dx - r * 0.38, c.dy + r * 0.02)
        ..arcToPoint(Offset(c.dx + r * 0.38, c.dy + r * 0.02), radius: Radius.circular(r * 0.38), clockwise: false)
        ..lineTo(c.dx + r * 0.38, c.dy - r * 0.42);
      canvas.drawPath(
          u,
          Paint()
            ..color = const Color(0xFFD63A2F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.24);
      for (final x in [-0.38, 0.38]) {
        canvas.drawRect(Rect.fromCenter(center: c + Offset(r * x, -r * 0.42), width: r * 0.26, height: r * 0.2),
            Paint()..color = Colors.white);
      }
    case BalloonKind.big:
      _paintLabel(canvas, c, r, cracked ? '1' : '2', Colors.white);
    case BalloonKind.chameleon:
      // 變色：一圈彩色小點
      const dots = [Color(0xFFE5473B), Color(0xFF3F8FD6), Color(0xFFF2C230), Color(0xFF3FAE5A), Color(0xFF8B6BD6)];
      for (var i = 0; i < 5; i++) {
        final a = -pi / 2 + i * 2 * pi / 5;
        canvas.drawCircle(c + Offset(cos(a), sin(a)) * r * 0.42, r * 0.15, Paint()..color = Colors.white);
        canvas.drawCircle(c + Offset(cos(a), sin(a)) * r * 0.42, r * 0.1, Paint()..color = dots[i]);
      }
    case BalloonKind.ink:
      // 墨滴
      final drop = Path()
        ..moveTo(c.dx, c.dy - r * 0.5)
        ..quadraticBezierTo(c.dx + r * 0.42, c.dy + r * 0.05, c.dx, c.dy + r * 0.42)
        ..quadraticBezierTo(c.dx - r * 0.42, c.dy + r * 0.05, c.dx, c.dy - r * 0.5)
        ..close();
      canvas.drawPath(drop, Paint()..color = Colors.white);
    default:
  }
  if (cracked) {
    // 裂痕
    final crack = Path()
      ..moveTo(c.dx + r * 0.1, c.dy - r * 0.95)
      ..lineTo(c.dx - r * 0.15, c.dy - r * 0.55)
      ..lineTo(c.dx + r * 0.2, c.dy - r * 0.3)
      ..lineTo(c.dx - r * 0.05, c.dy + r * 0.05);
    canvas.drawPath(
        crack,
        Paint()
          ..color = const Color(0xFF5A2E00)
          ..style = PaintingStyle.stroke
          ..strokeWidth = max(1, r * 0.08));
  }
  if (m == BalloonKind.gold) {
    final tp = TextPainter(
      text: TextSpan(
          text: '\$',
          style: TextStyle(color: const Color(0xFF9A6A00), fontSize: r * 0.95, fontWeight: FontWeight.w900)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2 - r * 0.05));
  }
}

void _paintLabel(Canvas canvas, Offset c, double r, String text, Color color) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: TextStyle(color: color, fontSize: r * 0.85, fontWeight: FontWeight.w900)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2 + r * 0.05));
}

void _paintStar(Canvas canvas, Offset c, double r, Color color) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final a = -pi / 2 + i * pi / 5;
    final rr = i.isEven ? r : r * 0.45;
    final p = c + Offset(cos(a), sin(a)) * rr;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  canvas.drawPath(path..close(), Paint()..color = color);
}

/// 一支飛鏢，尖端在 [tip]、往上指；[len] 是長度。[stuck] 是插在牆上（短一點、斜一點）。
/// [skin] 是飛鏢造型（沒給是預設的經典紅鏢）。
void paintDart(Canvas canvas, Offset tip, double len, {double opacity = 1, bool stuck = false, DartSkin? skin}) {
  final look = skin ?? dartSkins.first;
  canvas.save();
  canvas.translate(tip.dx, tip.dy);
  if (stuck) canvas.rotate(0.35);
  final w = len * 0.12;
  final a = opacity.clamp(0.0, 1.0);
  Color c(Color color) => color.withValues(alpha: color.a * a);
  // 火焰尾巴（畫在最後面）
  if (look.flame) {
    final flame = Path()
      ..moveTo(-w * 1.4, len * 0.92)
      ..quadraticBezierTo(-w * 1.8, len * 1.22, 0, len * 1.38)
      ..quadraticBezierTo(w * 1.8, len * 1.22, w * 1.4, len * 0.92)
      ..close();
    canvas.drawPath(flame, Paint()..color = c(const Color(0xFFFF7A2F)));
    final core = Path()
      ..moveTo(-w * 0.7, len * 0.95)
      ..quadraticBezierTo(-w * 0.8, len * 1.15, 0, len * 1.25)
      ..quadraticBezierTo(w * 0.8, len * 1.15, w * 0.7, len * 0.95)
      ..close();
    canvas.drawPath(core, Paint()..color = c(const Color(0xFFFFD43B)));
  }
  // 針
  canvas.drawLine(
      Offset.zero,
      Offset(0, len * 0.25),
      Paint()
        ..color = c(look.tip)
        ..strokeWidth = max(1, w * 0.4));
  // 桿
  final shaft = Rect.fromLTWH(-w / 2, len * 0.22, w, len * 0.5);
  canvas.drawRRect(RRect.fromRectAndRadius(shaft, Radius.circular(w / 2)), Paint()..color = c(look.shaft));
  if (look.id == 'bamboo') {
    // 竹節
    final node = Paint()
      ..color = c(const Color(0xFF8A6A3A))
      ..strokeWidth = max(0.8, w * 0.25);
    for (final f in [0.38, 0.55]) {
      canvas.drawLine(Offset(-w / 2, len * f), Offset(w / 2, len * f), node);
    }
  }
  // 羽毛：一個顏色就整片，好幾個顏色畫成條紋
  final fin = Path()
    ..moveTo(0, len * 0.62)
    ..lineTo(-w * 2, len)
    ..lineTo(0, len * 0.9)
    ..lineTo(w * 2, len)
    ..close();
  if (look.fins.length == 1) {
    canvas.drawPath(fin, Paint()..color = c(look.fins.first));
  } else {
    canvas.save();
    canvas.clipPath(fin);
    final top = len * 0.62, step = (len - top) / look.fins.length;
    for (final (i, color) in look.fins.indexed) {
      canvas.drawRect(Rect.fromLTWH(-w * 2, top + step * i, w * 4, step + 0.5), Paint()..color = c(color));
    }
    canvas.restore();
  }
  canvas.restore();
}

/// 下面剩幾支飛鏢的小圖示、商店裡的飛鏢造型預覽。
class DartIconPainter extends CustomPainter {
  const DartIconPainter({this.skin});

  final DartSkin? skin;

  @override
  void paint(Canvas canvas, Size size) {
    // 火焰尾巴比較長，留位置給它
    final len = (size.height - 4) / ((skin?.flame ?? false) ? 1.38 : 1);
    paintDart(canvas, Offset(size.width / 2, 2), len, skin: skin);
  }

  @override
  bool shouldRepaint(DartIconPainter old) => old.skin?.id != skin?.id;
}

/// 結算視窗旁邊的氣球貼紙。
class BalloonSticker extends StatelessWidget {
  const BalloonSticker(this.kind, {super.key, this.size = 70, this.turns = 0});
  final BalloonKind kind;
  final double size;
  final double turns;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: turns * 2 * pi,
        child: CustomPaint(
          size: Size.square(size),
          painter: _BalloonStickerPainter(kind),
        ),
      );
}

class _BalloonStickerPainter extends CustomPainter {
  _BalloonStickerPainter(this.kind);
  final BalloonKind kind;

  @override
  void paint(Canvas canvas, Size size) =>
      paintBalloon(canvas, Offset(size.width / 2, size.height * 0.4), size.width * 0.28, kind);

  @override
  bool shouldRepaint(_BalloonStickerPainter old) => old.kind != kind;
}

// ── 套圈圈 ──────────────────────────────

/// 圈圈的顏色（輪流）。
const ringColors = [Color(0xFFE5473B), Color(0xFF3F8FD6), Color(0xFFF2C230), Color(0xFF3FAE5A), Color(0xFFFF8FB8)];

/// 一個圈圈（從斜上方看是扁的橢圓）；[rx] 是橫的半徑。
void paintRing(Canvas canvas, Offset c, double rx, Color color, {double flat = 0.42}) {
  final rect = Rect.fromCenter(center: c, width: rx * 2, height: rx * 2 * flat);
  final w = rx * 0.28;
  canvas.drawOval(
      rect.shift(Offset(0, w * 0.35)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = Color.lerp(color, Colors.black, 0.4)!);
  canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = color);
  canvas.drawArc(
      rect.deflate(w * 0.1),
      pi * 1.1,
      pi * 0.5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.3
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.6));
}

/// 一個獎品，底座中心在 [base]，[s] 是大小（後排小）。[look] 決定畫哪一種。
void paintPrize(Canvas canvas, Offset base, double s, int look) {
  // 底座：小木塊
  final block = Rect.fromCenter(center: base + Offset(0, s * 0.12), width: s * 1.5, height: s * 0.32);
  canvas.drawRRect(RRect.fromRectAndRadius(block, Radius.circular(s * 0.06)), Paint()..color = const Color(0xFF8C5A2B));
  canvas.drawRRect(RRect.fromRectAndRadius(block.translate(0, -s * 0.06).inflate(-s * 0.02), Radius.circular(s * 0.06)),
      Paint()..color = const Color(0xFFB07A44));
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(1, s * 0.06)
    ..color = const Color(0xFF3A2414);
  final top = base - Offset(0, s * 0.05);
  switch (look % 8) {
    case 0 || 4 || 7: // 汽水瓶
      final color = switch (look % 8) {
        0 => const Color(0xFF59B36B),
        4 => const Color(0xFF4FA3E0),
        _ => const Color(0xFFF08A3C)
      };
      final bottle = Path()
        ..moveTo(top.dx - s * 0.32, top.dy)
        ..lineTo(top.dx - s * 0.32, top.dy - s * 0.9)
        ..quadraticBezierTo(top.dx - s * 0.32, top.dy - s * 1.15, top.dx - s * 0.12, top.dy - s * 1.3)
        ..lineTo(top.dx - s * 0.12, top.dy - s * 1.55)
        ..lineTo(top.dx + s * 0.12, top.dy - s * 1.55)
        ..lineTo(top.dx + s * 0.12, top.dy - s * 1.3)
        ..quadraticBezierTo(top.dx + s * 0.32, top.dy - s * 1.15, top.dx + s * 0.32, top.dy - s * 0.9)
        ..lineTo(top.dx + s * 0.32, top.dy)
        ..close();
      canvas.drawPath(bottle, Paint()..color = color);
      canvas.drawRect(
          Rect.fromLTWH(top.dx - s * 0.32, top.dy - s * 0.75, s * 0.64, s * 0.3), Paint()..color = Colors.white);
      canvas.drawPath(bottle, outline);
      canvas.drawRect(Rect.fromLTWH(top.dx - s * 0.14, top.dy - s * 1.65, s * 0.28, s * 0.12),
          Paint()..color = const Color(0xFFE5473B));
    case 1 || 5: // 禮物盒
      final color = look % 8 == 1 ? const Color(0xFFE5473B) : const Color(0xFF6C7BD9);
      final box = Rect.fromLTWH(top.dx - s * 0.5, top.dy - s * 0.85, s, s * 0.85);
      canvas.drawRect(box, Paint()..color = color);
      canvas.drawRect(
          Rect.fromLTWH(top.dx - s * 0.1, box.top, s * 0.2, box.height), Paint()..color = const Color(0xFFF2C230));
      canvas.drawRect(box, outline);
      canvas.drawOval(
          Rect.fromCenter(center: Offset(top.dx - s * 0.18, box.top - s * 0.1), width: s * 0.36, height: s * 0.22),
          Paint()..color = const Color(0xFFF2C230));
      canvas.drawOval(
          Rect.fromCenter(center: Offset(top.dx + s * 0.18, box.top - s * 0.1), width: s * 0.36, height: s * 0.22),
          Paint()..color = const Color(0xFFF2C230));
    case 2: // 小熊玩偶
      const fur = Color(0xFFB9824E);
      final head = top - Offset(0, s * 0.62);
      for (final dx in [-0.36, 0.36]) {
        canvas.drawCircle(head + Offset(s * dx, -s * 0.36), s * 0.17, Paint()..color = fur);
        canvas.drawCircle(head + Offset(s * dx, -s * 0.36), s * 0.17, outline);
      }
      canvas.drawCircle(head, s * 0.5, Paint()..color = fur);
      canvas.drawCircle(head, s * 0.5, outline);
      canvas.drawOval(Rect.fromCenter(center: head + Offset(0, s * 0.15), width: s * 0.42, height: s * 0.3),
          Paint()..color = const Color(0xFFF1D7B0));
      for (final dx in [-0.18, 0.18]) {
        canvas.drawCircle(head + Offset(s * dx, -s * 0.08), s * 0.06, Paint()..color = const Color(0xFF2A1A14));
      }
      canvas.drawCircle(head + Offset(0, s * 0.1), s * 0.06, Paint()..color = const Color(0xFF2A1A14));
    case 3: // 小鴨
      const yellow = Color(0xFFF7D23E);
      final body = Rect.fromCenter(center: top - Offset(0, s * 0.3), width: s * 1.1, height: s * 0.6);
      canvas.drawOval(body, Paint()..color = yellow);
      canvas.drawOval(body, outline);
      final head = top - Offset(-s * 0.18, s * 0.85);
      canvas.drawCircle(head, s * 0.3, Paint()..color = yellow);
      canvas.drawCircle(head, s * 0.3, outline);
      canvas.drawOval(Rect.fromCenter(center: head + Offset(s * 0.32, s * 0.06), width: s * 0.28, height: s * 0.14),
          Paint()..color = const Color(0xFFF08A3C));
      canvas.drawCircle(head + Offset(s * 0.08, -s * 0.05), s * 0.05, Paint()..color = const Color(0xFF2A1A14));
    case 6: // 小豬撲滿
      const pink = Color(0xFFF4A3B8);
      final body = Rect.fromCenter(center: top - Offset(0, s * 0.42), width: s * 1.1, height: s * 0.8);
      canvas.drawOval(body, Paint()..color = pink);
      canvas.drawOval(body, outline);
      canvas.drawOval(
          Rect.fromCenter(center: body.center + Offset(s * 0.42, s * 0.05), width: s * 0.26, height: s * 0.22),
          Paint()..color = const Color(0xFFE98AA2));
      canvas.drawCircle(body.center + Offset(s * 0.18, -s * 0.12), s * 0.05, Paint()..color = const Color(0xFF2A1A14));
      canvas.drawRect(Rect.fromCenter(center: body.topCenter + Offset(0, s * 0.1), width: s * 0.3, height: s * 0.06),
          Paint()..color = const Color(0xFF8A3A50));
  }
}

/// 結算視窗旁邊的圈圈套著獎品貼紙。
class RingSticker extends StatelessWidget {
  const RingSticker(this.look, {super.key, this.size = 70, this.turns = 0});
  final int look;
  final double size;
  final double turns;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: turns * 2 * pi,
        child: CustomPaint(size: Size.square(size), painter: _RingStickerPainter(look)),
      );
}

class _RingStickerPainter extends CustomPainter {
  _RingStickerPainter(this.look);
  final int look;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Offset(size.width / 2, size.height * 0.78);
    paintPrize(canvas, base, size.width * 0.36, look);
    paintRing(canvas, base + Offset(0, size.width * 0.02), size.width * 0.36, ringColors[look % ringColors.length]);
  }

  @override
  bool shouldRepaint(_RingStickerPainter old) => old.look != look;
}

// ── 彈珠台 ──────────────────────────────

/// 一顆彈珠（亮晶晶的玻璃珠）。
void paintMarble(Canvas canvas, Offset c, double r) {
  canvas.drawCircle(c + Offset(r * 0.15, r * 0.25), r, Paint()..color = const Color(0x55000000));
  canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.4),
          colors: [Colors.white, Color(0xFFCFD8E3), Color(0xFF7D8A99)],
          stops: [0, 0.4, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)));
}

/// 結算視窗旁邊的彈珠貼紙。
class MarbleSticker extends StatelessWidget {
  const MarbleSticker({super.key, this.size = 60});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarbleStickerPainter());
}

class _MarbleStickerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) =>
      paintMarble(canvas, Offset(size.width / 2, size.height / 2), size.width * 0.3);

  @override
  bool shouldRepaint(_MarbleStickerPainter old) => false;
}
