import 'dart:math';

import 'package:flutter/material.dart';

import 'coin.dart';
import 'home_buttons.dart';
import 'street_art.dart';

/// 小攤車造型的視窗：木板加紅白雨棚，主角從雨棚後面探頭。取店名、重置進度、恢復購買的視窗用。
class StallDialog extends StatelessWidget {
  const StallDialog({
    super.key,
    required this.title,
    required this.face,
    required this.children,
    required this.actions,
  });

  final String title;

  /// 探頭的人物圖（assets/street/player_*.png）；null 是沒人探頭，位置照樣留著。
  final String? face;
  final List<Widget> children;

  /// 並排的按鈕，每顆一樣寬；沒有按鈕就傳空的。
  final List<Widget> actions;

  static const _awningH = 34.0;
  static const _faceH = 132.0;

  /// 主角露出雨棚的高度（大約到肩膀）。
  static const _peek = 74.0;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // 小螢幕又開著鍵盤時位置不夠，主角先不出現，按鈕才不會被擠掉
    final roomy = media.size.height - media.viewInsets.bottom > 420;
    final peek = roomy ? _peek : 0.0;
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Stack(
            children: [
              if (face case final face? when roomy)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: _faceH,
                  child: Image.asset(face, fit: BoxFit.contain, excludeFromSemantics: true),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(8, peek + 6, 8, 8),
                child: WoodPanel(
                  seed: 23,
                  radius: 18,
                  depth: 5,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, _awningH + 8, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                            shadows: outline(Wood.outline),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...children,
                        if (actions.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              for (final (i, a) in actions.indexed) ...[
                                if (i > 0) const SizedBox(width: 10),
                                Expanded(child: a),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: peek,
                left: 0,
                right: 0,
                height: _awningH,
                child: const IgnorePointer(child: CustomPaint(painter: AwningPainter(stripes: 11))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [StallDialog] 裡的說明：木板上貼一張米色紙條。
class StallDialogNote extends StatelessWidget {
  const StallDialogNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Wood.plaque,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Wood.plaqueEdge, width: 1.5),
        ),
        child: CoinText(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Wood.ink, fontSize: 14, fontWeight: FontWeight.w700, height: 1.4),
        ),
      );
}

/// [StallDialog] 的主要按鈕（綠色）。
class StallDialogButton extends StatelessWidget {
  const StallDialogButton({super.key, required this.label, required this.onTap, this.primary = true});
  final String label;
  final VoidCallback? onTap;

  /// false 是「取消」這類次要按鈕，米色。
  final bool primary;

  @override
  Widget build(BuildContext context) => StreetButton(
        label: label,
        onTap: onTap,
        color: primary ? StreetColors.green : Wood.plaque,
        edge: primary ? StreetColors.greenInk : Wood.edge,
        textColor: primary ? Colors.white : Wood.ink,
        height: 46,
        fontSize: 17,
      );
}

/// 掛在木板上的深色招牌，先看看名字寫上去的樣子。
class StallNamePreview extends StatelessWidget {
  const StallNamePreview(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) => Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF8A4F22),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Wood.outline, width: 2.5),
          boxShadow: const [BoxShadow(color: Color(0x55000000), offset: Offset(0, 3), blurRadius: 3)],
        ),
        alignment: Alignment.center,
        child: StallSignText(name),
      );
}

/// 一張票券：左邊名稱、右邊價格，中間一條撕線，兩側有半圓缺口。
class TicketStrip extends StatelessWidget {
  const TicketStrip({super.key, required this.label, required this.price});
  final String label;
  final String price;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -0.03,
        child: CustomPaint(
          painter: const _TicketStripPainter(),
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                Expanded(
                  flex: 62,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 18, right: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label,
                          style:
                              const TextStyle(color: StreetColors.goldInk, fontSize: 20, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
                Expanded(
                  flex: 38,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, right: 16),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: CoinText(price,
                          style:
                              const TextStyle(color: StreetColors.redInk, fontSize: 19, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// 小張的金色票券（商店的商品圖示），和 [TicketStrip] 同一張；不用 🎫，iPhone 上那張印著英文演唱會。
class TicketIcon extends StatelessWidget {
  const TicketIcon({super.key, this.width = 40, this.mark = '招'});
  final double width;

  /// 票上印的字：招牌重置券「招」、遊戲券「玩」。
  final String mark;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Transform.rotate(
          angle: -0.14,
          child: SizedBox(
            width: width,
            child: FittedBox(
              child: CustomPaint(
                painter: const _TicketStripPainter(),
                child: SizedBox(
                  width: 92,
                  height: 58,
                  child: Align(
                    alignment: const Alignment(-0.5, 0),
                    child: Text(mark,
                        textScaler: TextScaler.noScaling,
                        style: const TextStyle(
                            color: StreetColors.goldInk, fontSize: 30, height: 1.1, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _TicketStripPainter extends CustomPainter {
  const _TicketStripPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const notch = 8.0;
    final tear = size.width * 0.62;
    final body = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)));
    final holes = Path();
    for (final c in [
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      Offset(tear, 0),
      Offset(tear, size.height),
    ]) {
      holes.addOval(Rect.fromCircle(center: c, radius: notch));
    }
    final ticket = Path.combine(PathOperation.difference, body, holes);
    canvas.drawPath(ticket.shift(const Offset(0, 3)), Paint()..color = const Color(0x55000000));
    canvas.drawPath(ticket, Paint()..color = StreetColors.gold);
    canvas.drawPath(
        ticket,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = StreetColors.goldEdge);
    final dash = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = StreetColors.goldEdge;
    for (var y = notch + 5; y < size.height - notch - 3; y += 8) {
      canvas.drawLine(Offset(tear, y), Offset(tear, min(y + 3.5, size.height)), dash);
    }
  }

  @override
  bool shouldRepaint(_TicketStripPainter old) => false;
}
