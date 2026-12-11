import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Q 版首頁用到的圖：圓章招牌、紙膠帶、閃光、小吃貼紙和各個按鈕圖示。
/// 圖示是向量（SVG），在任何解析度都清楚。

/// Q 版首頁的配色。
abstract final class QColors {
  static const skyTop = Color(0xFF2C2350);
  static const skyMid = Color(0xFF3A2D5E);
  static const skyWarm = Color(0xFF4A3656);
  static const skyLow = Color(0xFF3A2C50);
  static const skyBottom = Color(0xFF2E2548);
  static const cream = Color(0xFFFBEBD0);
  static const text = Color(0xFFFBF1DC);
  static const subtitle = Color(0xFFE6DCEB);
  static const chip = Color(0xFF3A3160);
  static const chipBorder = Color(0xFF5E5488);
  static const tile = Color(0xFF4A3F6E);
  static const tileBorder = Color(0xFF6A5C92);
  static const tileEdge = Color(0xFF2E2650);
  static const coinRed = Color(0xFFD9382A);
  static const coinRedInk = Color(0xFFC8301F);
  static const coinGold = Color(0xFFFFC94A);
  static const coinGoldRim = Color(0xFFE7962A);
  static const coinGoldInk = Color(0xFF5A2D00);
  static const ticketInk = Color(0xFF3A2006);
  static const plus = Color(0xFF3FBF8F);
  static const sticker = Color(0xFFF3E4C6);
  static const dash = Color(0xFFD9C39C);
  static const sparkle = Color(0xFFFFE3A0);

  /// 首頁背景：上面是深紫夜空，中間攤位那一帶偏暖。
  static const sky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [skyTop, skyMid, skyWarm, skyLow, skyBottom],
    stops: [0, 0.28, 0.52, 0.7, 1],
  );
}

/// SVG 原始碼。viewBox 都是 24×24，除非另外註明。
abstract final class QSvg {
  /// 臉上有閉眼微笑的紅燈籠（46×84）。
  static String lantern({bool long = false}) => '''
<svg viewBox="0 0 46 84" xmlns="http://www.w3.org/2000/svg">
<defs><radialGradient id="lg" cx="45%" cy="40%" r="62%"><stop offset="0" stop-color="#FFC069"/><stop offset=".5" stop-color="#F0582F"/><stop offset="1" stop-color="#B02A1C"/></radialGradient></defs>
<line x1="23" y1="0" x2="23" y2="8" stroke="#6A5A72" stroke-width="2"/>
<rect x="13" y="6" width="20" height="6" rx="2" fill="#D9A04A"/>
<ellipse cx="23" cy="32" rx="22" ry="21" fill="url(#lg)"/>
<path d="M12 14 Q4 32 12 50M34 14 Q42 32 34 50" stroke="#821E0A" stroke-opacity=".4" stroke-width="1.3" fill="none"/>
<path d="M14 30 Q17 27 20 30M26 30 Q29 27 32 30" stroke="#5A1A0A" stroke-width="1.8" fill="none" stroke-linecap="round"/>
<path d="M20 35 Q23 38 26 35" stroke="#5A1A0A" stroke-width="1.8" fill="none" stroke-linecap="round"/>
<ellipse cx="13" cy="35" rx="3.4" ry="2" fill="#FF9A8A" fill-opacity=".8"/>
<ellipse cx="33" cy="35" rx="3.4" ry="2" fill="#FF9A8A" fill-opacity=".8"/>
<rect x="13" y="51" width="20" height="6" rx="2" fill="#D9A04A"/>
<path d="M23 57v6M19 63h8l-1 ${long ? 20 : 14}h-6z" fill="#D2382A"/>
</svg>''';

  /// 四角閃光（10×10）。
  static const sparkle =
      '<svg viewBox="0 0 10 10" xmlns="http://www.w3.org/2000/svg"><path d="M5 0 Q5.6 4.4 10 5 Q5.6 5.6 5 10 Q4.4 5.6 0 5 Q4.4 4.4 5 0z" fill="#FFE3A0"/></svg>';

  /// 閉眼微笑的小臉，貼在小吃圖上（32×16）。
  static const face =
      '<svg viewBox="0 0 32 16" xmlns="http://www.w3.org/2000/svg"><path d="M5 6 Q8 3 11 6M21 6 Q24 3 27 6" stroke="#3A2418" stroke-width="2.2" fill="none" stroke-linecap="round"/><path d="M13 9 Q16 13 19 9" stroke="#3A2418" stroke-width="2" fill="none" stroke-linecap="round"/><ellipse cx="3" cy="11" rx="3.4" ry="2" fill="#FF9A8A"/><ellipse cx="29" cy="11" rx="3.4" ry="2" fill="#FF9A8A"/></svg>';

  static const star =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M12 2l3 6.5 7 .8-5.2 4.8 1.5 7L12 17.6 5.7 21l1.5-7L2 9.3l7-.8z" fill="#FFC21A"/></svg>';

  /// 夜市大胃王：一碗冒煙的麵。
  static const bowl =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg" fill="none" stroke-linecap="round"><path d="M8 4c0 1.5 1 1.5 1 3M12 3c0 1.5 1 1.5 1 3" stroke="#C9B9A0" stroke-width="1.3"/><path d="M3 12h18a9 8 0 0 1-18 0z" fill="#F0A73A"/><path d="M5 12a7 3 0 0 1 14 0" fill="#FFE7B0"/><path d="M14 9l7-5M13 7l7-4" stroke="#7A4A1A" stroke-width="1.5"/></svg>';

  static const calendar =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><rect x="3" y="4" width="17" height="17" rx="3" fill="#FFF4E6" stroke="#8A1F16" stroke-width="1.4"/><path d="M3 9h17" stroke="#E0544A" stroke-width="3"/><path d="M7 2v4M16 2v4" stroke="#8A1F16" stroke-width="1.6" stroke-linecap="round"/><path d="M8 14l2.5 2.5L15 12" stroke="#E0544A" stroke-width="2" fill="none" stroke-linecap="round"/></svg>';

  static const map =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2z" fill="#F3EBD6" stroke="#23603F" stroke-width="1.3" stroke-linejoin="round"/><path d="M9 4v14M15 6v14" stroke="#C9BC9A" stroke-width="1"/><path d="M6 15 Q10 9 13 12 T18 8" stroke="#3E9A68" stroke-width="1.6" fill="none" stroke-dasharray="2 1.5"/><circle cx="18" cy="8" r="1.8" fill="#E0544A"/></svg>';

  static const shop =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M5 10h14v10H5z" fill="#C98A4A"/><path d="M8 14h8v6H8z" fill="#F3E4C6"/><path d="M3 4h18v4c0 1.5-1.5 2-3 2s-3-.5-3-2c0 1.5-1.5 2-3 2s-3-.5-3-2c0 1.5-1.5 2-3 2S3 9.5 3 8z" fill="#E8432F"/><path d="M7.5 4v4M12 4v4M16.5 4v4" stroke="#FFF4E6" stroke-width="2.2"/></svg>';

  static const mission =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M8 14l-3 8 3-1.5L10 22l2-7zM16 14l3 8-3-1.5-2 1.5-2-7z" fill="#E0544A"/><circle cx="12" cy="9" r="7" fill="#F5B323" stroke="#C98A1A" stroke-width="1.2"/><path d="M8.8 9l2.2 2.2 4.2-4.4" stroke="#7A4A0A" stroke-width="1.8" fill="none" stroke-linecap="round"/></svg>';

  static const trophy =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M7 5H4a3 3 0 0 0 3 5M17 5h3a3 3 0 0 1-3 5" stroke="#E9A321" stroke-width="2" fill="none"/><path d="M7 3h10v6a5 5 0 0 1-10 0z" fill="#F5B323"/><path d="M11 14h2v4h-2z" fill="#C98A1A"/><path d="M7 18h10v3H7z" fill="#B0702A"/><path d="M12 4.5l1 2 2.2.3-1.6 1.5.4 2.2-2-1-2 1 .4-2.2-1.6-1.5 2.2-.3z" fill="#E0544A"/></svg>';

  static const book =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M2 6c3-1.5 6-1.5 10 1v14c-4-2.5-7-2.5-10-1z" fill="#E0544A"/><path d="M22 6c-3-1.5-6-1.5-10 1v14c4-2.5 7-2.5 10-1z" fill="#C8392F"/><path d="M3.5 7c2.5-1 5-1 8 1v11c-3-1.8-5.5-1.8-8-1z" fill="#FFF4E6"/><path d="M20.5 7c-2.5-1-5-1-8 1v11c3-1.8 5.5-1.8 8-1z" fill="#F3E4C6"/><path d="M5 10h4M5 13h4M15 10h4M15 13h4" stroke="#C9B9A0" stroke-width="1"/></svg>';

  static const bulb =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M12 4a6 6 0 0 0-3.8 10.6c.7.6 1.3 1.4 1.3 2.4h5c0-1 .6-1.8 1.3-2.4A6 6 0 0 0 12 4z" fill="#FFD23F"/><path d="M9.5 18h5v1.6h-5zM10.3 20.4h3.4V22h-3.4z" fill="#8E9AB8"/><path d="M12 0.5v2M3.5 4l1.4 1.4M20.5 4l-1.4 1.4M1 11h2M21 11h2" stroke="#FFD23F" stroke-width="1.5" stroke-linecap="round"/></svg>';

  static const gear =
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M10.3 2h3.4l.5 2.6 2 .9 2.2-1.5 2.4 2.4-1.5 2.2.9 2 2.6.5v3.4l-2.6.5-.9 2 1.5 2.2-2.4 2.4-2.2-1.5-2 .9-.5 2.6h-3.4l-.5-2.6-2-.9-2.2 1.5-2.4-2.4 1.5-2.2-.9-2L1 13.7v-3.4l2.6-.5.9-2L3 5.6 5.4 3.2l2.2 1.5 2-.9z" fill="#A8B2C8"/><circle cx="12" cy="12" r="5.2" fill="#FFD23F"/><circle cx="10.2" cy="11.2" r=".8" fill="#5A3A10"/><circle cx="13.8" cy="11.2" r=".8" fill="#5A3A10"/><path d="M10.4 13.2 Q12 14.6 13.6 13.2" stroke="#5A3A10" stroke-width=".9" fill="none" stroke-linecap="round"/></svg>';
}

/// 畫一段 SVG，固定大小，不參與螢幕報讀。
class QIcon extends StatelessWidget {
  const QIcon(this.svg, {super.key, required this.size, this.height});
  final String svg;
  final double size;
  final double? height;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: SvgPicture.string(svg, width: size, height: height ?? size));
}

/// 四角閃光。
class Sparkle extends StatelessWidget {
  const Sparkle({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => QIcon(QSvg.sparkle, size: size);
}

/// 「夜市翻牌」圓章招牌：紅、黃圓章交錯，左上和右下各貼一段紙膠帶。
class SignboardTitle extends StatelessWidget {
  const SignboardTitle({super.key, required this.text, this.coinOf, this.tape = 1});

  /// 招牌上的字，一個字一個圓章。
  final String text;

  /// 第 i 個圓章彈出來的程度（縮放倍率，可以超過 1 做回彈）；不給就是完整顯示（開場動畫用）。
  final double Function(int i)? coinOf;

  /// 紙膠帶貼上的程度，0 是還沒貼、1 是貼好。
  final double tape;

  @override
  Widget build(BuildContext context) {
    final chars = text.characters.toList();
    return Semantics(
      header: true,
      label: text,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < chars.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Transform.scale(
                  scale: max(0.0, coinOf?.call(i) ?? 1),
                  child: _SignCoin(chars[i], gold: i.isOdd),
                ),
              ],
            ],
          ),
          Positioned(
            left: -22,
            top: -16,
            child: _slap(const WashiTape(width: 64, height: 20, angle: -16, dotted: true)),
          ),
          Positioned(
            right: -20,
            bottom: -8,
            child: _slap(const WashiTape(width: 62, height: 18, angle: -14)),
          ),
        ],
      ),
    );
  }

  /// 紙膠帶從大一點的地方「啪」一下貼上來。
  Widget _slap(Widget child) {
    if (tape >= 1) return child;
    return Opacity(
      opacity: tape.clamp(0.0, 1.0),
      child: Transform.scale(scale: 1.5 - 0.5 * tape, child: child),
    );
  }
}

class _SignCoin extends StatelessWidget {
  const _SignCoin(this.char, {required this.gold});
  final String char;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 71,
      height: 71,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gold ? QColors.coinGold : QColors.cream,
        border: Border.all(color: gold ? QColors.cream : QColors.coinRed, width: 7),
        boxShadow: [
          // 黃色章外面再一圈橘色細框
          if (gold) const BoxShadow(color: QColors.coinGoldRim, spreadRadius: 3),
          const BoxShadow(color: Color(0x73FF963C), blurRadius: 22),
          const BoxShadow(color: Color(0x80000000), blurRadius: 10, offset: Offset(0, 5)),
        ],
      ),
      child: Text(
        char,
        style: TextStyle(
          fontSize: 38,
          height: 1,
          fontWeight: FontWeight.w800,
          color: gold ? QColors.coinGoldInk : QColors.coinRedInk,
        ),
      ),
    );
  }
}

/// 斜貼的紙膠帶：dotted 是米褐色點點，否則是粉紅斜紋。
class WashiTape extends StatelessWidget {
  const WashiTape({super.key, required this.width, required this.height, this.angle = 0, this.dotted = false, this.color});
  final double width;
  final double height;

  /// 傾斜角度（度）。
  final double angle;
  final bool dotted;

  /// 給的話就是單色膠帶。
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle * pi / 180,
      child: CustomPaint(
        size: Size(width, height),
        painter: _TapePainter(dotted: dotted, color: color),
      ),
    );
  }
}

class _TapePainter extends CustomPainter {
  _TapePainter({required this.dotted, this.color});
  final bool dotted;
  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (color != null) {
      canvas.drawRect(rect, Paint()..color = color!);
      return;
    }
    canvas.save();
    canvas.clipRect(rect);
    if (dotted) {
      canvas.drawRect(rect, Paint()..color = const Color(0xE6967D55));
      final dot = Paint()..color = const Color(0x40FFFFFF);
      for (var y = 3.0; y < size.height; y += 6) {
        for (var x = 3.0; x < size.width; x += 6) {
          canvas.drawCircle(Offset(x, y), 1.1, dot);
        }
      }
    } else {
      canvas.drawRect(rect, Paint()..color = const Color(0xE6C85A64));
      final stripe = Paint()
        ..color = const Color(0xE6E68C96)
        ..strokeWidth = 5;
      // 45 度斜紋：淺色、深色各 5 像素寬
      for (var x = -size.height; x < size.width + size.height; x += 10 * sqrt2) {
        canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), stripe);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TapePainter old) => old.dotted != dotted || old.color != color;
}

/// 圓形小吃貼紙：米色底、裡面一圈虛線。
class FoodSticker extends StatelessWidget {
  const FoodSticker({super.key, required this.size, required this.child});
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: Alignment(-0.2, -0.3),
          colors: [Color(0xFFFFF8EA), QColors.sticker],
        ),
        boxShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 16, offset: Offset(0, 8))],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: CustomPaint(painter: DashedBorderPainter(circle: true)),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// 虛線框：圓形或圓角矩形。
class DashedBorderPainter extends CustomPainter {
  DashedBorderPainter({this.circle = false, this.radius = 0});
  final bool circle;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = QColors.dash
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = (Offset.zero & size).deflate(1);
    final path = Path()
      ..addRRect(circle
          ? RRect.fromRectAndRadius(rect, Radius.circular(size.shortestSide / 2))
          : RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 10) {
        canvas.drawPath(metric.extractPath(d, min(d + 6, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) => old.circle != circle || old.radius != radius;
}
