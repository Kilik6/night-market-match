import 'dart:math';

import 'package:flutter/material.dart';

import '../game/balloon_game.dart';
import '../game/balloon_shop.dart';
import '../game/pinball_shop.dart';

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

/// 套圈圈獎品有幾種樣子。
const prizeLooks = 10;

/// 一個獎品，底座中心在 [base]，[s] 是大小（後排小）。[look] 決定畫哪一種。
void paintPrize(Canvas canvas, Offset base, double s, int look) {
  // 底座：圓木墩（側面深色、上面淺色）
  final disc = Rect.fromCenter(center: base + Offset(0, s * 0.02), width: s * 1.7, height: s * 0.42);
  canvas.drawOval(disc.translate(0, s * 0.16), Paint()..color = const Color(0xFF6B3F1C));
  canvas.drawRect(Rect.fromLTRB(disc.left, disc.center.dy, disc.right, disc.center.dy + s * 0.16),
      Paint()..color = const Color(0xFF6B3F1C));
  canvas.drawOval(disc, Paint()..color = const Color(0xFFC08A52));
  canvas.drawOval(
      disc.deflate(s * 0.12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(0.8, s * 0.03)
        ..color = const Color(0x557A4A24));
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = max(0.8, s * 0.045)
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xFF4A2E1A);
  final top = base - Offset(0, s * 0.05);
  final ink = Paint()..color = const Color(0xFF2A1A14);
  final blush = Paint()..color = const Color(0x55FF6F8A);
  final shine = Paint()..color = Colors.white.withValues(alpha: 0.55);

  // 填色加外框
  void fill(Path p, Paint paint) {
    canvas.drawPath(p, paint);
    canvas.drawPath(p, outline);
  }

  Path oval(Offset c, double w, double h) => Path()..addOval(Rect.fromCenter(center: c, width: w, height: h));
  Paint shade(Color light, Color dark, Rect r) => Paint()
    ..shader = RadialGradient(center: const Alignment(-0.4, -0.5), radius: 0.9, colors: [light, dark]).createShader(r);
  // 豆豆眼（有反光）
  void eye(Offset c, double r) {
    canvas.drawCircle(c, r, ink);
    canvas.drawCircle(c - Offset(r * 0.35, r * 0.35), r * 0.38, Paint()..color = Colors.white);
  }

  switch (look % prizeLooks) {
    case 0 || 4 || 7: // 汽水瓶（4 是彈珠汽水）
      final (light, dark) = switch (look % prizeLooks) {
        0 => (const Color(0xFF8FD89C), const Color(0xFF2E8A47)),
        4 => (const Color(0xFFBFE6FF), const Color(0xFF4A9AD6)),
        _ => (const Color(0xFFFFB36B), const Color(0xFFD9611E)),
      };
      final ramune = look % prizeLooks == 4;
      final w = s * 0.32, neck = s * 0.12;
      final bottle = Path()
        ..moveTo(top.dx - w, top.dy - s * 0.04)
        ..quadraticBezierTo(top.dx - w, top.dy, top.dx - w + s * 0.05, top.dy)
        ..lineTo(top.dx + w - s * 0.05, top.dy)
        ..quadraticBezierTo(top.dx + w, top.dy, top.dx + w, top.dy - s * 0.04)
        ..lineTo(top.dx + w, top.dy - s * 0.88)
        ..quadraticBezierTo(top.dx + w, top.dy - s * 1.12, top.dx + neck, top.dy - s * 1.28);
      if (ramune) {
        // 彈珠汽水的瓶頸有一個凹進去的地方卡彈珠
        bottle
          ..quadraticBezierTo(top.dx + neck * 0.4, top.dy - s * 1.36, top.dx + neck, top.dy - s * 1.44)
          ..lineTo(top.dx + neck, top.dy - s * 1.58);
      } else {
        bottle.lineTo(top.dx + neck, top.dy - s * 1.58);
      }
      bottle.lineTo(top.dx - neck, top.dy - s * 1.58);
      if (ramune) {
        bottle
          ..lineTo(top.dx - neck, top.dy - s * 1.44)
          ..quadraticBezierTo(top.dx - neck * 0.4, top.dy - s * 1.36, top.dx - neck, top.dy - s * 1.28);
      } else {
        bottle.lineTo(top.dx - neck, top.dy - s * 1.28);
      }
      bottle
        ..quadraticBezierTo(top.dx - w, top.dy - s * 1.12, top.dx - w, top.dy - s * 0.88)
        ..close();
      final r = bottle.getBounds();
      canvas.drawPath(
          bottle,
          Paint()
            ..shader = LinearGradient(colors: [dark, light, light, dark], stops: const [0, 0.35, 0.55, 1])
                .createShader(r));
      // 標籤
      canvas.save();
      canvas.clipPath(bottle);
      final label = Rect.fromLTWH(r.left, top.dy - s * 0.72, r.width, s * 0.3);
      canvas.drawRect(label, Paint()..color = ramune ? Colors.white.withValues(alpha: 0.85) : const Color(0xFFFFF6E0));
      canvas.drawRect(Rect.fromLTWH(r.left, label.center.dy - s * 0.04, r.width, s * 0.08),
          Paint()..color = ramune ? const Color(0xFF4A9AD6) : dark);
      canvas.restore();
      if (ramune) canvas.drawCircle(Offset(top.dx, top.dy - s * 1.36), s * 0.08, Paint()..color = const Color(0xFFE8F6FF));
      canvas.drawPath(bottle, outline);
      // 玻璃反光
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(top.dx - w * 0.7, top.dy - s * 0.95, s * 0.07, s * 0.2),
              Radius.circular(s * 0.04)),
          shine);
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(top.dx - w * 0.7, top.dy - s * 0.38, s * 0.07, s * 0.26),
              Radius.circular(s * 0.04)),
          shine);
      // 瓶蓋
      final cap = RRect.fromRectAndRadius(
          Rect.fromLTWH(top.dx - neck * 1.2, top.dy - s * 1.7, neck * 2.4, s * 0.14), Radius.circular(s * 0.03));
      canvas.drawRRect(cap, Paint()..color = ramune ? const Color(0xFF3C7FC0) : const Color(0xFFD94A3A));
      canvas.drawRRect(cap, outline);
    case 1 || 5: // 禮物盒：前面＋上面（立體），十字緞帶和蝴蝶結
      final red = look % prizeLooks == 1;
      final face = red ? const Color(0xFFE5473B) : const Color(0xFF5B78D6);
      final faceDark = red ? const Color(0xFFB8322A) : const Color(0xFF3F59B0);
      final faceLight = red ? const Color(0xFFF2736A) : const Color(0xFF8DA2EC);
      const gold = Color(0xFFF2C230);
      const goldDark = Color(0xFFC0901A);
      final w = s * 0.5, h = s * 0.78, d = s * 0.16;
      final front = Rect.fromLTRB(top.dx - w, top.dy - h, top.dx + w, top.dy);
      final lid = Path()
        ..moveTo(front.left, front.top)
        ..lineTo(front.left + d, front.top - d)
        ..lineTo(front.right + d * 0.2, front.top - d)
        ..lineTo(front.right, front.top)
        ..close();
      canvas.drawRect(
          front,
          Paint()
            ..shader = LinearGradient(colors: [faceLight, face, faceDark], stops: const [0, 0.5, 1])
                .createShader(front));
      canvas.drawPath(lid, Paint()..color = faceLight);
      // 緞帶
      canvas.drawRect(Rect.fromLTWH(top.dx - s * 0.08, front.top, s * 0.16, h), Paint()..color = gold);
      canvas.drawRect(Rect.fromLTWH(front.left, front.top + h * 0.42, w * 2, s * 0.12), Paint()..color = gold);
      canvas.drawLine(Offset(top.dx + s * 0.08, front.top), Offset(top.dx + s * 0.08, front.bottom),
          Paint()
            ..color = goldDark
            ..strokeWidth = max(0.6, s * 0.03));
      final lidRibbon = Path()
        ..moveTo(top.dx - s * 0.08, front.top)
        ..lineTo(top.dx - s * 0.08 + d * 0.6, front.top - d)
        ..lineTo(top.dx + s * 0.08 + d * 0.6, front.top - d)
        ..lineTo(top.dx + s * 0.08, front.top)
        ..close();
      canvas.drawPath(lidRibbon, Paint()..color = gold);
      canvas.drawRect(front, outline);
      canvas.drawPath(lid, outline);
      // 蝴蝶結：兩個圈＋結
      final knot = Offset(top.dx + d * 0.3, front.top - d * 0.6);
      for (final sx in [-1.0, 1.0]) {
        final loop = Path()
          ..moveTo(knot.dx, knot.dy)
          ..cubicTo(knot.dx + sx * s * 0.42, knot.dy - s * 0.38, knot.dx + sx * s * 0.5, knot.dy + s * 0.05,
              knot.dx, knot.dy)
          ..close();
        fill(loop, Paint()..color = gold);
        canvas.drawLine(knot, knot + Offset(sx * s * 0.2, s * 0.22),
            outline..strokeWidth = max(1.2, s * 0.08));
        outline.strokeWidth = max(0.8, s * 0.045);
      }
      fill(oval(knot, s * 0.16, s * 0.14), Paint()..color = goldDark);
    case 2: // 小熊玩偶：坐著，有手腳、耳朵、嘴巴
      const fur = Color(0xFFC08A55), furDark = Color(0xFF8A5A2E), cream = Color(0xFFF3DDBA);
      final body = top - Offset(0, s * 0.36);
      final head = top - Offset(0, s * 0.98);
      // 腳
      for (final sx in [-1.0, 1.0]) {
        fill(oval(top + Offset(sx * s * 0.3, -s * 0.1), s * 0.32, s * 0.26), Paint()..color = fur);
        canvas.drawOval(
            Rect.fromCenter(center: top + Offset(sx * s * 0.3, -s * 0.1), width: s * 0.17, height: s * 0.14),
            Paint()..color = cream);
      }
      fill(oval(body, s * 0.78, s * 0.66),
          shade(const Color(0xFFDDA872), furDark, Rect.fromCenter(center: body, width: s * 0.78, height: s * 0.66)));
      canvas.drawOval(Rect.fromCenter(center: body + Offset(0, s * 0.06), width: s * 0.42, height: s * 0.36),
          Paint()..color = cream);
      // 手
      for (final sx in [-1.0, 1.0]) {
        fill(oval(body + Offset(sx * s * 0.36, -s * 0.05), s * 0.22, s * 0.34), Paint()..color = fur);
      }
      // 耳朵
      for (final sx in [-1.0, 1.0]) {
        final e = head + Offset(sx * s * 0.3, -s * 0.28);
        fill(oval(e, s * 0.26, s * 0.26), Paint()..color = fur);
        canvas.drawCircle(e, s * 0.07, Paint()..color = const Color(0xFFE9B9A0));
      }
      fill(oval(head, s * 0.8, s * 0.7),
          shade(const Color(0xFFDDA872), furDark, Rect.fromCenter(center: head, width: s * 0.8, height: s * 0.7)));
      fill(oval(head + Offset(0, s * 0.12), s * 0.34, s * 0.26), Paint()..color = cream);
      canvas.drawOval(
          Rect.fromCenter(center: head + Offset(0, s * 0.06), width: s * 0.12, height: s * 0.08), ink);
      for (final sx in [-1.0, 1.0]) {
        eye(head + Offset(sx * s * 0.17, -s * 0.06), s * 0.05);
        canvas.drawCircle(head + Offset(sx * s * 0.27, s * 0.08), s * 0.06, blush);
      }
      canvas.drawArc(Rect.fromCenter(center: head + Offset(0, s * 0.13), width: s * 0.12, height: s * 0.08), 0.2, pi - 0.4,
          false, outline);
    case 3: // 小鴨：圓身體、翹尾巴、翅膀、橘嘴
      const yellow = Color(0xFFFFE066), yellowDark = Color(0xFFE5A91E);
      final bc = top - Offset(0, s * 0.32);
      // 翹起來的小尾巴＋圓身體
      final body = Path()
        ..moveTo(bc.dx - s * 0.3, bc.dy - s * 0.12)
        ..lineTo(bc.dx - s * 0.56, bc.dy - s * 0.3)
        ..quadraticBezierTo(bc.dx - s * 0.6, bc.dy + s * 0.02, bc.dx - s * 0.36, bc.dy + s * 0.12)
        ..close()
        ..addOval(Rect.fromCenter(center: bc + Offset(s * 0.02, s * 0.02), width: s * 0.86, height: s * 0.56));
      body.fillType = PathFillType.nonZero;
      final bodyFill = Path.combine(PathOperation.union, Path()..addPath(body, Offset.zero), Path());
      fill(bodyFill, shade(yellow, yellowDark, bodyFill.getBounds()));
      final wing = Path()
        ..moveTo(bc.dx - s * 0.22, bc.dy - s * 0.05)
        ..quadraticBezierTo(bc.dx + s * 0.05, bc.dy - s * 0.12, bc.dx + s * 0.12, bc.dy + s * 0.08)
        ..quadraticBezierTo(bc.dx - s * 0.1, bc.dy + s * 0.18, bc.dx - s * 0.22, bc.dy - s * 0.05)
        ..close();
      fill(wing, Paint()..color = yellowDark.withValues(alpha: 0.8));
      final head = bc + Offset(s * 0.18, -s * 0.5);
      fill(oval(head, s * 0.56, s * 0.52), shade(yellow, yellowDark, Rect.fromCircle(center: head, radius: s * 0.28)));
      final beak = Path()
        ..moveTo(head.dx + s * 0.2, head.dy - s * 0.02)
        ..quadraticBezierTo(head.dx + s * 0.5, head.dy, head.dx + s * 0.2, head.dy + s * 0.12)
        ..close();
      fill(beak, Paint()..color = const Color(0xFFF08A3C));
      eye(head + Offset(s * 0.08, -s * 0.06), s * 0.05);
      canvas.drawCircle(head + Offset(s * 0.02, s * 0.1), s * 0.06, blush);
    case 6: // 小豬撲滿：圓肚子、耳朵、豬鼻、小腳、投幣孔、捲尾巴
      const pink = Color(0xFFFFC2D1), pinkDark = Color(0xFFE07C98);
      final bc = top - Offset(0, s * 0.42);
      for (final dx in [-0.3, -0.05, 0.18, 0.38]) {
        fill(
            Path()
              ..addRRect(RRect.fromRectAndRadius(
                  Rect.fromLTWH(bc.dx + s * dx - s * 0.07, top.dy - s * 0.2, s * 0.14, s * 0.2),
                  Radius.circular(s * 0.04))),
            Paint()..color = pinkDark);
      }
      canvas.drawArc(Rect.fromCenter(center: bc + Offset(-s * 0.6, -s * 0.05), width: s * 0.16, height: s * 0.16), 0,
          pi * 1.5, false, outline..color = pinkDark);
      outline.color = const Color(0xFF4A2E1A);
      fill(oval(bc, s * 1.08, s * 0.78), shade(pink, pinkDark, Rect.fromCenter(center: bc, width: s * 1.08, height: s * 0.78)));
      // 耳朵
      fill(
          Path()
            ..moveTo(bc.dx + s * 0.08, bc.dy - s * 0.3)
            ..lineTo(bc.dx + s * 0.2, bc.dy - s * 0.52)
            ..lineTo(bc.dx + s * 0.3, bc.dy - s * 0.28)
            ..close(),
          Paint()..color = pinkDark);
      // 鼻子
      final nose = bc + Offset(s * 0.5, s * 0.02);
      fill(oval(nose, s * 0.2, s * 0.24), Paint()..color = const Color(0xFFF59AB0));
      for (final dy in [-0.05, 0.05]) {
        canvas.drawOval(Rect.fromCenter(center: nose + Offset(0, s * dy), width: s * 0.05, height: s * 0.04),
            Paint()..color = const Color(0xFF9A3A55));
      }
      eye(bc + Offset(s * 0.26, -s * 0.1), s * 0.045);
      canvas.drawCircle(bc + Offset(s * 0.22, s * 0.12), s * 0.07, blush);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(center: bc + Offset(-s * 0.12, -s * 0.33), width: s * 0.26, height: s * 0.05),
              Radius.circular(s * 0.02)),
          Paint()..color = const Color(0xFF8A3A50));
      canvas.drawOval(Rect.fromCenter(center: bc + Offset(-s * 0.2, -s * 0.15), width: s * 0.2, height: s * 0.1), shine);
    case 8: // 招財貓：白身體、紅項圈、金鈴鐺、舉一隻手
      const white = Color(0xFFFFFBF2), shadow = Color(0xFFE2D6C2);
      final bc = top - Offset(0, s * 0.34);
      fill(oval(bc, s * 0.8, s * 0.7), shade(white, shadow, Rect.fromCenter(center: bc, width: s * 0.8, height: s * 0.7)));
      // 舉起來的手
      fill(oval(bc + Offset(s * 0.36, -s * 0.5), s * 0.2, s * 0.34), Paint()..color = white);
      final head = top - Offset(0, s * 0.96);
      for (final sx in [-1.0, 1.0]) {
        final ear = Path()
          ..moveTo(head.dx + sx * s * 0.36, head.dy - s * 0.06)
          ..lineTo(head.dx + sx * s * 0.32, head.dy - s * 0.42)
          ..lineTo(head.dx + sx * s * 0.08, head.dy - s * 0.26)
          ..close();
        fill(ear, Paint()..color = white);
        canvas.drawPath(
            Path()
              ..moveTo(head.dx + sx * s * 0.3, head.dy - s * 0.14)
              ..lineTo(head.dx + sx * s * 0.3, head.dy - s * 0.34)
              ..lineTo(head.dx + sx * s * 0.15, head.dy - s * 0.24)
              ..close(),
            Paint()..color = const Color(0xFFF5A3B5));
      }
      fill(oval(head, s * 0.84, s * 0.68), shade(white, shadow, Rect.fromCenter(center: head, width: s * 0.84, height: s * 0.68)));
      // 花斑
      canvas.drawOval(Rect.fromCenter(center: head + Offset(-s * 0.22, -s * 0.18), width: s * 0.22, height: s * 0.16),
          Paint()..color = const Color(0xFFF2A030));
      for (final sx in [-1.0, 1.0]) {
        canvas.drawArc(Rect.fromCenter(center: head + Offset(sx * s * 0.16, -s * 0.02), width: s * 0.14, height: s * 0.1),
            pi + 0.3, pi - 0.6, false, outline);
        canvas.drawCircle(head + Offset(sx * s * 0.26, s * 0.1), s * 0.06, blush);
      }
      canvas.drawCircle(head + Offset(0, s * 0.06), s * 0.035, Paint()..color = const Color(0xFFE5737F));
      // 項圈和鈴鐺
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: head + Offset(0, s * 0.34), width: s * 0.6, height: s * 0.09),
              Radius.circular(s * 0.04)),
          Paint()..color = const Color(0xFFD9382B));
      fill(oval(head + Offset(0, s * 0.42), s * 0.14, s * 0.14), Paint()..color = const Color(0xFFF2C230));
      // 金幣
      fill(oval(bc + Offset(0, s * 0.08), s * 0.26, s * 0.32), Paint()..color = const Color(0xFFF2C230));
    case 9: // 小兔子：長耳朵（粉紅內耳）、圓臉、坐著
      const fur = Color(0xFFF1E4D3), furDark = Color(0xFFCDB89C);
      final bc = top - Offset(0, s * 0.3);
      fill(oval(bc, s * 0.72, s * 0.6), shade(fur, furDark, Rect.fromCenter(center: bc, width: s * 0.72, height: s * 0.6)));
      for (final sx in [-1.0, 1.0]) {
        fill(oval(top + Offset(sx * s * 0.22, -s * 0.06), s * 0.26, s * 0.16), Paint()..color = fur);
      }
      final head = top - Offset(0, s * 0.82);
      for (final sx in [-1.0, 1.0]) {
        final e = head + Offset(sx * s * 0.14, -s * 0.48);
        fill(oval(e, s * 0.2, s * 0.56), Paint()..color = fur);
        canvas.drawOval(Rect.fromCenter(center: e + Offset(0, s * 0.03), width: s * 0.09, height: s * 0.38),
            Paint()..color = const Color(0xFFF5B3C3));
      }
      fill(oval(head, s * 0.66, s * 0.56), shade(fur, furDark, Rect.fromCenter(center: head, width: s * 0.66, height: s * 0.56)));
      for (final sx in [-1.0, 1.0]) {
        eye(head + Offset(sx * s * 0.14, -s * 0.02), s * 0.045);
        canvas.drawCircle(head + Offset(sx * s * 0.22, s * 0.1), s * 0.06, blush);
      }
      canvas.drawCircle(head + Offset(0, s * 0.08), s * 0.035, Paint()..color = const Color(0xFFE5737F));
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
void paintMarble(Canvas canvas, Offset c, double r, {MarbleSkin? skin}) {
  final look = skin ?? marbleSkins.first;
  final rect = Rect.fromCircle(center: c, radius: r);
  canvas.drawCircle(c + Offset(r * 0.15, r * 0.25), r, Paint()..color = const Color(0x55000000));
  if (look.rainbow) {
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = const SweepGradient(colors: [
            Color(0xFFFF6B6B),
            Color(0xFFFFC94A),
            Color(0xFF6BD66B),
            Color(0xFF4AB8FF),
            Color(0xFFB57BFF),
            Color(0xFFFF6B6B),
          ]).createShader(rect));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            colors: [Colors.white.withValues(alpha: 0.9), Colors.white.withValues(alpha: 0), Colors.black26],
            stops: const [0, 0.5, 1],
          ).createShader(rect));
  } else {
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(center: const Alignment(-0.35, -0.4), colors: look.colors, stops: const [0, 0.4, 1])
              .createShader(rect));
  }
  final swirl = look.swirl;
  if (swirl != null) {
    // 彈珠裡面的一條彩色花紋
    canvas.drawArc(
        rect.deflate(r * 0.3),
        pi * 0.15,
        pi * 1.1,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.28
          ..strokeCap = StrokeCap.round
          ..color = swirl.withValues(alpha: 0.85));
    canvas.drawCircle(c - Offset(r * 0.35, r * 0.4), r * 0.2, Paint()..color = Colors.white.withValues(alpha: 0.8));
  }
}

/// 結算視窗旁邊的彈珠貼紙。
class MarbleSticker extends StatelessWidget {
  const MarbleSticker({super.key, this.size = 60, this.skin});
  final double size;
  final MarbleSkin? skin;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarbleStickerPainter(skin));
}

class _MarbleStickerPainter extends CustomPainter {
  _MarbleStickerPainter(this.skin);
  final MarbleSkin? skin;

  @override
  void paint(Canvas canvas, Size size) =>
      paintMarble(canvas, Offset(size.width / 2, size.height / 2), size.width * 0.3, skin: skin);

  @override
  bool shouldRepaint(_MarbleStickerPainter old) => old.skin != skin;
}

/// 商店、道具列用的小圈圈圖示。
class RingIcon extends StatelessWidget {
  const RingIcon({super.key, required this.color, this.size = 38});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _RingIconPainter(color));
}

class _RingIconPainter extends CustomPainter {
  _RingIconPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      paintRing(canvas, size.center(Offset.zero), size.width * 0.4, color, flat: 0.75);

  @override
  bool shouldRepaint(_RingIconPainter old) => old.color != color;
}
