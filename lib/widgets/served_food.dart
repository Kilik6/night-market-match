import 'package:flutter/material.dart';

import '../game/night_market_data.dart';

/// 遞給客人的菜：雞排裝在白色紙袋裡、上半片露出來；其他（飲料有自己的杯子）直接拿。
class ServedFood extends StatelessWidget {
  const ServedFood(this.food, {super.key, required this.size});
  final Food food;

  /// 外框邊長。
  final double size;

  static const _bagged = {'chicken_cutlet'};

  @override
  Widget build(BuildContext context) {
    final image = food.image;
    if (image == null) return SizedBox.square(dimension: size);
    if (!_bagged.contains(food.id)) return Image.asset(image, height: size, excludeFromSemantics: true);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _BagPainter(front: false))),
          Positioned(
            left: size * 0.16,
            top: 0,
            width: size * 0.68,
            height: size * 0.68,
            child: Image.asset(image, fit: BoxFit.contain, excludeFromSemantics: true),
          ),
          const Positioned.fill(child: CustomPaint(painter: _BagPainter(front: true))),
          // 袋子上印的紅字菜名
          Positioned(
            left: size * 0.26,
            top: size * 0.56,
            width: size * 0.48,
            height: size * 0.28,
            child: ExcludeSemantics(
              child: FittedBox(
                child: Text(food.name,
                    style: const TextStyle(color: Color(0xFFD44A3C), fontSize: 20, fontWeight: FontWeight.w900)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 白色紙袋：[front] 是蓋住雞排下半的前片，否則是袋口後面那片。
class _BagPainter extends CustomPainter {
  const _BagPainter({required this.front});
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFF8A6B4C);
    if (!front) {
      // 袋口後片比前片高一點
      const back = Rect.fromLTRB(19, 33, 81, 60);
      canvas.drawRect(back, Paint()..color = const Color(0xFFE3DBCD));
      canvas.drawRect(back, line);
      return;
    }
    // 前片：直筒紙袋，袋口中間微微下凹，袋底有點皺
    final bag = Path()
      ..moveTo(18, 42)
      ..quadraticBezierTo(50, 52, 82, 42)
      ..lineTo(80, 96)
      ..lineTo(66, 98)
      ..lineTo(50, 96)
      ..lineTo(34, 98)
      ..lineTo(20, 96)
      ..close();
    canvas.drawPath(bag, Paint()..color = const Color(0xFFFFFDF7));
    canvas.save();
    canvas.clipPath(bag);
    // 右側陰影、紙的摺痕
    canvas.drawRect(const Rect.fromLTRB(70, 40, 100, 100), Paint()..color = const Color(0x2AA08560));
    final crease = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0x55A08560);
    canvas.drawLine(const Offset(30, 54), const Offset(27, 92), crease);
    canvas.drawLine(const Offset(22, 88), const Offset(78, 90), crease);
    canvas.restore();
    canvas.drawPath(bag, line);
  }

  @override
  bool shouldRepaint(_BagPainter old) => old.front != front;
}
