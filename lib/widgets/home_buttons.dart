import 'dart:math';

import 'package:flutter/material.dart';

/// 首頁下半部的按鈕：大胃王木招牌、每日挑戰／走透透票券橫幅、六格木板按鈕。
/// 插圖在 assets/home/（同一套手繪 Q 版圖示），框和底板都用程式畫，任何螢幕都清楚。

/// 首頁按鈕的木頭色。
abstract final class Wood {
  static const light = Color(0xFFDDA062);
  static const mid = Color(0xFFC4813F);
  static const edge = Color(0xFF8A4F22);
  static const outline = Color(0xFF5A3016);
  static const grain = Color(0x335A3016);
  static const plaque = Color(0xFFF8E6C2);
  static const plaqueEdge = Color(0xFFD9B98A);
  static const ink = Color(0xFF4A2810);
}

/// 首頁插圖的路徑。
abstract final class HomeArt {
  static const bowl = 'assets/home/bowl.png';
  static const dart = 'assets/home/dart.png';
  static const map = 'assets/home/map.png';
  static const stall = 'assets/home/stall.png';
  static const shopBag = 'assets/home/shop_bag.png';
  static const goButton = 'assets/home/go_button.png';
  static const mission = 'assets/home/mission.png';
  static const trophy = 'assets/home/trophy.png';
  static const book = 'assets/home/book.png';
  static const bulb = 'assets/home/bulb.png';
  static const gear = 'assets/home/gear.png';
  static const all = [bowl, dart, map, stall, shopBag, goButton, mission, trophy, book, bulb, gear];
}

/// 用一圈陰影描邊的字（只有一個 Text，找文字的測試找得到）。
List<Shadow> outline(Color color, {double width = 1.6}) => [
      for (var i = 0; i < 8; i++)
        Shadow(color: color, offset: Offset(cos(i * pi / 4) * width, sin(i * pi / 4) * width)),
      Shadow(color: color.withValues(alpha: 0.6), offset: Offset(0, width + 1), blurRadius: 1),
    ];

/// 按下去稍微縮小、放開彈回來。
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _press(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 70),
          child: widget.child,
        ),
      ),
    );
  }
}

/// 木板：圓角、深色外框、底下一條厚邊，面上有幾條木紋和四顆釘子。
class WoodPanel extends StatelessWidget {
  const WoodPanel({super.key, required this.child, this.radius = 14, this.depth = 4, this.seed = 0});
  final Widget child;
  final double radius;
  final double depth;

  /// 木紋的亂數種子，每塊木板紋路不一樣。
  final int seed;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _WoodPainter(radius: radius, depth: depth, seed: seed),
      child: Padding(padding: EdgeInsets.only(bottom: depth), child: child),
    );
  }
}

class _WoodPainter extends CustomPainter {
  _WoodPainter({required this.radius, required this.depth, required this.seed});
  final double radius;
  final double depth;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final face = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, size.height - depth), Radius.circular(radius));
    final edge =
        RRect.fromRectAndRadius(Rect.fromLTWH(0, depth, size.width, size.height - depth), Radius.circular(radius));
    canvas.drawRRect(
        edge.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0x55000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawRRect(edge, Paint()..color = Wood.edge);
    canvas.drawRRect(edge, _stroke(Wood.outline, 2));
    canvas.drawRRect(
      face,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Wood.light, Wood.mid],
        ).createShader(face.outerRect),
    );
    canvas.save();
    canvas.clipRRect(face);
    // 木紋：幾條橫向的彎曲細線
    final rnd = Random(seed);
    final grain = _stroke(Wood.grain, 1.3);
    final lines = max(3, (face.height / 16).round());
    for (var i = 0; i < lines; i++) {
      final y = face.top + (i + 0.5) * face.height / lines + (rnd.nextDouble() - 0.5) * 4;
      final x0 = rnd.nextDouble() * size.width * 0.3;
      final x1 = size.width * (0.7 + rnd.nextDouble() * 0.3);
      final bend = (rnd.nextDouble() - 0.5) * 6;
      canvas.drawPath(
        Path()
          ..moveTo(x0, y)
          ..quadraticBezierTo((x0 + x1) / 2, y + bend, x1, y),
        grain,
      );
    }
    // 上緣的亮邊
    canvas.drawLine(
        Offset(radius * 0.7, 2.5), Offset(size.width - radius * 0.7, 2.5), _stroke(const Color(0x55FFF1D6), 2));
    canvas.restore();
    canvas.drawRRect(face, _stroke(Wood.outline, 2));
    // 四個角的釘子
    final nail = Paint()..color = const Color(0xFF7A4720);
    final shine = Paint()..color = const Color(0x88FFE4B8);
    for (final p in [
      Offset(7, 7),
      Offset(size.width - 7, 7),
      Offset(7, face.bottom - 7),
      Offset(size.width - 7, face.bottom - 7),
    ]) {
      canvas.drawCircle(p, 2.2, nail);
      canvas.drawCircle(p - const Offset(0.6, 0.6), 0.8, shine);
    }
  }

  @override
  bool shouldRepaint(_WoodPainter old) => old.radius != radius || old.depth != depth || old.seed != seed;
}

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// 有東西可以領時，貼在按鈕右上角的紅色緞帶徽章。
class RibbonBadge extends StatelessWidget {
  const RibbonBadge({super.key, this.size = 24});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size * 1.3), painter: _RibbonPainter());
}

class _RibbonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    final dark = Paint()..color = const Color(0xFFA9231B);
    // 兩條剪成燕尾的緞帶尾巴
    for (final dir in [-1.0, 1.0]) {
      final x = r + dir * r * 0.42;
      canvas.drawPath(
        Path()
          ..moveTo(x - r * 0.3, r)
          ..lineTo(x + r * 0.3, r)
          ..lineTo(x + r * 0.32 + dir * r * 0.12, size.height)
          ..lineTo(x + dir * r * 0.06, size.height - r * 0.28)
          ..lineTo(x - r * 0.32 + dir * r * 0.12, size.height)
          ..close(),
        dark,
      );
    }
    canvas.drawCircle(c + const Offset(0, 1.5), r, Paint()..color = const Color(0x66000000));
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFE0453A));
    canvas.drawCircle(c, r, _stroke(const Color(0xFFFFF1DC), 1.8));
    canvas.drawCircle(c, r * 0.58, Paint()..color = const Color(0xFFC9332A));
    canvas.drawCircle(c, r * 0.58, _stroke(const Color(0x99FFD7C2), 1.2));
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => false;
}

/// 首頁下面的木板方塊按鈕：插圖凸出木板上緣，下面寫名稱；dot 表示有獎勵可以領。
class HomeTile extends StatelessWidget {
  const HomeTile({
    super.key,
    required this.buttonKey,
    required this.image,
    required this.label,
    required this.onTap,
    this.dot = false,
    this.seed = 0,
    this.height = 84,
  });

  final String buttonKey;
  final String image;
  final String label;
  final VoidCallback onTap;
  final bool dot;
  final int seed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final art = height * 0.66;
    return PressScale(
      key: ValueKey(buttonKey),
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              top: art * 0.16,
              child: WoodPanel(
                seed: seed,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 5),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: TextStyle(
                          color: const Color(0xFFFFF6E4),
                          // 木板高度 84 時是 15 號字，跟著木板高度縮放
                          fontSize: (height * 0.18).clamp(10.0, 17.0),
                          fontWeight: FontWeight.w800,
                          shadows: outline(Wood.outline),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: -art * 0.1,
              left: 0,
              right: 0,
              child: Image.asset(image, height: art, excludeFromSemantics: true),
            ),
            if (dot) Positioned(top: art * 0.06, right: -3, child: RibbonBadge(key: ValueKey('${buttonKey}_dot'))),
          ],
        ),
      ),
    );
  }
}

/// 每日挑戰、夜市走透透的票券橫幅：四角有缺口、上緣掛三角旗，左邊大插圖，右邊名稱和一塊小吊牌。
class ModeBanner extends StatelessWidget {
  const ModeBanner({
    super.key,
    required this.buttonKey,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.colors,
    this.dot = false,
    this.dim = false,
    this.height = 72,
    this.titleSpacing = 2,
  });

  final String buttonKey;
  final String image;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// 上、下兩色（漸層）、外框和厚邊用的深色。
  final BannerColors colors;
  final bool dot;
  final bool dim;
  final double height;

  /// 標題字距。加寬時下面的吊牌仍維持字距 2 時的寬度，不跟著拉長。
  final double titleSpacing;

  TextStyle _titleStyle(double spacing) => TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w900,
        letterSpacing: spacing,
        height: 1.15,
        shadows: outline(colors.ink),
      );

  @override
  Widget build(BuildContext context) {
    final plaqueWidth = (TextPainter(
      text: TextSpan(text: title, style: _titleStyle(2)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout())
        .width;
    return Opacity(
      opacity: dim ? 0.55 : 1,
      child: PressScale(
        key: ValueKey(buttonKey),
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _TicketPainter(colors),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(2, 6, 6, 4 + 3),
                    child: Row(
                      children: [
                        Image.asset(image, width: height * 0.9, height: height * 0.9, excludeFromSemantics: true),
                        // 名稱和吊牌依剩下空間等比放大或縮小，填滿橫幅
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(title, maxLines: 1, textAlign: TextAlign.center, style: _titleStyle(titleSpacing)),
                                const SizedBox(height: 3),
                                Container(
                                  constraints: BoxConstraints(minWidth: plaqueWidth),
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Wood.plaque,
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(color: colors.ink, width: 1.5),
                                  ),
                                  // 夜市名稱比較長時字縮小，整行都看得到
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      subtitle,
                                      maxLines: 1,
                                      style: TextStyle(color: colors.ink, fontSize: 13, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // 上緣一串三角旗
              Positioned(
                top: -7,
                left: 18,
                right: 18,
                height: 18,
                child: IgnorePointer(child: CustomPaint(painter: _BuntingPainter())),
              ),
              if (dot) Positioned(top: -8, right: -4, child: RibbonBadge(key: ValueKey('${buttonKey}_dot'), size: 22)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 票券橫幅的配色。
class BannerColors {
  const BannerColors({required this.top, required this.bottom, required this.ink, required this.edge});
  final Color top;
  final Color bottom;

  /// 外框和字的描邊。
  final Color ink;

  /// 底下的厚邊。
  final Color edge;

  static const red = BannerColors(
    top: Color(0xFFEF6A5A),
    bottom: Color(0xFFD44A3C),
    ink: Color(0xFF8A2018),
    edge: Color(0xFF9E2A20),
  );
  static const green = BannerColors(
    top: Color(0xFF6CC9A0),
    bottom: Color(0xFF3FA57A),
    ink: Color(0xFF1E6346),
    edge: Color(0xFF2A7A56),
  );
}

class _TicketPainter extends CustomPainter {
  _TicketPainter(this.colors);
  final BannerColors colors;
  static const depth = 4.0;
  static const notch = 9.0;

  Path _shape(Rect r) {
    final base = Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)));
    final cuts = Path();
    for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      cuts.addOval(Rect.fromCircle(center: c, radius: notch));
    }
    return Path.combine(PathOperation.difference, base, cuts);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final face = _shape(Rect.fromLTWH(0, 0, size.width, size.height - depth));
    final edge = _shape(Rect.fromLTWH(0, depth, size.width, size.height - depth));
    canvas.drawPath(
        edge.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0x55000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawPath(edge, Paint()..color = colors.edge);
    canvas.drawPath(edge, _stroke(colors.ink, 2));
    canvas.drawPath(
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.top, colors.bottom],
        ).createShader(Offset.zero & size),
    );
    // 內圈米色虛線
    final inner = _shape(Rect.fromLTWH(5, 5, size.width - 10, size.height - depth - 10));
    final dash = _stroke(const Color(0xAAFFF1D6), 1.4);
    for (final metric in inner.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, min(d + 4, metric.length)), dash);
      }
    }
    canvas.drawPath(face, _stroke(colors.ink, 2.2));
  }

  @override
  bool shouldRepaint(_TicketPainter old) => old.colors != colors;
}

/// 一條微微下垂的繩子，掛著四色三角旗。
class _BuntingPainter extends CustomPainter {
  static const _flags = [Color(0xFFFFCB45), Color(0xFF4FA3E0), Color(0xFFE5483C), Color(0xFF5CC08A)];

  @override
  void paint(Canvas canvas, Size size) {
    final sag = size.height * 0.35;
    double yAt(double x) => 2 + sag * sin(pi * x / size.width);
    final rope = Path()..moveTo(0, yAt(0));
    for (var x = 0.0; x <= size.width; x += 4) {
      rope.lineTo(x, yAt(x));
    }
    canvas.drawPath(rope, _stroke(const Color(0xFF5A3016), 1.2));
    final count = max(4, (size.width / 18).floor());
    final step = size.width / count;
    for (var i = 0; i < count; i++) {
      final x0 = i * step + step * 0.15;
      final x1 = x0 + step * 0.7;
      final mid = (x0 + x1) / 2;
      final tri = Path()
        ..moveTo(x0, yAt(x0))
        ..lineTo(x1, yAt(x1))
        ..lineTo(mid, yAt(mid) + size.height * 0.55)
        ..close();
      canvas.drawPath(tri, Paint()..color = _flags[i % _flags.length]);
      canvas.drawPath(tri, _stroke(const Color(0x885A3016), 0.8));
    }
  }

  @override
  bool shouldRepaint(_BuntingPainter old) => false;
}

/// 夜市大胃王的木頭招牌：兩角紅白遮雨棚、上緣一串燈泡，左邊一碗牛肉麵，中間米色吊牌寫名稱和最高分，右邊紅色「開吃」。
class EndlessSign extends StatelessWidget {
  const EndlessSign({
    super.key,
    required this.title,
    required this.subtitle,
    required this.go,
    required this.onTap,
    this.height = 96,
    this.buttonKey = 'endless',
    this.image = HomeArt.bowl,
    this.goBadge = '🔥',
    this.dot = false,
    this.goMaxHeight = 62,
    this.goImage,
    this.titleGap = 3,
  });

  final String title;
  final String subtitle;
  final String go;
  final VoidCallback onTap;
  final double height;

  /// 測試和螢幕報讀用的 key（首頁「開始遊戲」也用這塊招牌）。
  final String buttonKey;

  /// 左邊的插圖。
  final String image;

  /// 右邊按鈕右上角的小圖。
  final String goBadge;

  /// 右上角紅點（有東西可以領、今天還沒玩）。
  final bool dot;

  /// 右邊按鈕最高多高。
  final double goMaxHeight;

  /// 右邊按鈕改用整張圖（字畫在圖上，[go] 給螢幕報讀）。
  final String? goImage;

  /// 標題和下面小牌子之間的距離。
  final double titleGap;

  @override
  Widget build(BuildContext context) {
    const awningH = 20.0;
    // 招牌比較高時（首頁的開始遊戲），左圖和右邊按鈕不跟著無限放大，中間的字才有空間
    final art = min(height * 0.92, 96.0);
    final goH = min(height * 0.68, goMaxHeight);
    return PressScale(
      key: ValueKey(buttonKey),
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              top: awningH * 0.55,
              child: WoodPanel(
                seed: 7,
                radius: 16,
                depth: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(2, 10, 8, 5),
                  child: Row(
                    children: [
                      // 碗可以稍微超出木板上下緣，看起來比較大
                      SizedBox(
                        width: art,
                        child: OverflowBox(
                          maxHeight: art,
                          child: Image.asset(image, width: art, height: art, excludeFromSemantics: true),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _plaque(context),
                        ),
                      ),
                      // 按鈕跟著招牌高度縮放
                      SizedBox(
                        height: goH,
                        child: goImage != null
                            ? Image.asset(goImage!, height: goH, semanticLabel: go)
                            : FittedBox(fit: BoxFit.contain, child: _goButton()),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // 上緣的燈串，從左邊遮雨棚拉到右邊
            const Positioned(
              top: awningH * 0.35,
              left: 46,
              right: 46,
              height: 14,
              child: IgnorePointer(child: CustomPaint(painter: _StringLightsPainter())),
            ),
            const Positioned(
                top: 0, left: -6, width: 58, height: awningH, child: CustomPaint(painter: AwningPainter())),
            const Positioned(
                top: 0, right: -6, width: 58, height: awningH, child: CustomPaint(painter: AwningPainter())),
            if (dot)
              Positioned(
                top: awningH * 0.55 - 4,
                right: -2,
                child: Container(
                  key: ValueKey('${buttonKey}_dot'),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5473B),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 中間的米色吊牌：名稱，下面一條小緞帶寫最高分。
  Widget _plaque(BuildContext context) {
    TextStyle titleStyle(double spacing) => TextStyle(
          color: Colors.white,
          fontSize: 21,
          fontWeight: FontWeight.w900,
          letterSpacing: spacing,
          height: 1.15,
          shadows: outline(Wood.outline),
        );
    const spacing = 14.0;
    // 最高分框維持原本的寬度：照字距 6 時的標題寬度量出來，不跟著標題拉寬
    final plaqueWidth = (TextPainter(
      text: TextSpan(text: title, style: titleStyle(6)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout())
        .width;
    // 依中間剩下的空間等比放大或縮小，填滿木板不留大片空白
    return FittedBox(
      fit: BoxFit.contain,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 跟每日挑戰／走透透一樣：純白字加深色描邊，不加框
          Text(title, maxLines: 1, textAlign: TextAlign.center, style: titleStyle(spacing)),
          SizedBox(height: titleGap),
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: plaqueWidth),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
              decoration: BoxDecoration(
                color: Wood.plaque,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Wood.plaqueEdge, width: 1.2),
              ),
              child: Text(
                subtitle,
                maxLines: 1,
                style: const TextStyle(color: Wood.ink, fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 右邊紅色的「開吃」按鈕，右上角一小簇火。
  Widget _goButton() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 7, 12, 9),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF26A50), Color(0xFFD23C2C)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF7E1C12), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0xFF9C2A1C), offset: Offset(0, 3)),
              BoxShadow(color: Color(0x55000000), offset: Offset(0, 5), blurRadius: 4),
            ],
          ),
          child: Text(
            go,
            style: TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
              shadows: outline(const Color(0xFF7E1C12), width: 1.4),
            ),
          ),
        ),
        Positioned(top: -10, right: -6, child: Text(goBadge, style: const TextStyle(fontSize: 16))),
      ],
    );
  }
}

/// 紅白條紋的小遮雨棚，下緣是一排半圓。
class AwningPainter extends CustomPainter {
  const AwningPainter({this.stripes = 5});

  /// 幾條條紋（單數，兩邊才都是紅的）。
  final int stripes;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / stripes;
    final body = size.height * 0.62;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, 2, size.width, body + w / 2), const Radius.circular(3)),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    for (var i = 0; i < stripes; i++) {
      final paint = Paint()..color = i.isEven ? const Color(0xFFE5473B) : const Color(0xFFFFF3DE);
      final r = Rect.fromLTWH(i * w, 0, w, body);
      canvas.drawRect(r, paint);
      canvas.drawArc(Rect.fromLTWH(i * w, body - w / 2, w, w), 0, pi, true, paint);
    }
    final outline = _stroke(const Color(0xFF7E1C12), 1.4);
    canvas.drawLine(Offset.zero, Offset(size.width, 0), outline);
    for (var i = 0; i < stripes; i++) {
      canvas.drawArc(Rect.fromLTWH(i * w, body - w / 2, w, w), 0, pi, false, outline);
    }
    canvas.drawLine(Offset(0, 0), Offset(0, body), outline);
    canvas.drawLine(Offset(size.width, 0), Offset(size.width, body), outline);
  }

  @override
  bool shouldRepaint(AwningPainter old) => old.stripes != stripes;
}

/// 下垂的電線掛一排暖黃色小燈泡，每顆有一點光暈。
class _StringLightsPainter extends CustomPainter {
  const _StringLightsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sag = size.height * 0.45;
    double yAt(double x) => 1 + sag * sin(pi * x / size.width);
    final wire = Path()..moveTo(0, yAt(0));
    for (var x = 0.0; x <= size.width; x += 4) {
      wire.lineTo(x, yAt(x));
    }
    canvas.drawPath(wire, _stroke(const Color(0xFF3A2414), 1.1));
    final count = max(5, (size.width / 22).floor());
    final glow = Paint()
      ..color = const Color(0x88FFD36B)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    final bulb = Paint()..color = const Color(0xFFFFE08A);
    for (var i = 0; i < count; i++) {
      final x = (i + 0.5) * size.width / count;
      final c = Offset(x, yAt(x) + 4);
      canvas.drawCircle(c, 4.5, glow);
      canvas.drawCircle(c, 2.6, bulb);
    }
  }

  @override
  bool shouldRepaint(_StringLightsPainter old) => false;
}

/// 掛在招牌下面的小木牌（連續天數），兩條短繩吊著。
class HangingTag extends StatelessWidget {
  const HangingTag({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 60,
          height: 6,
          child: CustomPaint(painter: _TagStringsPainter()),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 3),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF1D4), Color(0xFFF1D7A6)],
            ),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: Wood.outline, width: 1.8),
            boxShadow: const [BoxShadow(color: Color(0x55000000), offset: Offset(0, 2), blurRadius: 3)],
          ),
          child: Text(text, style: const TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w900)),
        ),
      ],
    );
  }
}

class _TagStringsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rope = _stroke(const Color(0xFF8A6238), 1.6);
    canvas.drawLine(Offset(size.width * 0.2, 0), Offset(size.width * 0.2, size.height), rope);
    canvas.drawLine(Offset(size.width * 0.8, 0), Offset(size.width * 0.8, size.height), rope);
  }

  @override
  bool shouldRepaint(_TagStringsPainter old) => false;
}
