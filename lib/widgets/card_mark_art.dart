import 'dart:math';

import 'package:flutter/material.dart';

import '../game/card_skins.dart';

/// 卡背中間用程式畫的圖案（沒有合適 emoji 的卡背用）：鹹酥雞、電動彈珠台、娃娃機、霓虹愛心。
/// 座標都用 0～1 的比例，照實際大小縮放。
class MarkArtPainter extends CustomPainter {
  const MarkArtPainter(this.art);

  final MarkArt art;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width, size.height);
    switch (art) {
      case MarkArt.friedChicken:
        _friedChicken(canvas);
      case MarkArt.pinball:
        _pinball(canvas);
      case MarkArt.clawMachine:
        _clawMachine(canvas);
      case MarkArt.neonHeart:
        _neonHeart(canvas);
    }
    canvas.restore();
  }

  static Paint _fill(Color c) => Paint()
    ..color = c
    ..isAntiAlias = true;

  static Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  static const _ink = Color(0xFF3A1E12);

  /// 紅白紙杯裝一塊一塊的鹹酥雞，插一支竹籤，點綴九層塔。
  void _friedChicken(Canvas canvas) {
    // 竹籤（在雞塊後面）
    canvas.drawLine(const Offset(0.62, 0.42), const Offset(0.84, 0.02), _line(const Color(0xFFE8C98A), 0.035));
    // 一塊一塊的雞塊：不規則的圓角塊，外圈深一點是酥脆的邊
    const pieces = [
      (0.28, 0.4, 0.16, 0.3),
      (0.5, 0.32, 0.17, -0.4),
      (0.72, 0.41, 0.15, 0.8),
      (0.39, 0.5, 0.16, 1.6),
      (0.61, 0.5, 0.16, 2.4),
    ];
    for (final (x, y, r, a) in pieces) {
      final path = Path();
      for (var k = 0; k < 7; k++) {
        final ang = a + k / 7 * 2 * pi;
        final rr = r * (0.82 + 0.18 * sin(k * 2.3 + a * 3));
        final p = Offset(x + cos(ang) * rr, y + sin(ang) * rr * 0.85);
        k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, _fill(const Color(0xFFC9761E)));
      canvas.drawPath(path, _line(const Color(0xFF8A4A12), 0.018));
      // 亮面和麵衣顆粒
      canvas.drawCircle(Offset(x - r * 0.25, y - r * 0.25), r * 0.32, _fill(const Color(0xFFF0B35A)));
      canvas.drawCircle(Offset(x + r * 0.3, y + r * 0.1), r * 0.1, _fill(const Color(0xFFE09A3E)));
    }
    // 九層塔
    for (final (x, y, a) in [(0.32, 0.3, -0.6), (0.68, 0.32, 0.5), (0.5, 0.45, 0.1)]) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(a);
      canvas.drawOval(const Rect.fromLTWH(-0.05, -0.022, 0.1, 0.044), _fill(const Color(0xFF2E8B3A)));
      canvas.restore();
    }
    // 紙杯：上寬下窄，紅白直條紋
    final cup = Path()
      ..moveTo(0.18, 0.52)
      ..lineTo(0.82, 0.52)
      ..lineTo(0.72, 0.94)
      ..lineTo(0.28, 0.94)
      ..close();
    canvas.save();
    canvas.clipPath(cup);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 1, 1), _fill(const Color(0xFFFFF6E8)));
    // 紅色橫向波浪條紋：一條一條左右起伏
    for (var y = 0.56; y < 0.98; y += 0.1) {
      final band = Path()..moveTo(0.1, y);
      for (var x = 0.1; x <= 0.9; x += 0.01) {
        band.lineTo(x, y + sin((x - 0.1) / 0.16 * 2 * pi) * 0.015);
      }
      for (var x = 0.9; x >= 0.1; x -= 0.01) {
        band.lineTo(x, y + 0.045 + sin((x - 0.1) / 0.16 * 2 * pi) * 0.015);
      }
      band.close();
      canvas.drawPath(band, _fill(const Color(0xFFD7332B)));
    }
    canvas.restore();
    canvas.drawPath(cup, _line(_ink, 0.022));
    // 杯口
    canvas.drawRRect(RRect.fromLTRBR(0.15, 0.5, 0.85, 0.57, const Radius.circular(0.02)),
        _fill(const Color(0xFFFFF6E8)));
    canvas.drawRRect(
        RRect.fromLTRBR(0.15, 0.5, 0.85, 0.57, const Radius.circular(0.02)), _line(_ink, 0.02));
  }

  /// 夜市的桌上型木頭彈珠台（斜看）：後面直立的彩色背板有投幣器、分數燈和一排分數圓圈，
  /// 斜斜的台面上有一排紅釘和黃色扇形計分格；前面板有紅色按鈕，右側是發射拉桿，最前面是粉紅取物盤。
  void _pinball(Canvas canvas) {
    const wood = Color(0xFF8E3B24);
    const woodDark = Color(0xFF5E2414);
    const gold = Color(0xFFE5B94A);
    // 背板（直立）
    final back = Rect.fromLTRB(0.2, 0.04, 0.8, 0.38);
    canvas.drawRect(back.shift(const Offset(0.02, 0)), _fill(woodDark));
    canvas.drawRect(
        back,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7FD3F7), Color(0xFFBFEFFF), Color(0xFF8BE38B)],
            stops: [0, 0.6, 1],
          ).createShader(back));
    // 投幣器（左）、出幣口（右）
    canvas.drawRRect(RRect.fromLTRBR(0.23, 0.09, 0.32, 0.3, const Radius.circular(0.01)), _fill(const Color(0xFFC9D3DA)));
    canvas.drawCircle(const Offset(0.275, 0.16), 0.022, _fill(const Color(0xFF6F7E88)));
    canvas.drawRect(const Rect.fromLTWH(0.255, 0.22, 0.04, 0.05), _fill(const Color(0xFF6F7E88)));
    canvas.drawRRect(RRect.fromLTRBR(0.69, 0.1, 0.77, 0.28, const Radius.circular(0.01)), _fill(const Color(0xFFFFE04A)));
    canvas.drawRect(const Rect.fromLTWH(0.7, 0.2, 0.06, 0.04), _fill(const Color(0xFFD9A400)));
    // 中間：紅色分數燈和兩排分數圓圈
    canvas.drawRect(const Rect.fromLTWH(0.46, 0.15, 0.08, 0.05), _fill(const Color(0xFF3A0A0A)));
    canvas.drawRect(const Rect.fromLTWH(0.47, 0.16, 0.06, 0.03), _fill(const Color(0xFFFF3B30)));
    for (var k = 0; k < 5; k++) {
      final top = Offset(0.37 + k * 0.065, 0.11);
      final bottom = Offset(0.37 + k * 0.065, 0.28);
      for (final p in [top, bottom]) {
        canvas.drawCircle(p, 0.022, _fill(Colors.white));
        canvas.drawCircle(p, 0.022, _line(const Color(0xFF3E4A52), 0.006));
        canvas.drawCircle(p, 0.008, _fill(k.isEven ? const Color(0xFFE8432F) : const Color(0xFF2B6CB0)));
      }
    }
    canvas.drawRect(back, _line(gold, 0.012));
    // 台面（往後斜）：木框和裡面的遊戲區
    final top = Path()
      ..moveTo(0.16, 0.36)
      ..lineTo(0.84, 0.36)
      ..lineTo(0.94, 0.7)
      ..lineTo(0.06, 0.7)
      ..close();
    canvas.drawPath(top, _fill(wood));
    final field = Path()
      ..moveTo(0.21, 0.39)
      ..lineTo(0.79, 0.39)
      ..lineTo(0.86, 0.6)
      ..lineTo(0.14, 0.6)
      ..close();
    canvas.drawPath(field, _fill(const Color(0xFFDFF5EC)));
    canvas.save();
    canvas.clipPath(field);
    // 一排紅釘
    final pin = _line(const Color(0xFFE8432F), 0.012);
    for (var k = 0; k < 11; k++) {
      final x = 0.24 + k * 0.053;
      canvas.drawLine(Offset(x, 0.43), Offset(x, 0.47), pin);
    }
    // 黃色扇形計分格
    for (var k = 0; k < 9; k++) {
      final x = 0.2 + k * 0.075;
      final slot = Path()
        ..moveTo(x, 0.59)
        ..lineTo(x + 0.03, 0.5)
        ..lineTo(x + 0.06, 0.59)
        ..close();
      canvas.drawPath(slot, _fill(const Color(0xFFFFD21F)));
      canvas.drawPath(slot, _line(const Color(0xFFD9A400), 0.006));
    }
    canvas.restore();
    canvas.drawPath(field, _line(Colors.white, 0.01));
    // 前面板：綠色山丘的彩繪，左邊紅色按鈕
    final front = Path()
      ..moveTo(0.14, 0.6)
      ..lineTo(0.86, 0.6)
      ..lineTo(0.9, 0.7)
      ..lineTo(0.1, 0.7)
      ..close();
    canvas.drawPath(front, _fill(const Color(0xFF9EE07A)));
    canvas.drawCircle(const Offset(0.28, 0.65), 0.03, _fill(const Color(0xFFE8432F)));
    canvas.drawCircle(const Offset(0.28, 0.65), 0.03, _line(woodDark, 0.008));
    canvas.drawCircle(const Offset(0.62, 0.64), 0.015, _fill(const Color(0xFF2B2B2B)));
    canvas.drawPath(top, _line(gold, 0.012));
    // 木箱正面
    final face = Rect.fromLTRB(0.06, 0.7, 0.94, 0.95);
    canvas.drawRect(face, _fill(wood));
    // 木紋
    final grain = _line(woodDark.withValues(alpha: 0.5), 0.006);
    for (final y in [0.74, 0.8, 0.9]) {
      canvas.drawLine(Offset(0.08, y), Offset(0.92, y + 0.01), grain);
    }
    canvas.drawRect(const Rect.fromLTWH(0.42, 0.76, 0.16, 0.03), _fill(const Color(0xFF2B1810))); // 出珠口
    canvas.drawRect(face, _line(gold, 0.012));
    // 粉紅取物盤
    final tray = RRect.fromLTRBR(0.24, 0.84, 0.76, 0.93, const Radius.circular(0.03));
    canvas.drawRRect(tray, _fill(const Color(0xFFFF5C9A)));
    canvas.drawRRect(tray, _line(const Color(0xFFC2185B), 0.01));
    // 右側的發射拉桿
    canvas.drawLine(const Offset(0.94, 0.78), const Offset(0.99, 0.82), _line(const Color(0xFFC9D3DA), 0.02));
    canvas.drawCircle(const Offset(0.985, 0.83), 0.025, _fill(const Color(0xFFE6EEF2)));
    canvas.drawCircle(const Offset(0.985, 0.83), 0.025, _line(const Color(0xFF6F7E88), 0.008));
  }

  /// 台灣夜市常見的直立式夾娃娃機（正面）：黃色鋁框、上面紅橘色招牌，
  /// 大玻璃櫃裡有菱格背板、三爪夾子和一堆娃娃；下半部是漩渦彩繪面板、投幣盒、取物口，底下有輪子。
  void _clawMachine(Canvas canvas) {
    const yellow = Color(0xFFFFD21F);
    const yellowDark = Color(0xFFD9A400);
    // 輪子
    for (final x in [0.2, 0.8]) {
      canvas.drawRect(Rect.fromLTWH(x - 0.015, 0.92, 0.03, 0.04), _fill(const Color(0xFF6F7E88)));
      canvas.drawCircle(Offset(x, 0.97), 0.028, _fill(const Color(0xFF2B2B2B)));
    }
    // 黃色機身
    final frame = Rect.fromLTRB(0.1, 0.0, 0.9, 0.93);
    canvas.drawRect(frame, _fill(yellow));
    // 招牌：紅橘漸層加彩色泡泡
    final sign = Rect.fromLTRB(0.14, 0.03, 0.86, 0.13);
    canvas.drawRect(
        sign,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFFE8432F), Color(0xFFFF9F43), Color(0xFFE8432F)])
              .createShader(sign));
    for (final (x, y, r, c) in [
      (0.22, 0.08, 0.03, Color(0xFF7FD3F7)),
      (0.36, 0.06, 0.02, Color(0xFFFFF1A8)),
      (0.5, 0.085, 0.032, Color(0xFFFF7EB6)),
      (0.64, 0.06, 0.022, Color(0xFF8BE38B)),
      (0.78, 0.08, 0.028, Color(0xFFFFF1A8)),
    ]) {
      canvas.drawCircle(Offset(x, y), r, _fill(c));
      canvas.drawCircle(Offset(x - r * 0.35, y - r * 0.35), r * 0.3, _fill(Colors.white.withValues(alpha: 0.8)));
    }
    canvas.drawRect(sign, _line(yellowDark, 0.012));
    // 大玻璃櫃
    final glass = Rect.fromLTRB(0.15, 0.16, 0.85, 0.56);
    canvas.drawRect(glass, _fill(const Color(0xFFDCEBF2)));
    canvas.save();
    canvas.clipRect(glass);
    // 菱格背板
    final plate = _line(const Color(0xFFB9CBD4), 0.008);
    for (var x = 0.0; x < 1.2; x += 0.06) {
      canvas.drawLine(Offset(x, 0.16), Offset(x - 0.4, 0.56), plate);
      canvas.drawLine(Offset(x - 0.4, 0.16), Offset(x, 0.56), plate);
    }
    // 粉紅地墊和娃娃
    canvas.drawRect(const Rect.fromLTRB(0.15, 0.49, 0.85, 0.56), _fill(const Color(0xFFF7A8C8)));
    // 後排三隻、前排四隻，疊成一堆
    const dolls = [
      (0.3, 0.455, _Doll.bunny, Color(0xFFF5F5F5)),
      (0.5, 0.45, _Doll.bear, Color(0xFFC9894E)),
      (0.7, 0.455, _Doll.cat, Color(0xFFB794F6)),
      (0.22, 0.51, _Doll.chick, Color(0xFFFFD84D)),
      (0.37, 0.515, _Doll.frog, Color(0xFF8BE38B)),
      (0.78, 0.51, _Doll.bunny, Color(0xFF8FD8F7)),
    ];
    for (final (x, y, kind, c) in dolls) {
      _doll(canvas, Offset(x, y), 0.055, kind, c);
    }
    // 正中間一隻圓滾滾的小老虎，比較大
    _doll(canvas, const Offset(0.57, 0.5), 0.075, _Doll.tiger, const Color(0xFFFFA53D));
    // 吊在左上的三爪夾子
    final metal = _line(const Color(0xFF6F7E88), 0.012);
    canvas.drawRect(const Rect.fromLTWH(0.24, 0.16, 0.12, 0.03), _fill(const Color(0xFFFFB300)));
    canvas.drawLine(const Offset(0.3, 0.19), const Offset(0.3, 0.28), metal);
    canvas.drawRRect(RRect.fromLTRBR(0.27, 0.28, 0.33, 0.31, const Radius.circular(0.008)),
        _fill(const Color(0xFF6F7E88)));
    for (final dx in [-0.035, 0.0, 0.035]) {
      final claw = Path()
        ..moveTo(0.3 + dx * 0.4, 0.31)
        ..quadraticBezierTo(0.3 + dx * 1.3, 0.34, 0.3 + dx * 0.9, 0.37);
      canvas.drawPath(claw, metal);
    }
    canvas.restore();
    // 玻璃反光
    final shine = _line(Colors.white.withValues(alpha: 0.85), 0.014);
    canvas.drawLine(const Offset(0.7, 0.24), const Offset(0.8, 0.18), shine);
    canvas.drawLine(const Offset(0.74, 0.27), const Offset(0.8, 0.235), shine);
    canvas.drawRect(glass, _line(yellowDark, 0.014));
    // 下半部：漩渦彩繪面板
    final panel = Rect.fromLTRB(0.14, 0.59, 0.86, 0.9);
    canvas.drawRect(
        panel,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0.1, 0.1),
            radius: 0.9,
            colors: [Color(0xFFFFE066), Color(0xFFFF9F43), Color(0xFFE8432F)],
          ).createShader(panel));
    canvas.save();
    canvas.clipRect(panel);
    for (final (x, y, r, c) in [
      (0.22, 0.64, 0.025, Color(0xFF7FD3F7)),
      (0.8, 0.66, 0.03, Color(0xFFFF7EB6)),
      (0.74, 0.85, 0.035, Color(0xFF8BE38B)),
      (0.48, 0.86, 0.022, Color(0xFF7FD3F7)),
    ]) {
      canvas.drawCircle(Offset(x, y), r, _fill(c));
      canvas.drawCircle(Offset(x - r * 0.35, y - r * 0.35), r * 0.3, _fill(Colors.white.withValues(alpha: 0.8)));
    }
    canvas.drawArc(Rect.fromCircle(center: const Offset(0.5, 0.75), radius: 0.2), 0.4, 4,
        false, _line(Colors.white.withValues(alpha: 0.35), 0.02));
    canvas.restore();
    // 取物口（左下）
    canvas.drawRect(const Rect.fromLTRB(0.18, 0.74, 0.34, 0.87), _fill(const Color(0xFF3A2F5A)));
    canvas.drawRect(const Rect.fromLTRB(0.18, 0.74, 0.34, 0.87), _line(yellowDark, 0.01));
    // 投幣盒（中間突出）：兩個投幣孔
    final box = Rect.fromLTRB(0.4, 0.62, 0.64, 0.78);
    canvas.drawRect(box.shift(const Offset(0.012, 0.012)), _fill(Colors.black.withValues(alpha: 0.25)));
    canvas.drawRect(box, _fill(yellow));
    canvas.drawRect(box, _line(yellowDark, 0.012));
    for (final x in [0.46, 0.56]) {
      canvas.drawRect(Rect.fromLTWH(x, 0.65, 0.045, 0.06), _fill(const Color(0xFFB8C4C9)));
      canvas.drawLine(Offset(x + 0.0225, 0.66), Offset(x + 0.0225, 0.7), _line(_ink, 0.008));
    }
    // 右下小門
    canvas.drawRect(const Rect.fromLTRB(0.7, 0.72, 0.8, 0.88), _fill(yellow));
    canvas.drawRect(const Rect.fromLTRB(0.7, 0.72, 0.8, 0.88), _line(yellowDark, 0.01));
    canvas.drawRect(panel, _line(yellowDark, 0.014));
    canvas.drawRect(frame, _line(_ink, 0.02));
  }

  /// 一隻可愛的絨毛娃娃：圓頭，依種類加耳朵，大眼睛有反光，粉紅腮紅和小嘴巴。
  void _doll(Canvas canvas, Offset c, double r, _Doll kind, Color color) {
    final body = _fill(color);
    final outline = _line(Color.lerp(color, Colors.black, 0.35)!, r * 0.12);
    final inner = _fill(Color.lerp(color, Colors.white, 0.55)!);
    // 耳朵（畫在頭後面）
    switch (kind) {
      case _Doll.bear || _Doll.tiger:
        for (final dx in [-0.7, 0.7]) {
          final ear = Offset(c.dx + dx * r, c.dy - 0.7 * r);
          canvas.drawCircle(ear, r * 0.38, body);
          canvas.drawCircle(ear, r * 0.38, outline);
          canvas.drawCircle(ear, r * 0.18, kind == _Doll.tiger ? _fill(_ink) : inner);
        }
      case _Doll.bunny:
        for (final dx in [-0.35, 0.35]) {
          final ear = Rect.fromCenter(center: Offset(c.dx + dx * r, c.dy - 1.15 * r), width: r * 0.45, height: r * 1.2);
          canvas.drawOval(ear, body);
          canvas.drawOval(ear, outline);
          canvas.drawOval(ear.deflate(r * 0.1), _fill(const Color(0xFFFFB3CF)));
        }
      case _Doll.cat:
        for (final dir in [-1.0, 1.0]) {
          final ear = Path()
            ..moveTo(c.dx + dir * r * 0.25, c.dy - r * 0.85)
            ..lineTo(c.dx + dir * r * 0.85, c.dy - r * 1.25)
            ..lineTo(c.dx + dir * r * 0.9, c.dy - r * 0.45)
            ..close();
          canvas.drawPath(ear, body);
          canvas.drawPath(ear, outline);
        }
      case _Doll.chick:
        // 頭頂一撮毛
        canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx - r * 0.15, c.dy - r * 1.35), outline);
        canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx + r * 0.2, c.dy - r * 1.3), outline);
      case _Doll.frog:
        // 頭頂兩顆凸起的眼睛
        for (final dx in [-0.45, 0.45]) {
          final eye = Offset(c.dx + dx * r, c.dy - 0.8 * r);
          canvas.drawCircle(eye, r * 0.4, body);
          canvas.drawCircle(eye, r * 0.4, outline);
        }
    }
    // 頭
    canvas.drawCircle(c, r, body);
    if (kind == _Doll.tiger) {
      // 白色嘴邊、額頭三條紋、兩頰各兩條紋
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy + 0.3 * r), width: r * 1.1, height: r * 0.7),
          _fill(Colors.white));
      final stripe = _line(_ink, r * 0.12);
      for (final dx in [-0.25, 0.0, 0.25]) {
        canvas.drawLine(Offset(c.dx + dx * r, c.dy - 0.92 * r), Offset(c.dx + dx * r * 0.8, c.dy - 0.6 * r), stripe);
      }
      for (final dir in [-1.0, 1.0]) {
        for (final dy in [-0.1, 0.15]) {
          canvas.drawLine(Offset(c.dx + dir * 0.98 * r, c.dy + dy * r), Offset(c.dx + dir * 0.72 * r, c.dy + (dy + 0.05) * r),
              stripe);
        }
      }
      // 粉紅鼻子
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy + 0.12 * r), width: r * 0.24, height: r * 0.16),
          _fill(const Color(0xFFFF8FB1)));
    }
    canvas.drawCircle(c, r, outline);
    // 眼睛（青蛙的長在頭頂凸起上）
    final eyeY = kind == _Doll.frog ? c.dy - 0.8 * r : c.dy - 0.05 * r;
    final eyeDx = kind == _Doll.frog ? 0.45 : 0.38;
    for (final dx in [-eyeDx, eyeDx]) {
      final e = Offset(c.dx + dx * r, eyeY);
      canvas.drawCircle(e, r * 0.17, _fill(_ink));
      canvas.drawCircle(e - Offset(r * 0.06, r * 0.07), r * 0.07, _fill(Colors.white));
    }
    // 腮紅
    for (final dx in [-0.62, 0.62]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(c.dx + dx * r, c.dy + 0.25 * r), width: r * 0.36, height: r * 0.22),
          _fill(const Color(0xFFFF7FA8).withValues(alpha: 0.75)));
    }
    // 嘴巴：小雞是黃色尖嘴，其他是小小的 ω
    if (kind == _Doll.chick) {
      final beak = Path()
        ..moveTo(c.dx - r * 0.16, c.dy + 0.2 * r)
        ..lineTo(c.dx + r * 0.16, c.dy + 0.2 * r)
        ..lineTo(c.dx, c.dy + 0.42 * r)
        ..close();
      canvas.drawPath(beak, _fill(const Color(0xFFFF9F1C)));
    } else {
      final mouth = Path()
        ..moveTo(c.dx - r * 0.2, c.dy + 0.25 * r)
        ..quadraticBezierTo(c.dx - r * 0.1, c.dy + 0.42 * r, c.dx, c.dy + 0.27 * r)
        ..quadraticBezierTo(c.dx + r * 0.1, c.dy + 0.42 * r, c.dx + r * 0.2, c.dy + 0.25 * r);
      canvas.drawPath(mouth, _line(_ink, r * 0.09));
    }
  }

  /// 霓虹愛心：粉紅燈管加光暈，旁邊一顆小星光。
  void _neonHeart(Canvas canvas) {
    final heart = Path()
      ..moveTo(0.5, 0.82)
      ..cubicTo(0.12, 0.58, 0.1, 0.3, 0.3, 0.24)
      ..cubicTo(0.42, 0.21, 0.48, 0.28, 0.5, 0.36)
      ..cubicTo(0.52, 0.28, 0.58, 0.21, 0.7, 0.24)
      ..cubicTo(0.9, 0.3, 0.88, 0.58, 0.5, 0.82)
      ..close();
    // 畫布已經縮放到 0～1，模糊半徑也用同樣的比例
    const blur = 0.04;
    canvas.drawPath(
        heart,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.12
          ..color = const Color(0xFFFF4FD8).withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, blur));
    canvas.drawPath(heart, _line(const Color(0xFFFF4FD8), 0.06));
    canvas.drawPath(heart, _line(const Color(0xFFFFD6F5), 0.025));
    final spark = _line(const Color(0xFF9FF6FF), 0.03);
    canvas.drawLine(const Offset(0.82, 0.1), const Offset(0.82, 0.24), spark);
    canvas.drawLine(const Offset(0.75, 0.17), const Offset(0.89, 0.17), spark);
  }

  @override
  bool shouldRepaint(MarkArtPainter old) => old.art != art;
}

/// 娃娃機裡的絨毛娃娃種類。
enum _Doll { bear, bunny, cat, chick, frog, tiger }
