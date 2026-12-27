import 'dart:math';

import 'package:flutter/material.dart';

import 'home_buttons.dart';
import 'q_home_art.dart';

/// 夜市風格的說明視窗：木頭外框、四角金屬片、上緣兩角掛三角旗、左右掛紅燈籠，下面一顆紅色「知道了」。
/// [key] 掛在整個視窗上，[buttonKey] 掛在按鈕上。
Future<void> showMarketDialog(
  BuildContext context, {
  Key? key,
  required Widget title,
  required Widget content,
  required String buttonText,
  Key? buttonKey,
  double width = 280,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      key: key,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: MarketFrame(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DefaultTextStyle.merge(
              style: const TextStyle(color: Wood.ink, fontSize: 22, fontWeight: FontWeight.w900),
              child: title,
            ),
            const SizedBox(height: 12),
            Flexible(child: SingleChildScrollView(child: content)),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: MarketButton(key: buttonKey, text: buttonText, onPressed: () => Navigator.pop(context)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 木框加米色紙，外面掛旗子和燈籠。
class MarketFrame extends StatelessWidget {
  const MarketFrame({super.key, required this.child, this.width = 280});
  final Widget child;
  final double width;

  static const _border = 12.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // 燈籠超出框外，左右留位置
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            painter: const MarketFramePainter(),
            child: Container(
              width: width,
              padding: const EdgeInsets.fromLTRB(_border + 14, _border + 22, _border + 14, _border + 14),
              child: child,
            ),
          ),
          // 上緣兩角的三角旗
          const Positioned(left: 6, top: 4, width: 96, height: 30, child: _Bunting(fromLeft: true)),
          const Positioned(right: 6, top: 4, width: 96, height: 30, child: _Bunting(fromLeft: false)),
          // 左右掛燈籠
          Positioned(left: -18, top: 30, child: _lantern()),
          Positioned(right: -18, top: 30, child: _lantern()),
        ],
      ),
    );
  }

  Widget _lantern() => IgnorePointer(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x88FF6E32), blurRadius: 14, spreadRadius: 1)],
          ),
          child: QIcon(QSvg.lantern(), size: 34, height: 60),
        ),
      );
}

/// 木框加米色紙（四角金屬片），排行榜招牌和長按選單也用。
class MarketFramePainter extends CustomPainter {
  const MarketFramePainter();

  /// 木框的寬度：內容至少要往內縮這麼多。
  static const border = MarketFrame._border;

  @override
  void paint(Canvas canvas, Size size) {
    const b = MarketFrame._border;
    final outer = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16));
    final inner =
        RRect.fromRectAndRadius(Rect.fromLTWH(b, b, size.width - b * 2, size.height - b * 2), const Radius.circular(8));
    // 影子
    canvas.drawRRect(
        outer.shift(const Offset(0, 5)),
        Paint()
          ..color = const Color(0x77000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    // 木框
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Wood.light, Wood.mid, Wood.edge],
        ).createShader(outer.outerRect),
    );
    // 木紋
    canvas.save();
    canvas.clipRRect(outer);
    final rnd = Random(7);
    final grain = Paint()
      ..color = Wood.grain
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < 4; i++) {
      final y = 2.5 + i * 2.5 + rnd.nextDouble();
      canvas.drawLine(Offset(rnd.nextDouble() * 40, y), Offset(size.width - rnd.nextDouble() * 40, y), grain);
      final yb = size.height - y;
      canvas.drawLine(Offset(rnd.nextDouble() * 40, yb), Offset(size.width - rnd.nextDouble() * 40, yb), grain);
      final x = 2.5 + i * 2.5 + rnd.nextDouble();
      canvas.drawLine(Offset(x, rnd.nextDouble() * 40), Offset(x, size.height - rnd.nextDouble() * 40), grain);
      final xr = size.width - x;
      canvas.drawLine(Offset(xr, rnd.nextDouble() * 40), Offset(xr, size.height - rnd.nextDouble() * 40), grain);
    }
    canvas.restore();
    canvas.drawRRect(outer, _stroke(Wood.outline, 2.2));
    // 米色紙，邊緣稍微暗一點
    canvas.drawRRect(
      inner,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.9,
          colors: [Color(0xFFFFF6E2), Color(0xFFF5E3C0)],
        ).createShader(inner.outerRect),
    );
    canvas.drawRRect(inner, _stroke(Wood.outline, 2));
    // 四角的金屬片
    for (final (corner, sx, sy) in [
      (const Offset(0, 0), 1.0, 1.0),
      (Offset(size.width, 0), -1.0, 1.0),
      (Offset(0, size.height), 1.0, -1.0),
      (Offset(size.width, size.height), -1.0, -1.0),
    ]) {
      canvas.save();
      canvas.translate(corner.dx, corner.dy);
      canvas.scale(sx, sy);
      final plate = Path()
        ..moveTo(1, 1)
        ..lineTo(24, 1)
        ..quadraticBezierTo(24, 7, 18, 8)
        ..lineTo(9, 9)
        ..lineTo(8, 18)
        ..quadraticBezierTo(7, 24, 1, 24)
        ..close();
      canvas.drawPath(
        plate,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFFF0C46A), Color(0xFFB07A2E)])
              .createShader(const Rect.fromLTWH(0, 0, 24, 24)),
      );
      canvas.drawPath(plate, _stroke(const Color(0xFF6A4214), 1.6));
      for (final p in const [Offset(6, 6), Offset(16, 5), Offset(5, 16)]) {
        canvas.drawCircle(p, 1.8, Paint()..color = const Color(0xFF6A4214));
        canvas.drawCircle(p - const Offset(0.5, 0.5), 0.7, Paint()..color = const Color(0xCCFFF1C8));
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(MarketFramePainter old) => false;
}

/// 從角落斜斜垂下來的一串三角旗。
class _Bunting extends StatelessWidget {
  const _Bunting({required this.fromLeft});
  final bool fromLeft;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Transform.flip(flipX: !fromLeft, child: CustomPaint(painter: _BuntingPainter())),
      );
}

class _BuntingPainter extends CustomPainter {
  static const _flags = [Color(0xFFE5483C), Color(0xFFFFCB45), Color(0xFFF08A3C), Color(0xFFE5483C)];

  @override
  void paint(Canvas canvas, Size size) {
    // 繩子從左上角往右邊垂一點
    double yAt(double x) => 2 + size.height * 0.28 * sin(pi * x / size.width) + x / size.width * 4;
    final rope = Path()..moveTo(0, yAt(0));
    for (var x = 0.0; x <= size.width; x += 3) {
      rope.lineTo(x, yAt(x));
    }
    canvas.drawPath(rope, _stroke(Wood.outline, 1.3));
    const count = 4;
    final step = size.width / count;
    for (var i = 0; i < count; i++) {
      final x0 = i * step + step * 0.12;
      final x1 = x0 + step * 0.76;
      final mid = (x0 + x1) / 2;
      final tri = Path()
        ..moveTo(x0, yAt(x0))
        ..lineTo(x1, yAt(x1))
        ..lineTo(mid, yAt(mid) + size.height * 0.62)
        ..close();
      canvas.drawPath(tri, Paint()..color = _flags[i % _flags.length]);
      canvas.drawPath(tri, _stroke(const Color(0x995A3016), 0.9));
    }
  }

  @override
  bool shouldRepaint(_BuntingPainter old) => false;
}

/// 紅色膠囊按鈕，下緣有深色厚度。
class MarketButton extends StatelessWidget {
  const MarketButton({super.key, required this.text, required this.onPressed});
  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.fromLTRB(28, 9, 28, 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF2694C), Color(0xFFD63A26)],
          ),
          border: Border.all(color: const Color(0xFF8E2414), width: 2),
          boxShadow: const [BoxShadow(color: Color(0xFF8E2414), offset: Offset(0, 3))],
        ),
        child: Text(text,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1)),
      ),
    );
  }
}

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;
