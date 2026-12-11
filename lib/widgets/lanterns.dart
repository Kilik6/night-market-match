import 'dart:math';

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'q_home_art.dart';

/// 畫面頂端：一串小燈泡，下面掛一排會輕輕搖晃、有笑臉的紅燈籠。
class Lanterns extends StatefulWidget {
  const Lanterns({super.key, this.count = 6, this.scale = 1, this.lightOf, this.bulbs = 1});
  final int count;

  /// 小螢幕上整排縮小，1 是原尺寸（燈籠 46×84）。
  final double scale;

  /// 第 i 盞燈籠亮的程度，0 是暗、1 是全亮；不給就全亮（開場動畫用來一盞盞點亮）。
  final double Function(int i)? lightOf;

  /// 小燈泡亮到哪裡，0 是全暗、1 是全亮，從左往右亮。
  final double bulbs;

  /// 首頁和開場動畫共用的大小：扣掉瀏海和底部橫條後的高度越矮，燈籠越小。
  static double scaleFor(BuildContext context) {
    final media = MediaQuery.of(context);
    final usable = media.size.height - media.padding.vertical;
    return ((usable - 40) / 844).clamp(0.6, 1.0);
  }

  @override
  State<Lanterns> createState() => _LanternsState();
}

class _LanternsState extends State<Lanterns> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    return SizedBox(
      height: 114 * s,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 一串小燈泡，從兩端往中間垂下來
          Positioned(
            left: -6,
            right: -6,
            top: 6 * s,
            height: 40 * s,
            child: ExcludeSemantics(child: CustomPaint(painter: _StringLightsPainter(lit: widget.bulbs))),
          ),
          Positioned(
            left: 2,
            right: 2,
            top: 30 * s,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < widget.count; i++)
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      final phase = _controller.value * 2 * pi + i * 1.7;
                      return Transform.rotate(
                        angle: sin(phase) * 4 * pi / 180,
                        alignment: Alignment.topCenter,
                        child: child,
                      );
                    },
                    child: _Lantern(scale: s, long: i == 2 || i == 3, light: widget.lightOf?.call(i) ?? 1),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Lantern extends StatelessWidget {
  const _Lantern({required this.scale, required this.long, this.light = 1});
  final double scale;
  final double light;

  /// 中間兩個的流蘇長一點。
  final bool long;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // 燈籠的光暈
        Positioned(
          left: 2 * scale,
          right: 2 * scale,
          top: 14 * scale,
          height: 38 * scale,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xB3FF6E32).withValues(alpha: 0.7 * light),
                  blurRadius: 18 * scale,
                  spreadRadius: 2 * scale,
                ),
              ],
            ),
          ),
        ),
        // 還沒亮的燈籠整個壓暗
        ColorFiltered(
          colorFilter: ColorFilter.mode(Color.lerp(_unlit, Colors.white, light)!, BlendMode.modulate),
          child: QIcon(QSvg.lantern(long: long), size: 46 * scale, height: 84 * scale),
        ),
      ],
    );
  }
}

const _unlit = Color(0xFF6A4C70);

class _StringLightsPainter extends CustomPainter {
  const _StringLightsPainter({this.lit = 1});

  /// 亮到哪裡（0～1），從左往右。
  final double lit;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // 二次曲線：兩端高、中間垂下來
    final p0 = Offset(0, h * 0.2), p1 = Offset(w / 2, h * 1.2), p2 = Offset(w, h * 0.2);
    Offset at(double t) {
      final u = 1 - t;
      return p0 * (u * u) + p1 * (2 * u * t) + p2 * (t * t);
    }

    final wire = Path()
      ..moveTo(p0.dx, p0.dy)
      ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy);
    canvas.drawPath(
      wire,
      Paint()
        ..color = const Color(0xFF6A5A72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final r = h * 0.08;
    const n = 12;
    for (var i = 0; i < n; i++) {
      final on = (lit * n - i).clamp(0.0, 1.0);
      final c = at((i + 0.5) / n) + Offset(0, r * 0.6);
      if (on > 0) {
        canvas.drawCircle(
          c,
          r * 1.6,
          Paint()
            ..color = const Color(0xCCFFD36A).withValues(alpha: 0.8 * on)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 1.4),
        );
      }
      canvas.drawCircle(c, r, Paint()..color = Color.lerp(_unlit, const Color(0xFFFFE08A), on)!);
    }
  }

  @override
  bool shouldRepaint(_StringLightsPainter old) => old.lit != lit;
}

/// 一串從兩端往中間垂下來的小燈泡（不掛燈籠）。
class StringLights extends StatelessWidget {
  const StringLights({super.key, this.lit = 1});

  /// 亮到哪裡（0～1），從左往右。
  final double lit;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(painter: _StringLightsPainter(lit: lit)));
}

/// 遊戲畫面的 Q 版夜空背景：和首頁同色系的紫色漸層，頂端（瀏海旁的空白）掛一串小燈泡，
/// 最下面一點模糊的攤位暖光。刻意比首頁收斂，牌面才看得清楚。moon 是每日挑戰的月光藍。
class QGameBackdrop extends StatelessWidget {
  const QGameBackdrop({super.key, this.moon = false, this.lights = true});
  final bool moon;

  /// 頂端掛小燈泡。背景沒有延伸到狀態列時（例如商店）不掛，免得掛在畫面中間。
  final bool lights;

  @override
  Widget build(BuildContext context) {
    // 用系統的瀏海高度，不受標題列影響（有標題列的頁面，Scaffold 會把標題列高度加進 padding）
    final top = MediaQueryData.fromView(View.of(context)).padding.top;
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: moon
                    ? const [
                        Color(0xFF1E2550),
                        Color(0xFF283062),
                        Color(0xFF2E3260),
                        Color(0xFF262A50),
                        Color(0xFF1E2244)
                      ]
                    : const [QColors.skyTop, QColors.skyMid, Color(0xFF3E3058), QColors.skyLow, QColors.skyBottom],
                stops: const [0, 0.3, 0.55, 0.8, 1],
              ),
            ),
          ),
          // 頂端的暖光（月光是藍白色）
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 0.9,
                colors:
                    moon ? const [Color(0x338FA8FF), Color(0x008FA8FF)] : const [Color(0x2EFFB547), Color(0x00FFB547)],
              ),
            ),
          ),
          // 最下面模糊的攤位暖光
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 140,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (l, w, c) in const [
                    (-20.0, 110.0, 0x40FF9A50),
                    (120.0, 90.0, 0x30FFB060),
                    (250.0, 150.0, 0x40FF9A50),
                  ])
                    Positioned(
                      left: l,
                      bottom: -30,
                      width: w,
                      height: 90,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color(moon ? 0x2E8FA8FF : c),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // 瀏海兩旁掛一串小燈泡；沒有瀏海的手機掛在最上緣，細細一條不擋畫面
          if (lights)
            Positioned(
              left: -6,
              right: -6,
              top: max(0.0, top - 30),
              height: 26,
              child: Opacity(opacity: moon ? 0.6 : 0.9, child: const StringLights()),
            ),
        ],
      ),
    );
  }
}
