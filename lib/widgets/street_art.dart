import 'dart:math';

import 'package:flutter/material.dart';

import 'home_buttons.dart';

/// 夜市街和我的攤位共用的顏色與圖：Q 版小人、對話泡泡、燈串。全部用程式畫，不另外放圖檔。
abstract final class StreetColors {
  static const night = Color(0xFF241D47);
  static const ground = Color(0xFF3B3168);
  static const groundEdge = Color(0xFF5B4E92);
  static const panel = Color(0xFF3A2F6B);
  static const panelBorder = Color(0xFF4B4080);
  static const ink = Color(0xFF1E1838);
  static const mist = Color(0xFFCFC6F2);
  static const cream = Color(0xFFFFF3DE);
  static const gold = Color(0xFFFFD25A);
  static const goldInk = Color(0xFF6B3A08);
  static const goldEdge = Color(0xFFA2580A);
  static const green = Color(0xFF3FA57A);
  static const greenInk = Color(0xFF1E6346);
  static const red = Color(0xFFD44A3C);
  static const redInk = Color(0xFF8A2018);
  static const shutter = Color(0xFF6E6590);
}

/// 頭上的白色對話泡泡。
class SpeechBubble extends StatelessWidget {
  const SpeechBubble(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Wood.outline, width: 1.5),
        ),
        child:
            Text(text, maxLines: 1, style: const TextStyle(color: Wood.ink, fontSize: 12, fontWeight: FontWeight.w900)),
      );
}

/// 一串掛在頭上的小燈泡；[dim] 時只亮一半。
class BulbString extends StatelessWidget {
  const BulbString({super.key, this.dim = false, this.height = 34});
  final bool dim;
  final double height;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: SizedBox(height: height, child: CustomPaint(painter: _BulbPainter(dim), size: Size.infinite)),
      );
}

class _BulbPainter extends CustomPainter {
  _BulbPainter(this.dim);
  final bool dim;
  static const _colors = [Color(0xFFFFD76A), Color(0xFFFF8A6A), Color(0xFFFFD76A), Color(0xFF8FD6FF)];

  @override
  void paint(Canvas canvas, Size size) {
    // 每 400 寬垂一段
    final spans = max(1, (size.width / 400).round());
    final spanW = size.width / spans;
    double yAt(double x) => 6 + (size.height - 14) * sin(pi * ((x % spanW) / spanW));
    final wire = Path()..moveTo(0, yAt(0));
    for (var x = 4.0; x <= size.width; x += 4) {
      wire.lineTo(x, yAt(x));
    }
    canvas.drawPath(
        wire,
        Paint()
          ..color = const Color(0xFF151030)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    final count = max(4, (size.width / 44).floor());
    for (var i = 0; i < count; i++) {
      final x = (i + 0.5) * size.width / count;
      final y = yAt(x) + 4;
      final on = !dim || i.isOdd;
      final c = on ? _colors[i % _colors.length] : StreetColors.shutter;
      if (on) canvas.drawCircle(Offset(x, y), 8, Paint()..color = c.withValues(alpha: dim ? 0.12 : 0.22));
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = c);
    }
  }

  @override
  bool shouldRepaint(_BulbPainter old) => old.dim != dim;
}
