import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/cooking.dart';

/// 做菜畫面用程式畫的圖（試手感用，之後可以換插畫）。座標都以畫布大小比例計算。

/// 雞排的顏色：生的粉米色 → 金黃 → 深褐 → 焦黑。
Color cutletColor(double doneness) {
  const stops = [
    (0.0, Color(0xFFF1D2B2)),
    (0.45, Color(0xFFE9B978)),
    (0.77, Color(0xFFD9952B)),
    (1.0, Color(0xFF8A4A1A)),
    (1.25, Color(0xFF3A2414)),
  ];
  final d = doneness.clamp(0.0, 1.25);
  for (var i = 1; i < stops.length; i++) {
    final (b, cb) = stops[i];
    final (a, ca) = stops[i - 1];
    if (d <= b) return Color.lerp(ca, cb, (d - a) / (b - a))!;
  }
  return stops.last.$2;
}

/// 雞排的形狀（凹凸不平的大片），中心 [c]、寬 [w]。插圖還沒載入時才用。
Path cutletPath(Offset c, double w) {
  final h = w * 0.62;
  final path = Path();
  const n = 14;
  for (var i = 0; i <= n; i++) {
    final a = i / n * 2 * pi;
    // 邊緣起伏，像麵衣
    final wobble = 1 + 0.06 * sin(a * 5) + 0.04 * cos(a * 3 + 1);
    final p = c + Offset(cos(a) * w / 2 * wobble, sin(a) * h / 2 * wobble);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// 載入雞排插圖給做菜畫面用。
Future<ui.Image> loadCookingImage(String asset) async {
  final data = await rootBundle.load(asset);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  return (await codec.getNextFrame()).image;
}

/// 雞排插圖本來就是炸好的金黃色（約熟度 0.77）；生的調淡、調粉，炸過頭越來越黑。
ColorFilter cutletFilter(double doneness) {
  final d = doneness.clamp(0.0, 1.25);
  const golden = 0.77;
  if (d <= golden) {
    final t = d / golden;
    final s = 0.25 + 0.75 * t; // 飽和度
    final k = 0.55 * (1 - t); // 往生肉色靠
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;
    List<double> row(int ch, double target) {
      final m = [lr * (1 - s), lg * (1 - s), lb * (1 - s)];
      m[ch] += s;
      return [for (final v in m) v * (1 - k), 0, k * target];
    }

    return ColorFilter.matrix([
      ...row(0, 246), ...row(1, 214), ...row(2, 196), //
      0, 0, 0, 1, 0,
    ]);
  }
  final t = (d - golden) / (1.25 - golden);
  return ColorFilter.matrix([
    1 - 0.68 * t, 0, 0, 0, 0, //
    0, 1 - 0.78 * t, 0, 0, 0,
    0, 0, 1 - 0.82 * t, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

/// 畫雞排：有插圖用插圖，[squash] 是透視壓扁（從斜上方看油面）。
void _paintCutlet(Canvas canvas, Offset c, double w, double doneness,
    {ui.Image? image, double squash = 1, double angle = 0}) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  canvas.scale(1, squash);
  if (image != null) {
    // 插圖四周有留白，畫大一點讓雞排本體約等於 w
    final side = w * 1.22;
    final dst = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    canvas.drawImageRect(
        image,
        src,
        dst.shift(const Offset(0, 6)),
        Paint()
          ..colorFilter = ColorFilter.mode(Colors.black.withValues(alpha: 0.28), BlendMode.srcIn)
          ..filterQuality = FilterQuality.medium);
    canvas.drawImageRect(
        image,
        src,
        dst,
        Paint()
          ..colorFilter = cutletFilter(doneness)
          ..filterQuality = FilterQuality.medium);
    canvas.restore();
    return;
  }
  final path = cutletPath(Offset.zero, w);
  final color = cutletColor(doneness);
  canvas.drawPath(path.shift(const Offset(0, 4)), Paint()..color = Colors.black.withValues(alpha: 0.25));
  canvas.drawPath(path, Paint()..color = color);
  canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Color.lerp(color, Colors.black, 0.35)!);
  canvas.restore();
}

const _ink = Color(0xFF2B1D18);

Paint _outline([double width = 3]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..color = _ink;

/// 從上方斜看的炸鍋：鐵鍋＋網籃＋油＋雞排。[frying] 時油冒泡、冒熱氣。
class FryerPainter extends CustomPainter {
  FryerPainter({required this.doneness, required this.frying, required this.time, required this.inPot, this.image});

  final double doneness;
  final bool frying;
  final double time;

  /// 雞排下鍋了沒（還沒下鍋懸在鍋子上方）。
  final bool inPot;

  /// 雞排插圖（還沒載入是 null，改用程式畫的）。
  final ui.Image? image;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rx = min(w * 0.42, h * 0.62);
    final ry = rx * 0.66;
    final c = Offset(w / 2, h * 0.56);
    final rim = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);

    // 影子
    canvas.drawOval(rim.translate(0, ry * 0.32).inflate(6),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));

    // 鍋耳（兩側的環）
    for (final side in [-1.0, 1.0]) {
      final ear = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c + Offset(side * (rx + rx * 0.07), ry * 0.02), width: rx * 0.2, height: ry * 0.42),
          Radius.circular(rx * 0.08));
      canvas.drawRRect(ear, _outline(11));
      canvas.drawRRect(
          ear,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..color = const Color(0xFF5B6068));
    }

    // 鍋身（露在鍋口下面的外壁）
    final belly = rim.translate(0, ry * 0.2);
    canvas.drawOval(
        belly,
        Paint()
          ..shader = ui.Gradient.linear(belly.topCenter, belly.bottomCenter,
              const [Color(0xFF555A62), Color(0xFF2A2C31)]));
    canvas.drawOval(belly, _outline());
    // 鍋口
    canvas.drawOval(
        rim,
        Paint()
          ..shader = ui.Gradient.linear(rim.topLeft, rim.bottomRight,
              const [Color(0xFF9AA0A8), Color(0xFF5E636B), Color(0xFF8A9098)], const [0, 0.55, 1]));
    canvas.drawOval(rim, _outline());
    final bowl = rim.deflate(rx * 0.06);
    canvas.drawOval(bowl, Paint()..color = const Color(0xFF2C2E33));

    // 網籃
    final basket = bowl.deflate(rx * 0.04);
    final oil = Rect.fromLTRB(basket.left + 4, basket.top + basket.height * 0.12, basket.right - 4, basket.bottom - 4);
    canvas.save();
    canvas.clipPath(Path()..addOval(basket));
    canvas.drawOval(basket, Paint()..color = const Color(0xFF6E5A3A));
    _paintMesh(canvas, basket, 0.55);
    // 油（半透明，看得到底下的網）
    canvas.drawOval(
        oil,
        Paint()
          ..shader = ui.Gradient.radial(oil.center - Offset(0, oil.height * 0.1), oil.width * 0.55, const [
            Color(0xEEFFD45E),
            Color(0xE6E9A632),
            Color(0xDD9C5A12),
          ], const [
            0,
            0.7,
            1
          ]));
    canvas.restore();
    canvas.drawOval(
        basket,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFFC9CED6));
    // 油面反光
    canvas.drawArc(
        oil.deflate(oil.height * 0.12),
        pi * 1.08,
        pi * 0.3,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.5));

    final r = Random(11);
    if (inPot) {
      canvas.save();
      canvas.clipPath(Path()..addOval(oil));
      final bob = frying ? sin(time * 5) * 1.5 : 0.0;
      final cc = oil.center + Offset(0, bob);
      _paintCutlet(canvas, cc, oil.width * 0.66, doneness, image: image, squash: 0.7, angle: -0.06);
      if (frying) {
        // 雞排四周和油面上滋滋冒的油泡
        for (var i = 0; i < 40; i++) {
          final phase = (time * (1.3 + r.nextDouble()) + r.nextDouble()) % 1;
          final a = r.nextDouble() * 2 * pi;
          final ring = 0.28 + r.nextDouble() * 0.2;
          final p = cc + Offset(cos(a) * oil.width * ring, sin(a) * oil.height * (ring + 0.04));
          final radius = 2 + 5 * phase;
          canvas.drawCircle(p, radius, Paint()..color = const Color(0xFFFFF4C8).withValues(alpha: 0.45 * (1 - phase)));
          canvas.drawCircle(
              p,
              radius,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.4
                ..color = Colors.white.withValues(alpha: 0.85 * (1 - phase)));
        }
        // 閃光
        for (var i = 0; i < 5; i++) {
          final tw = (sin(time * 4 + i * 2.1) + 1) / 2;
          final p = cc + Offset((r.nextDouble() - 0.5) * oil.width * 0.8, (r.nextDouble() - 0.5) * oil.height * 0.8);
          _sparkle(canvas, p, 3 + 5 * tw, Colors.white.withValues(alpha: 0.85 * tw));
        }
      }
      canvas.restore();
      if (frying) {
        // 熱氣
        final steam = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
        for (var i = 0; i < 4; i++) {
          final phase = (time * 0.6 + i / 4) % 1;
          final x = rim.left + rx * 2 * (0.2 + 0.2 * i);
          final y = rim.top + ry * 0.2 - 70 * phase;
          final path = Path()..moveTo(x, y + 40);
          path.cubicTo(x + 14 * sin(time * 2 + i), y + 28, x - 14 * sin(time * 2 + i), y + 12, x, y);
          canvas.drawPath(path, steam..color = Colors.white.withValues(alpha: 0.4 * (1 - phase)));
        }
      }
    } else {
      // 還沒下鍋：生雞排懸在油鍋上方，油面有影子
      final lift = 6 * sin(time * 2.5);
      canvas.drawOval(Rect.fromCenter(center: oil.center, width: oil.width * 0.5, height: oil.height * 0.32),
          Paint()
            ..color = Colors.black.withValues(alpha: 0.22)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      _paintCutlet(canvas, oil.center - Offset(0, ry * 0.75 + lift), oil.width * 0.55, 0,
          image: image, squash: 0.72, angle: -0.06);
    }
  }

  /// 網籃的鐵絲網。
  static void _paintMesh(Canvas canvas, Rect area, double alpha) {
    final wire = Paint()
      ..strokeWidth = 1.2
      ..color = const Color(0xFFD8DDE3).withValues(alpha: alpha);
    const gap = 9.0;
    for (var x = area.left; x <= area.right; x += gap) {
      canvas.drawLine(Offset(x, area.top), Offset(x, area.bottom), wire);
    }
    for (var y = area.top; y <= area.bottom; y += gap * 0.7) {
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), wire);
    }
  }

  static void _sparkle(Canvas canvas, Offset p, double r, Color color) {
    final path = Path()
      ..moveTo(p.dx, p.dy - r)
      ..quadraticBezierTo(p.dx, p.dy, p.dx + r, p.dy)
      ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + r)
      ..quadraticBezierTo(p.dx, p.dy, p.dx - r, p.dy)
      ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(FryerPainter old) =>
      old.doneness != doneness || old.frying != frying || old.time != time || old.inPot != inPot || old.image != image;
}

/// 木框量表：外面一圈木頭框，裡面是分格的色條，[zones] 是要發光的區間。
/// 炸雞排的熟度和搖飲料都用這個。
class WoodMeterPainter extends CustomPainter {
  WoodMeterPainter({
    required this.value,
    required this.colors,
    this.goodZone,
    this.perfectZone,
    this.glow = 0,
    this.fill = false,
  });

  /// 熟度量表：0～1.1 的雞排顏色分格，標出不錯/完美區間。
  factory WoodMeterPainter.doneness(double doneness, {double glow = 0}) {
    const full = 1.1;
    return WoodMeterPainter(
      value: doneness / full,
      colors: [for (var i = 0; i < 10; i++) cutletColor(full * (i + 0.5) / 10)],
      goodZone: (FryRules.goodFrom / full, FryRules.goodTo / full),
      perfectZone: (FryRules.perfectFrom / full, FryRules.perfectTo / full),
      glow: glow,
    );
  }

  /// 指針位置 0～1。
  final double value;

  /// 色條分格的顏色（由左到右）。
  final List<Color> colors;
  final (double, double)? goodZone;
  final (double, double)? perfectZone;

  /// 完美區間的發光強弱 0～1（做動畫用）。
  final double glow;

  /// true 時色條只填到 [value]（像進度條），不畫指針。
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height / 2));
    // 木框
    canvas.drawRRect(frame.shift(const Offset(0, 3)), Paint()..color = Colors.black.withValues(alpha: 0.35));
    canvas.drawRRect(
        frame,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height),
              const [Color(0xFFD9A066), Color(0xFFA8693A), Color(0xFF7B4724)], const [0, 0.5, 1]));
    // 木紋
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF6A3B1C).withValues(alpha: 0.35);
    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.2 + 0.3 * i);
      canvas.drawLine(Offset(size.height * 0.5, y), Offset(size.width - size.height * 0.5, y + (i.isEven ? 1 : -1)), grain);
    }
    canvas.drawRRect(frame, _outline(2.5));

    // 裡面的色條
    final inset = size.height * 0.22;
    final track = frame.deflate(inset);
    final t = track.outerRect;
    canvas.drawRRect(track, Paint()..color = const Color(0xFF241A2E));
    canvas.save();
    canvas.clipRRect(track);
    final n = colors.length;
    final segW = t.width / n;
    for (var i = 0; i < n; i++) {
      final seg = Rect.fromLTWH(t.left + segW * i, t.top, segW + 0.5, t.height);
      if (fill && t.left + segW * i >= t.left + t.width * value.clamp(0.0, 1.0)) break;
      final right = fill ? min(seg.right, t.left + t.width * value.clamp(0.0, 1.0)) : seg.right;
      canvas.drawRect(Rect.fromLTRB(seg.left, seg.top, right, seg.bottom), Paint()..color = colors[i]);
    }
    // 上半部亮一點，像有光澤
    canvas.drawRect(Rect.fromLTWH(t.left, t.top, t.width, t.height * 0.45),
        Paint()..color = Colors.white.withValues(alpha: 0.18));
    double x(double v) => t.left + t.width * v.clamp(0.0, 1.0);
    if (goodZone case (final a, final b)) {
      canvas.drawRect(Rect.fromLTRB(x(a), t.top, x(b), t.bottom), Paint()..color = Colors.white.withValues(alpha: 0.14));
    }
    if (perfectZone case (final a, final b)) {
      final z = Rect.fromLTRB(x(a), t.top, x(b), t.bottom);
      canvas.drawRect(z, Paint()..color = Color.lerp(const Color(0xFF4FD67E), const Color(0xFF8CFFB0), glow)!);
    }
    canvas.restore();
    if (perfectZone case (final a, final b)) {
      // 完美區間兩側的亮線＋外光
      final z = Rect.fromLTRB(x(a), t.top, x(b), t.bottom);
      canvas.drawRect(
          z.inflate(2),
          Paint()
            ..color = const Color(0xFF6CF0A4).withValues(alpha: 0.35 + 0.3 * glow)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      final edge = Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFE6FFEE);
      canvas.drawLine(Offset(z.left, t.top - 2), Offset(z.left, t.bottom + 2), edge);
      canvas.drawLine(Offset(z.right, t.top - 2), Offset(z.right, t.bottom + 2), edge);
    }
    canvas.drawRRect(
        track,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFF3A2418));

    if (!fill) {
      // 指針：上方白色三角＋直線
      final px = x(value);
      canvas.drawLine(Offset(px, t.top - 1), Offset(px, t.bottom + 1),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round);
      final tip = Path()
        ..moveTo(px, frame.top + 4)
        ..lineTo(px - 10, frame.top - 12)
        ..lineTo(px + 10, frame.top - 12)
        ..close();
      canvas.drawPath(tip, Paint()..color = Colors.white);
      canvas.drawPath(tip, _outline(2));
    }
  }

  @override
  bool shouldRepaint(WoodMeterPainter old) => old.value != value || old.glow != glow || old.fill != fill;
}

/// 撒胡椒粉：紙袋裡的雞排，上面左右擺的胡椒罐；撒中的地方留下胡椒點。
class PepperPainter extends CustomPainter {
  PepperPainter(
      {required this.doneness, required this.position, required this.spots, required this.puff, this.image});

  final double doneness;
  final ui.Image? image;

  /// 胡椒罐位置 -1～1。
  final double position;

  /// 撒過的位置（-1～1）和有沒有撒中。
  final List<({double at, bool hit})> spots;

  /// 剛撒下去的粉霧 0～1（0 沒有）。
  final double puff;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final cutletC = Offset(w / 2, size.height * 0.66);
    final cutletW = w * 0.5;
    // 紙袋
    final bag = Rect.fromCenter(center: cutletC + Offset(0, cutletW * 0.32), width: cutletW * 1.15, height: cutletW * 0.55);
    canvas.drawRRect(RRect.fromRectAndRadius(bag, const Radius.circular(6)), Paint()..color = const Color(0xFFE8D7B5));
    _paintCutlet(canvas, cutletC, cutletW, doneness, image: image, squash: 0.8);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(bag.left, bag.center.dy - 6, bag.right, bag.bottom), const Radius.circular(6)),
        Paint()..color = const Color(0xFFF3E6C8));
    // 撒中的範圍提示（雞排正上方）
    final travel = w * 0.38;
    final zone = Rect.fromCenter(
        center: Offset(w / 2, size.height * 0.2), width: travel * 2 * PepperRules.hitWithin, height: 8);
    canvas.drawRRect(RRect.fromRectAndRadius(zone, const Radius.circular(4)),
        Paint()..color = const Color(0xFF6CF0A4).withValues(alpha: 0.6));
    // 胡椒點
    final r = Random(3);
    for (final s in spots) {
      final cx = w / 2 + s.at * travel;
      for (var i = 0; i < 14; i++) {
        final p = Offset(cx + (r.nextDouble() - 0.5) * 34, cutletC.dy + (r.nextDouble() - 0.5) * (s.hit ? 30 : 10) +
            (s.hit ? 0 : cutletW * 0.5));
        canvas.drawCircle(p, 1.6, Paint()..color = s.hit ? const Color(0xFF3A2A1A) : const Color(0xFF9A8A7A));
      }
    }
    // 胡椒罐
    final sx = w / 2 + position * travel;
    final top = size.height * 0.04;
    canvas.save();
    canvas.translate(sx, top + 40);
    canvas.rotate(pi * (0.85 + 0.05 * puff));
    final body = RRect.fromRectAndRadius(const Rect.fromLTWH(-20, -40, 40, 62), const Radius.circular(10));
    canvas.drawRRect(body, Paint()..color = const Color(0xFFF4F1EA));
    canvas.drawRRect(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF8A7F70));
    canvas.drawRect(const Rect.fromLTWH(-20, -14, 40, 16), Paint()..color = const Color(0xFFD44A3C));
    final cap = RRect.fromRectAndRadius(const Rect.fromLTWH(-17, 20, 34, 14), const Radius.circular(5));
    canvas.drawRRect(cap, Paint()..color = const Color(0xFF9AA0A8));
    canvas.restore();
    // 粉霧
    if (puff > 0) {
      final fog = Paint()..color = const Color(0xFF5A4A3A).withValues(alpha: 0.5 * puff);
      for (var i = 0; i < 18; i++) {
        final t = 1 - puff;
        canvas.drawCircle(Offset(sx + (r.nextDouble() - 0.5) * 30, top + 84 + t * (cutletC.dy - top - 84) * r.nextDouble()),
            1.8, fog);
      }
    }
  }

  @override
  bool shouldRepaint(PepperPainter old) => true;
}

/// 飲料杯：杯子、紅色刻度線、倒進去的飲料；[shake] 時封好膜、左右搖。
class DrinkPainter extends CustomPainter {
  DrinkPainter({
    required this.level,
    required this.color,
    required this.pouring,
    required this.time,
    this.pearls = false,
    this.sealed = false,
    this.shake = 0,
  });

  /// 水位 0～1（1 是杯口）。
  final double level;
  final Color color;
  final bool pouring;
  final double time;

  /// 珍珠奶茶杯底有珍珠。
  final bool pearls;
  final bool sealed;

  /// 搖晃的量 0～1。
  final double shake;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final cupTop = size.height * 0.22;
    final cupBottom = size.height * 0.92;
    final topW = w * 0.46;
    final bottomW = w * 0.34;
    final cx = w / 2;
    canvas.save();
    if (sealed) {
      // 搖杯：繞杯底左右晃
      canvas.translate(cx, cupBottom);
      canvas.rotate(sin(time * 22) * 0.18 * shake);
      canvas.translate(-cx, -cupBottom);
    }
    final cup = Path()
      ..moveTo(cx - topW / 2, cupTop)
      ..lineTo(cx + topW / 2, cupTop)
      ..lineTo(cx + bottomW / 2, cupBottom)
      ..lineTo(cx - bottomW / 2, cupBottom)
      ..close();
    canvas.drawPath(cup, Paint()..color = Colors.white.withValues(alpha: 0.16));
    double widthAt(double y) => bottomW + (topW - bottomW) * (cupBottom - y) / (cupBottom - cupTop);
    double yAt(double l) => cupBottom - (cupBottom - cupTop) * l;
    // 飲料
    canvas.save();
    canvas.clipPath(cup);
    final surface = yAt(min(level, 1.0));
    var wavy = Path()..moveTo(0, cupBottom + 4);
    for (var x = 0.0; x <= w; x += 6) {
      wavy.lineTo(x, surface + (pouring || sealed ? sin(x / 14 + time * 12) * 3 : 0));
    }
    wavy
      ..lineTo(w, cupBottom + 4)
      ..close();
    if (level > 0) canvas.drawPath(wavy, Paint()..color = color);
    if (pearls) {
      final pearl = Paint()..color = const Color(0xFF2B1A12);
      final r = Random(5);
      for (var i = 0; i < 22; i++) {
        final y = cupBottom - 10 - r.nextDouble() * 34;
        final half = widthAt(y) / 2 - 10;
        canvas.drawCircle(Offset(cx + (r.nextDouble() * 2 - 1) * half, y + (sealed ? sin(time * 20 + i) * 4 * shake : 0)),
            7, pearl);
      }
    }
    canvas.restore();
    canvas.drawPath(
        cup,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: 0.85));
    // 刻度線
    if (!sealed) {
      final ly = yAt(PourRules.line);
      final half = widthAt(ly) / 2;
      canvas.drawLine(Offset(cx - half - 12, ly), Offset(cx + half + 12, ly),
          Paint()
            ..color = const Color(0xFFFF5A4A)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round);
    } else {
      // 封膜和吸管
      canvas.drawRect(Rect.fromLTWH(cx - topW / 2 - 3, cupTop - 6, topW + 6, 8), Paint()..color = const Color(0xFFFFD25A));
      canvas.drawLine(Offset(cx + 10, cupTop - 70), Offset(cx + 2, cupTop + 30),
          Paint()
            ..color = const Color(0xFF3FA57A)
            ..strokeWidth = 10
            ..strokeCap = StrokeCap.round);
    }
    canvas.restore();
    // 倒的水柱和壺
    if (!sealed) {
      final spout = Offset(cx + topW * 0.12, size.height * 0.06);
      final pot = RRect.fromRectAndRadius(Rect.fromLTWH(spout.dx, spout.dy - 26, 86, 44), const Radius.circular(12));
      canvas.save();
      canvas.translate(spout.dx, spout.dy);
      canvas.rotate(pouring ? -0.45 : -0.1);
      canvas.translate(-spout.dx, -spout.dy);
      canvas.drawRRect(pot, Paint()..color = const Color(0xFFB8C2CC));
      canvas.drawRRect(
          pot,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFF6E7A86));
      canvas.restore();
      if (pouring) {
        canvas.drawLine(spout + const Offset(-4, 6), Offset(spout.dx - 4, surface),
            Paint()
              ..color = color
              ..strokeWidth = 9
              ..strokeCap = StrokeCap.round);
      }
    }
  }

  @override
  bool shouldRepaint(DrinkPainter old) => true;
}

/// 搖飲料的量表：木框進度條，黃到綠。
WoodMeterPainter shakeMeterPainter(double value) => WoodMeterPainter(
      value: value,
      colors: [for (var i = 0; i < 10; i++) Color.lerp(const Color(0xFFFFD25A), const Color(0xFF6CF0A4), i / 9)!],
      fill: true,
    );
