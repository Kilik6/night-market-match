import 'dart:math';

import 'package:flutter/material.dart';

import '../game/cutlet_flavor.dart';
import 'street_art.dart';
import 'home_buttons.dart';

/// 撒了口味粉的雞排，右下角有粉罐顏色的小圓點，縮得很小也分得出口味。
class FlavorCutlet extends StatelessWidget {
  const FlavorCutlet(this.flavor, {super.key, required this.size});
  final CutletFlavor flavor;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned.fill(
                child: Image.asset('assets/foods/chicken_cutlet.png', fit: BoxFit.contain, excludeFromSemantics: true)),
            Positioned.fill(child: CustomPaint(painter: _PowderPainter(flavor.powder))),
            if (flavor != CutletFlavor.original)
              Positioned(
                right: 0,
                bottom: size * 0.04,
                child: Container(
                  width: size * 0.32,
                  height: size * 0.32,
                  decoration: BoxDecoration(
                    color: flavor.can,
                    shape: BoxShape.circle,
                    border: Border.all(color: Wood.outline, width: max(1, size * 0.03)),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _PowderPainter extends CustomPainter {
  const _PowderPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(7);
    final dot = Paint()..color = color;
    for (var i = 0; i < 26; i++) {
      final a = r.nextDouble() * 2 * pi;
      final d = sqrt(r.nextDouble()) * 0.29;
      canvas.drawCircle(Offset(size.width * (0.5 + cos(a) * d), size.height * (0.5 + sin(a) * d * 0.8)),
          max(0.6, size.width * 0.017), dot);
    }
  }

  @override
  bool shouldRepaint(_PowderPainter old) => old.color != color;
}

/// 翻到雞排補了食材：雞排和「+10」從牌上往上飄，播完呼叫 [onDone]。
class RestockFloat extends StatelessWidget {
  const RestockFloat({super.key, required this.amount, required this.onDone});
  final int amount;
  final VoidCallback onDone;

  static const width = 150.0;
  static const height = 160.0;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: SizedBox(
          width: width,
          height: height,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1700),
            onEnd: onDone,
            builder: (context, t, child) {
              // 先彈出來停一下，再往上飄走
              final pop = Curves.elasticOut.transform((t / 0.4).clamp(0.0, 1.0));
              final rise = Curves.easeInOut.transform(((t - 0.35) / 0.65).clamp(0.0, 1.0));
              return Align(
                alignment: Alignment(0, 0.1 - rise),
                child: Opacity(
                  opacity: t < 0.8 ? 1 : ((1 - t) * 5).clamp(0.0, 1.0),
                  child: Transform.scale(scale: pop, child: child),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 3, 14, 3),
              decoration: BoxDecoration(
                color: Wood.plaque,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: StreetColors.goldEdge, width: 3),
                boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 3))],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FlavorCutlet(CutletFlavor.original, size: 42),
                  Text('+$amount',
                      style: const TextStyle(color: StreetColors.greenInk, fontSize: 28, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          ),
        ),
      );
}
