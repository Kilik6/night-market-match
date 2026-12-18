import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// 結算視窗的外觀：後面是攤位屋頂和木柱，中間是發光的暖黃外框、放射光，
/// 最上面是緞帶招牌標題，四周有會閃的星星。
/// [child] 放在外框裡面（成績紙卡和按鈕）。
class ResultFrame extends StatefulWidget {
  const ResultFrame({super.key, required this.title, required this.child, this.onClose, this.closeLabel});

  final String title;
  final Widget child;

  /// 有給的話右上角多一個 X 按鈕。
  final VoidCallback? onClose;

  /// X 按鈕的無障礙標籤。
  final String? closeLabel;

  /// 緞帶招牌的高度，外框上方要留一半給它。
  static const ribbonHeight = 58.0;

  @override
  State<ResultFrame> createState() => _ResultFrameState();
}

class _ResultFrameState extends State<ResultFrame> with SingleTickerProviderStateMixin {
  /// 星星閃幾輪就停（一直動會分散注意力，也讓畫面永遠不會靜止）。
  static const _cycles = 3;

  late final AnimationController _twinkle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400 * _cycles));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 減少動態效果時星星不閃，停在半亮
    if (MediaQuery.of(context).disableAnimations) {
      _twinkle
        ..stop()
        ..value = 0.5;
    } else if (!_twinkle.isAnimating && _twinkle.value == 0) {
      _twinkle.forward();
    }
  }

  @override
  void dispose() {
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const top = ResultFrame.ribbonHeight / 2;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 攤位屋頂和木柱，在外框後面
        const Positioned(
          top: top - 44,
          left: -18,
          right: -18,
          height: 70,
          child: IgnorePointer(child: CustomPaint(painter: _RoofPainter())),
        ),
        Positioned(
          top: top + 20,
          bottom: 12,
          left: -6,
          width: 12,
          child: const IgnorePointer(child: _Post()),
        ),
        Positioned(
          top: top + 20,
          bottom: 12,
          right: -6,
          width: 12,
          child: const IgnorePointer(child: _Post()),
        ),
        Padding(
          padding: const EdgeInsets.only(top: top),
          child: _GlowFrame(child: widget.child),
        ),
        // 星星：畫在整個視窗上，不擋點擊
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _twinkle,
              builder: (context, _) => CustomPaint(painter: _SparklePainter(_twinkle.value * _cycles)),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 8,
          right: 8,
          height: ResultFrame.ribbonHeight,
          child: _Ribbon(title: widget.title),
        ),
        // X 按鈕壓在外框右上角，放在緞帶上面；整顆都在 Stack 範圍內才點得到
        if (widget.onClose != null)
          Positioned(
            top: ResultFrame.ribbonHeight / 2 - 6,
            right: 0,
            child: _CloseButton(onPressed: widget.onClose!, label: widget.closeLabel),
          ),
      ],
    );
  }
}

/// 暖黃發光外框＋上方放射光。
class _GlowFrame extends StatelessWidget {
  const _GlowFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE3A3), Color(0xFFF7B25C)],
        ),
        boxShadow: [
          BoxShadow(color: NightColors.glow.withValues(alpha: 0.55), blurRadius: 28, spreadRadius: 2),
        ],
      ),
      padding: const EdgeInsets.all(5),
      // 背景和放射光自己裁圓角；內容不裁，小吃裝飾才能壓在外框上
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFE29A), Color(0xFFFFF2D2), NightColors.paper],
                    stops: [0, 0.4, 1],
                  ),
                ),
                child: CustomPaint(painter: _SunburstPainter()),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// 外框上方往外放射的光條。
class _SunburstPainter extends CustomPainter {
  const _SunburstPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, 34);
    final radius = size.width * 0.9;
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.55);
    // 光條畫在自己的圖層，下面的淡出只擦光條，不會擦到外框的底色
    canvas.saveLayer(Offset.zero & size, Paint());
    const rays = 14;
    for (var i = 0; i < rays; i++) {
      // 只畫下半圈（往下放射），每條光 1/2 格寬
      final a = math.pi * (i / rays) + math.pi / (rays * 4);
      final b = a + math.pi / (rays * 2);
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + radius * math.cos(a), center.dy + radius * math.sin(a))
        ..lineTo(center.dx + radius * math.cos(b), center.dy + radius * math.sin(b))
        ..close();
      canvas.drawPath(path, paint);
    }
    // 光條往下淡出，不要干擾下面的成績
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
          stops: [0.2, 0.6],
        ).createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SunburstPainter oldDelegate) => false;
}

/// 緞帶招牌：中間一條橘色帶子，兩端往後折，標題是深咖啡字加白邊。
class _Ribbon extends StatelessWidget {
  const _Ribbon({required this.title});

  final String title;

  /// 標題字：粉圓體、深咖啡色，粗的奶油色圓滑描邊，描邊下面再一層淡咖啡色落影。
  static const titleStyle = TextStyle(
    // 圓體：jf open 粉圓（只有一種粗細，粗體由系統加粗）
    fontFamily: 'Huninn',
    fontSize: 25,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
    height: 1.15,
    color: Color(0xFF5A3418),
  );

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _RibbonPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(44, 6, 44, 12),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(
              header: true,
              // 描邊和落影用 CustomPaint 畫在字的後面，畫面上只有一個 Text
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: CustomPaint(
                  painter: _TitleOutlinePainter(title, titleStyle),
                  child: Text(title, style: titleStyle),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 在標題字後面畫：先畫往下偏的淡咖啡色落影，再畫奶油色的粗描邊（圓角接點，邊緣平滑）。
class _TitleOutlinePainter extends CustomPainter {
  _TitleOutlinePainter(this.text, this.style);

  final String text;
  final TextStyle style;

  TextPainter _layout(Size size, Paint paint) => TextPainter(
        text: TextSpan(text: text, style: style.copyWith(color: null, foreground: paint)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);

  @override
  void paint(Canvas canvas, Size size) {
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color;
    _layout(size, stroke(const Color(0xFF8A4E1C).withValues(alpha: 0.45), 7)).paint(canvas, const Offset(0, 2.5));
    _layout(size, stroke(const Color(0xFFFFF4DE), 7)).paint(canvas, Offset.zero);
  }

  @override
  bool shouldRepaint(_TitleOutlinePainter oldDelegate) => oldDelegate.text != text || oldDelegate.style != style;
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height - 6; // 留一點給陰影
    const tail = 26.0; // 兩端尾巴的寬度
    const drop = 10.0; // 尾巴比中間低多少

    // 兩端往後折的尾巴（深一點的橘色）
    final tailPaint = Paint()..color = const Color(0xFFD9822B);
    for (final left in [true, false]) {
      final x0 = left ? 0.0 : w;
      final dir = left ? 1.0 : -1.0;
      final path = Path()
        ..moveTo(x0 + dir * tail * 1.4, drop)
        ..lineTo(x0, drop)
        ..lineTo(x0 + dir * tail * 0.55, drop + (h - drop) / 2)
        ..lineTo(x0, h)
        ..lineTo(x0 + dir * tail * 1.4, h)
        ..close();
      canvas.drawPath(path, tailPaint);
    }

    // 中間的帶子，微微往上彎
    final band = Path()
      ..moveTo(tail, 4)
      ..quadraticBezierTo(w / 2, -4, w - tail, 4)
      ..lineTo(w - tail, h - 8)
      ..quadraticBezierTo(w / 2, h - 16, tail, h - 8)
      ..close();
    canvas.drawShadow(band, Colors.black, 3, false);
    canvas.drawPath(
      band,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFD08A), Color(0xFFF5A44A)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    // 帶子內側的細框
    canvas.drawPath(
      band,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFFFF1D6).withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) => false;
}

/// 攤位屋頂：深咖啡色梯形，畫幾條木板線。
class _RoofPainter extends CustomPainter {
  const _RoofPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final roof = Path()
      ..moveTo(24, 0)
      ..lineTo(w - 24, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF4A2E20));
    final plank = Paint()
      ..color = const Color(0xFF2F1C13)
      ..strokeWidth = 1.5;
    for (var i = 1; i < 10; i++) {
      final t = i / 10;
      canvas.drawLine(Offset(24 + (w - 48) * t, 0), Offset(w * t, h), plank);
    }
    // 屋簷下緣
    canvas.drawRect(Rect.fromLTWH(0, h - 6, w, 6), Paint()..color = const Color(0xFF6B4330));
  }

  @override
  bool shouldRepaint(_RoofPainter oldDelegate) => false;
}

class _Post extends StatelessWidget {
  const _Post();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          gradient: const LinearGradient(colors: [Color(0xFF3A2318), Color(0xFF5C3A28), Color(0xFF3A2318)]),
        ),
      );
}

/// 四周的彩色星星和小光點，各自錯開時間閃。
class _SparklePainter extends CustomPainter {
  _SparklePainter(this.t);

  final double t;

  // (x 比例, y 比例, 大小, 顏色, 相位)；x 小於 0 或大於 1 代表在外框外面一點
  static const _stars = [
    (0.06, 0.10, 9.0, Color(0xFF8FD3FF), 0.0),
    (0.20, 0.04, 6.0, Color(0xFFC9A2FF), 0.3),
    (0.86, 0.05, 8.0, Color(0xFFFFB0C8), 0.55),
    (0.96, 0.14, 7.0, Color(0xFFFFE08A), 0.8),
    (-0.01, 0.34, 7.0, Color(0xFFFFE08A), 0.2),
    (1.01, 0.38, 8.0, Color(0xFF8FD3FF), 0.65),
    (0.02, 0.62, 6.0, Color(0xFFC9A2FF), 0.45),
    (0.99, 0.66, 7.0, Color(0xFFFFB0C8), 0.1),
    (0.94, 0.90, 6.0, Color(0xFFFFE08A), 0.35),
    (0.05, 0.94, 5.0, Color(0xFF8FD3FF), 0.75),
  ];

  // 左右兩側的圓角五角星（像參考圖那種糖果色星星）：(x 比例, y 比例, 半徑, 顏色, 相位, 轉角)
  static const _fiveStars = [
    (-0.03, 0.20, 11.0, Color(0xFFB58CF0), 0.1, -0.2),
    (0.05, 0.93, 8.0, Color(0xFF7ED98A), 0.6, 0.15),
    (-0.03, 0.72, 9.0, Color(0xFFFFD34E), 0.35, 0.3),
    (0.02, 0.84, 8.0, Color(0xFFFF9F5A), 0.85, -0.1),
    (1.03, 0.20, 10.0, Color(0xFF6FA8F5), 0.45, 0.2),
    (0.97, 0.30, 12.0, Color(0xFFFF9F5A), 0.0, -0.15),
    (1.02, 0.42, 9.0, Color(0xFF7FD6E6), 0.7, 0.1),
    (1.0, 0.76, 8.0, Color(0xFFB58CF0), 0.25, -0.25),
  ];

  /// 圓角五角星：先填色，再用同色粗線描一圈把尖角磨圓，最後一圈淡淡的白邊。
  static void _drawFiveStar(Canvas canvas, Offset c, double r, Color color, double turn, double alpha) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.5;
      final a = -math.pi / 2 + turn + i * math.pi / 5;
      final p = Offset(c.dx + rr * math.cos(a), c.dy + rr * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.55
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFFFFAEE).withValues(alpha: alpha * 0.85),
    );
    final fill = Paint()..color = color.withValues(alpha: alpha);
    canvas.drawPath(path, fill);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.3
        ..strokeJoin = StrokeJoin.round
        ..color = color.withValues(alpha: alpha),
    );
  }

  static const _dots = [
    (0.32, 0.02, 0.15),
    (0.66, 0.03, 0.5),
    (0.10, 0.48, 0.85),
    (0.92, 0.52, 0.25),
    (0.04, 0.80, 0.6),
    (0.97, 0.80, 0.95),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    double glow(double phase) => 0.35 + 0.65 * (0.5 + 0.5 * math.sin(2 * math.pi * (t + phase)));

    for (final (x, y, r, color, phase) in _stars) {
      final a = glow(phase);
      final c = Offset(size.width * x, size.height * y);
      final s = r * 1.6 * (0.8 + 0.2 * a);
      final path = Path()
        ..moveTo(c.dx, c.dy - s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s)
        ..close();
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: a));
    }
    for (final (x, y, r, color, phase, turn) in _fiveStars) {
      // 五角星不要閃太兇：亮度在 0.75～1 之間
      final a = 0.75 + 0.25 * (0.5 + 0.5 * math.sin(2 * math.pi * (t + phase)));
      _drawFiveStar(canvas, Offset(size.width * x, size.height * y), r, color, turn, a);
    }
    for (final (x, y, phase) in _dots) {
      canvas.drawCircle(
        Offset(size.width * x, size.height * y),
        3.0,
        Paint()..color = const Color(0xFFFFF3C4).withValues(alpha: glow(phase)),
      );
    }
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) => oldDelegate.t != t;
}

/// 成績紙卡：奶油色圓角卡，每一行之間有細分隔線；[emphasis] 那一行放大加粗（總分）。
/// 紙卡左右和下方擺小吃圖當裝飾。
class ResultScoreCard extends StatelessWidget {
  const ResultScoreCard({super.key, required this.rows, this.header, this.decor});

  /// 每一行的內容。
  final List<Widget> rows;

  /// 紙卡最上面額外的內容（例如星星）。
  final Widget? header;

  /// 換掉左邊、左下、右下的小吃裝飾（例如撈金魚放金魚），依序三個。沒給就用小吃。
  final List<Widget>? decor;

  static const _foods = (
    left: 'assets/foods/bubble_tea.png',
    bottomLeft: 'assets/foods/chicken_cutlet.png',
    bottomRight: 'assets/foods/oyster_omelette.png',
  );

  @override
  Widget build(BuildContext context) {
    final divider = Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: const Color(0xFFE8D6B5),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 6),
          // 內容只有一兩行時（時間到）紙卡不要太矮，三個小吃才擺得開、不擠成一團
          constraints: const BoxConstraints(minHeight: 150),
          alignment: Alignment.center,
          padding: const EdgeInsets.fromLTRB(26, 14, 26, 22),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFAEE),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF0DDB8), width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFFB07020).withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 2)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) ...[header!, const SizedBox(height: 6)],
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) divider,
                Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: rows[i]),
              ],
            ],
          ),
        ),
        // 小吃裝飾：左邊珍奶、左下雞排、右下蚵仔煎，只露出一部分，不擋到文字中間
        Positioned(left: -44, top: 34, child: _decor(0) ?? _food(_foods.left, 72, -0.12)),
        Positioned(left: -40, bottom: -14, child: _decor(1) ?? _food(_foods.bottomLeft, 76, -0.2)),
        Positioned(right: -42, bottom: -16, child: _decor(2) ?? _food(_foods.bottomRight, 84, 0.1)),
      ],
    );
  }

  Widget? _decor(int i) {
    final d = decor;
    if (d == null || i >= d.length) return null;
    return IgnorePointer(child: ExcludeSemantics(child: d[i]));
  }

  static Widget _food(String asset, double size, double turns) => IgnorePointer(
        child: ExcludeSemantics(
          child: Transform.rotate(
            angle: turns,
            child: Image.asset(asset, width: size, height: size),
          ),
        ),
      );
}

/// 右上角的 X：深咖啡圓底、白框、白色叉叉。
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed, this.label});

  final VoidCallback onPressed;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        key: const ValueKey('dialog_close'),
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        // 點擊範圍 48×48，比看到的圓大一點
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF6B3A1E),
                border: Border.all(color: const Color(0xFFFFF1D6), width: 2.5),
                boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 2))],
              ),
              child: const Icon(Icons.close_rounded, size: 22, color: Color(0xFFFFF6E3)),
            ),
          ),
        ),
      ),
    );
  }
}

/// 捲動區域的裁切：上下照常裁（捲動時不蓋到按鈕），左右放寬，讓小吃裝飾可以超出紙卡。
class HorizontalOverflowClipper extends CustomClipper<Rect> {
  const HorizontalOverflowClipper(this.overflow);

  final double overflow;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-overflow, 0, size.width + overflow, size.height);

  @override
  bool shouldReclip(HorizontalOverflowClipper oldClipper) => oldClipper.overflow != overflow;
}

/// 小一號的發光卡片：跟結算視窗同樣的暖黃外框和奶油色底（不含屋頂、緞帶、小吃），給確認框用。
class GlowCard extends StatelessWidget {
  const GlowCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => _GlowFrame(child: child);
}

/// 粉圓體、深咖啡字、奶油色描邊加落影的標題（不含緞帶）。
class OutlinedTitle extends StatelessWidget {
  const OutlinedTitle(this.text, {super.key, this.fontSize = 24});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final style = _Ribbon.titleStyle.copyWith(fontSize: fontSize);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: CustomPaint(
          painter: _TitleOutlinePainter(text, style),
          child: Text(text, style: style, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
