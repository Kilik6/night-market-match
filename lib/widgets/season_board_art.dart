import 'dart:math';

import 'package:flutter/material.dart';

import '../game/night_market_data.dart';
import 'home_buttons.dart';
import 'q_home_art.dart';

/// 大胃王排行榜的裝飾：頂端燈籠串、雨棚招牌、紅布條、獎牌、立體頒獎台。
/// 全部用程式畫（字和名次會變），配色跟夜市街、說明視窗一致。

/// 獎牌和頒獎台的三種金屬色：亮面、暗面、描邊、綬帶。
class MedalColors {
  const MedalColors(this.face, this.edge, this.ink, this.ribbon);
  final Color face;
  final Color edge;
  final Color ink;
  final Color ribbon;

  static const gold = MedalColors(Color(0xFFFFD86B), Color(0xFFD99A1C), Color(0xFF7A4A00), Color(0xFFD8402E));
  static const silver = MedalColors(Color(0xFFEFF2F7), Color(0xFF9EA8B8), Color(0xFF4A5363), Color(0xFF5E7FA8));
  static const bronze = MedalColors(Color(0xFFF2B98A), Color(0xFFB0683A), Color(0xFF5E3212), Color(0xFFB8452E));

  static const places = [gold, silver, bronze];
}

/// 畫面最上面：一條橫過標題列的電線掛幾顆笑臉燈籠，兩端的燈籠垂得比較低，掛在招牌兩旁。
/// 蓋在內容上面（不擋點擊），燈籠避開返回鍵、置中的標題和右上角的金幣。
class BoardLanterns extends StatelessWidget {
  const BoardLanterns({super.key});

  static const height = 110.0;

  /// 電線的高度：中間垂下來一點。
  static double wireY(double t) => 4 + 24 * sin(pi * t);

  // （x 比例, 比電線再往下垂多少, 大小）
  static const _lanterns = [
    (0.035, 44.0, 26.0),
    (0.2, 0.0, 22.0),
    (0.29, 2.0, 18.0),
    (0.71, 2.0, 18.0),
    (0.965, 44.0, 26.0),
  ];

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: LayoutBuilder(
          builder: (context, c) => SizedBox(
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(child: CustomPaint(painter: _WirePainter())),
                for (final (x, drop, s) in _lanterns)
                  Positioned(
                    left: c.maxWidth * x - s / 2,
                    top: wireY(x),
                    child: SmallLantern(size: s, rope: drop + 2),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _WirePainter extends CustomPainter {
  const _WirePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..moveTo(0, BoardLanterns.wireY(0));
    for (var t = 0.0; t <= 1.0001; t += 0.02) {
      path.lineTo(size.width * t, BoardLanterns.wireY(t));
    }
    canvas.drawPath(path, _stroke(const Color(0xFF2A1E2E), 1.2));
  }

  @override
  bool shouldRepaint(_WirePainter old) => false;
}

/// 背景兩側遠處攤位的燈光，模糊的暖色光點（放在內容後面）。
class BoardBokeh extends StatelessWidget {
  const BoardBokeh({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(child: CustomPaint(painter: _BokehPainter()));
}

/// 遠處攤位的燈光，模糊的暖色光點。
class _BokehPainter extends CustomPainter {
  const _BokehPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(11);
    for (var i = 0; i < 14; i++) {
      final left = i.isEven;
      final x = left ? rnd.nextDouble() * size.width * 0.22 : size.width * (0.78 + rnd.nextDouble() * 0.22);
      final y = size.height * (0.05 + rnd.nextDouble() * 0.6);
      final r = 6 + rnd.nextDouble() * 12;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = (i % 3 == 0 ? const Color(0xFFFF8A4A) : const Color(0xFFFFC86B)).withValues(alpha: 0.16)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(_BokehPainter old) => false;
}

/// 招牌上面的大雨棚：木頭橫樑、紅白條紋、下緣一排半圓，兩端有柱子往下。
class BigAwningPainter extends CustomPainter {
  const BigAwningPainter({this.stripes = 11});
  final int stripes;

  @override
  void paint(Canvas canvas, Size size) {
    const beam = 9.0, post = 9.0;
    final body = size.height * 0.62;
    final inset = post * 0.5;
    final width = size.width - inset * 2;
    final w = width / stripes;
    // 柱子（被下面的招牌蓋住一半）
    for (final x in [0.0, size.width - post]) {
      final r = Rect.fromLTWH(x, beam, post, size.height - beam);
      canvas.drawRect(r, Paint()..color = Wood.mid);
      canvas.drawRect(r, _stroke(Wood.outline, 1.6));
    }
    // 影子
    canvas.drawRect(
      Rect.fromLTWH(inset, beam, width, body + w / 2),
      Paint()
        ..color = const Color(0x55000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    for (var i = 0; i < stripes; i++) {
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors:
              i.isEven ? const [Color(0xFFC93427), Color(0xFFE5473B)] : const [Color(0xFFE9D9C0), Color(0xFFFFF3DE)],
        ).createShader(Rect.fromLTWH(0, beam, 1, body));
      final x = inset + i * w;
      canvas.drawRect(Rect.fromLTWH(x, beam, w + 0.5, body - beam), paint);
      canvas.drawArc(Rect.fromLTWH(x, body - w / 2, w, w), 0, pi, true, paint);
    }
    final edge = _stroke(const Color(0xFF7E1C12), 1.6);
    for (var i = 0; i < stripes; i++) {
      canvas.drawArc(Rect.fromLTWH(inset + i * w, body - w / 2, w, w), 0, pi, false, edge);
    }
    canvas.drawLine(Offset(inset, beam), Offset(inset, body), edge);
    canvas.drawLine(Offset(size.width - inset, beam), Offset(size.width - inset, body), edge);
    // 橫樑
    final top = RRect.fromRectAndRadius(Rect.fromLTWH(-4, 0, size.width + 8, beam), const Radius.circular(3));
    canvas.drawRRect(
        top,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Wood.light, Wood.edge],
          ).createShader(top.outerRect));
    canvas.drawRRect(top, _stroke(Wood.outline, 1.8));
  }

  @override
  bool shouldRepaint(BigAwningPainter old) => old.stripes != stripes;
}

/// 紅布條：中間一條微微上彎的紅布，兩端往後折出燕尾。
class RibbonBanner extends StatelessWidget {
  const RibbonBanner({super.key, required this.child, this.width = 250, this.height = 46});
  final Widget child;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: height + 10,
        child: CustomPaint(
          painter: const _RibbonPainter(),
          child: Padding(
            padding: EdgeInsets.fromLTRB(width * 0.14, 0, width * 0.14, 12),
            child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: child)),
          ),
        ),
      );
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height - 10;
    final tail = size.width * 0.13;
    const lift = 5.0;
    const dark = Color(0xFF7A1A10);
    // 燕尾（在後面，往下偏）
    for (final left in [true, false]) {
      final x0 = left ? 0.0 : size.width;
      final dir = left ? 1.0 : -1.0;
      final p = Path()
        ..moveTo(x0 + dir * tail * 1.6, 10)
        ..lineTo(x0, 10)
        ..lineTo(x0 + dir * tail * 0.45, 10 + h * 0.5)
        ..lineTo(x0, h + 10)
        ..lineTo(x0 + dir * tail * 1.6, h + 10)
        ..close();
      canvas.drawPath(p, Paint()..color = const Color(0xFFB02A1C));
      canvas.drawPath(p, _stroke(dark, 1.8));
      // 折進去的三角陰影
      final fold = Path()
        ..moveTo(x0 + dir * tail, h + 10)
        ..lineTo(x0 + dir * tail, h - 2)
        ..lineTo(x0 + dir * tail * 1.6, h + 10)
        ..close();
      canvas.drawPath(fold, Paint()..color = const Color(0xFF6A140C));
    }
    // 主布條：上下緣都微微往上彎
    final l = tail, r = size.width - tail;
    final band = Path()
      ..moveTo(l, lift)
      ..quadraticBezierTo(size.width / 2, -lift, r, lift)
      ..lineTo(r, h + lift)
      ..quadraticBezierTo(size.width / 2, h - lift, l, h + lift)
      ..close();
    canvas.drawPath(
        band.shift(const Offset(0, 3)),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawPath(
      band,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF0604B), Color(0xFFC8321F)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, h)),
    );
    // 內側一圈金線
    final gold = Path()
      ..moveTo(l + 5, lift + 4)
      ..quadraticBezierTo(size.width / 2, -lift + 4, r - 5, lift + 4)
      ..moveTo(l + 5, h + lift - 4)
      ..quadraticBezierTo(size.width / 2, h - lift - 4, r - 5, h + lift - 4);
    canvas.drawPath(gold, _stroke(const Color(0xCCFFD36B), 1.2));
    canvas.drawPath(band, _stroke(dark, 2.2));
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => false;
}

/// 掛在燈串下的小紅燈籠（招牌兩邊）。
class SmallLantern extends StatelessWidget {
  const SmallLantern({super.key, this.size = 26, this.rope = 14});
  final double size;
  final double rope;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 1.6, height: rope, color: const Color(0xFF8A6238)),
            DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Color(0x88FF6E32), blurRadius: 10)],
              ),
              child: QIcon(QSvg.lantern(), size: size, height: size * 84 / 46),
            ),
          ],
        ),
      );
}

/// 獎牌：上面兩條斜斜的綬帶，下面金屬圓章，中間放一張小吃圖。
class SeasonMedal extends StatelessWidget {
  const SeasonMedal({super.key, required this.colors, required this.image, this.size = 64, this.mine = false});
  final MedalColors colors;
  final String image;
  final double size;

  /// 自己的那一面多一圈紅邊。
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final strap = size * 0.42;
    return SizedBox(
      width: size,
      height: size + strap * 0.7,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: strap,
            child: CustomPaint(painter: _StrapPainter(colors.ribbon)),
          ),
          Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.13),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(colors: [colors.face, colors.edge, colors.face, colors.edge, colors.face]),
              border: Border.all(color: mine ? const Color(0xFFD8402E) : colors.ink, width: mine ? 3 : 2),
              boxShadow: [
                BoxShadow(color: colors.face.withValues(alpha: 0.6), blurRadius: size * 0.25),
                const BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 3)),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Colors.white, colors.face],
                  center: const Alignment(-0.3, -0.4),
                  radius: 0.95,
                ),
                border: Border.all(color: colors.edge, width: 1.5),
              ),
              padding: EdgeInsets.all(size * 0.06),
              child: Image.asset(image, fit: BoxFit.contain, excludeFromSemantics: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _StrapPainter extends CustomPainter {
  const _StrapPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * 0.2;
    final mid = size.width / 2;
    final dark = Color.lerp(color, Colors.black, 0.35)!;
    for (final left in [true, false]) {
      final dir = left ? -1.0 : 1.0;
      final p = Path()
        ..moveTo(mid + dir * w * 1.1, 0)
        ..lineTo(mid + dir * (w * 1.1 + w), 0)
        ..lineTo(mid + dir * w * 0.2, size.height)
        ..lineTo(mid - dir * w * 0.9, size.height)
        ..close();
      canvas.drawPath(p, Paint()..color = left ? color : Color.lerp(color, Colors.white, 0.15)!);
      canvas.drawPath(p, _stroke(dark, 1.3));
    }
  }

  @override
  bool shouldRepaint(_StrapPainter old) => old.color != color;
}

/// 頒獎台的一格：上面一塊斜斜的頂面，正面中間一枚圓章寫名次（第 1 名外圈有月桂葉）。
class PodiumBlock extends StatelessWidget {
  const PodiumBlock({super.key, required this.place, required this.height});
  final int place;
  final double height;

  static const top = 16.0;

  @override
  Widget build(BuildContext context) {
    final c = MedalColors.places[place - 1];
    final emblem = place == 1 ? 46.0 : 38.0;
    return SizedBox(
      height: height + top,
      child: CustomPaint(
        painter: _PodiumPainter(c),
        child: Padding(
          padding: const EdgeInsets.only(top: top + 8),
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: emblem,
              height: emblem,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color.lerp(c.face, Colors.white, 0.4)!, c.face]),
                border: Border.all(color: c.ink.withValues(alpha: 0.6), width: 2),
              ),
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  if (place == 1) CustomPaint(painter: _LaurelPainter(c.ink.withValues(alpha: 0.5))),
                  Center(
                    child: Text('$place',
                        style: TextStyle(
                            color: c.ink.withValues(alpha: 0.75),
                            fontSize: emblem * 0.5,
                            height: 1,
                            fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PodiumPainter extends CustomPainter {
  const _PodiumPainter(this.c);
  final MedalColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const t = PodiumBlock.top;
    final front = Rect.fromLTWH(0, t, size.width, size.height - t);
    // 頂面：往後縮一點的梯形
    final lid = Path()
      ..moveTo(0, t)
      ..lineTo(size.width * 0.07, 0)
      ..lineTo(size.width * 0.93, 0)
      ..lineTo(size.width, t)
      ..close();
    canvas.drawPath(lid, Paint()..color = Color.lerp(c.face, Colors.white, 0.35)!);
    canvas.drawPath(lid, _stroke(c.ink.withValues(alpha: 0.7), 1.8));
    canvas.drawRect(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.face, c.edge],
        ).createShader(front),
    );
    // 正面上緣的亮邊、兩側的暗邊
    canvas.drawLine(Offset(3, t + 3), Offset(size.width - 3, t + 3), _stroke(const Color(0x66FFFFFF), 2));
    canvas.drawRect(Rect.fromLTWH(0, t, 6, front.height), Paint()..color = const Color(0x22000000));
    canvas.drawRect(Rect.fromLTWH(size.width - 6, t, 6, front.height), Paint()..color = const Color(0x22000000));
    canvas.drawRect(front, _stroke(c.ink.withValues(alpha: 0.7), 1.8));
  }

  @override
  bool shouldRepaint(_PodiumPainter old) => old.c != c;
}

/// 圓章兩側各一串月桂葉。
class _LaurelPainter extends CustomPainter {
  const _LaurelPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width / 2 - 5;
    final leaf = Paint()..color = color;
    for (final dir in [-1.0, 1.0]) {
      for (var i = 0; i < 5; i++) {
        final a = pi / 2 + dir * (0.5 + i * 0.42);
        final p = center + Offset(cos(a) * r, sin(a) * r);
        canvas.save();
        canvas.translate(p.dx, p.dy);
        canvas.rotate(a + dir * pi / 2 + dir * 0.5);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 3.4, height: 7), leaf);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_LaurelPainter old) => old.color != color;
}

/// 第 1 名頭上打下來的光，和幾顆閃光。
class Spotlight extends StatelessWidget {
  const Spotlight({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(child: CustomPaint(painter: _SpotPainter()));
}

class _SpotPainter extends CustomPainter {
  const _SpotPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final beam = Path()
      ..moveTo(size.width * 0.38, 0)
      ..lineTo(size.width * 0.62, 0)
      ..lineTo(size.width * 0.95, size.height)
      ..lineTo(size.width * 0.05, size.height)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x55FFE6A0), Color(0x00FFE6A0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.36),
      size.width * 0.42,
      Paint()
        ..color = const Color(0x44FFD36B)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
  }

  @override
  bool shouldRepaint(_SpotPainter old) => false;
}

/// 榜上名字配的小吃圖：名字裡有哪種小吃就用那個（替代名稱都是「形容詞＋小吃」），
/// 沒有的話照 uid 固定挑一個，每次看都一樣。
String medalFood(String name, String uid) {
  const byName = {
    '雞排': 'chicken_cutlet',
    '珍奶': 'bubble_tea',
    '奶茶': 'bubble_tea',
    '蚵仔煎': 'oyster_omelette',
    '臭豆腐': 'stinky_tofu',
    '香腸': 'sausage_bun',
    '地瓜球': 'sweet_potato_balls',
    '豆花': 'douhua',
    '玉米': 'grilled_corn',
    '愛玉': 'aiyu',
    '胡椒餅': 'pepper_bun',
    '魷魚': 'grilled_squid',
    '小籠包': 'xiaolongbao',
    '刈包': 'gua_bao',
    '芒果': 'mango_ice',
    '糖葫蘆': 'tanghulu',
    '雞蛋糕': 'egg_cake',
    '車輪餅': 'wheel_cake',
    '紅豆餅': 'wheel_cake',
    '鹽酥雞': 'chicken_cutlet',
    '滷味': 'tea_egg',
    '牛肉麵': 'beef_noodles',
    '麵線': 'oyster_vermicelli',
    '湯圓': 'tangyuan',
    '肉粽': 'zongzi',
    '布丁': 'pudding',
  };
  for (final e in byName.entries) {
    if (name.contains(e.key)) return 'assets/foods/${e.value}.png';
  }
  final hash = uid.codeUnits.fold<int>(7, (h, c) => (h * 31 + c) & 0x3fffffff);
  return foods[hash % foods.length].image!;
}

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// 夜市入口牌樓掛的上季冠軍紅布條：皇冠、「12 月大胃王冠軍」、名字、分數，下緣燕尾加金色流蘇。
/// 大小跟著街景縮放（[k] 是插畫一單位幾個點）。
class ChampionGateBanner extends StatelessWidget {
  const ChampionGateBanner({super.key, required this.title, required this.name, required this.score, required this.k});
  final String title;
  final String name;
  final String score;
  final double k;

  @override
  Widget build(BuildContext context) {
    final gold = TextStyle(color: const Color(0xFFFFE08A), fontWeight: FontWeight.w900, fontSize: 14 * k, height: 1.15);
    // 每一行各自縮到放得下：分數很長時只縮分數那行，名字不會跟著變小
    Widget line(Widget child) => FittedBox(fit: BoxFit.scaleDown, child: child);
    return CustomPaint(
      painter: const _GateBannerPainter(),
      child: Padding(
        padding: EdgeInsets.fromLTRB(7 * k, 5 * k, 7 * k, 20 * k),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 82 * k,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('👑', style: TextStyle(fontSize: 18 * k, height: 1.05)),
                SizedBox(height: 4 * k),
                line(Text(title, style: gold)),
                SizedBox(height: 3 * k),
                line(Text(name,
                    key: const ValueKey('street_gate_champion_name'),
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 24 * k,
                        height: 1.15,
                        shadows: [Shadow(color: const Color(0xFF6A140C), offset: Offset(0, 1.5 * k))]))),
                SizedBox(height: 3 * k),
                line(Text('✦ $score ✦', style: gold.copyWith(fontSize: 16 * k))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GateBannerPainter extends CustomPainter {
  const _GateBannerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final notch = h * 0.1;
    final fringe = h * 0.07;
    final bottom = h - fringe;
    final cloth = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, bottom - notch)
      ..lineTo(w / 2, bottom)
      ..lineTo(0, bottom - notch)
      ..close();
    canvas.drawPath(
        cloth.shift(Offset(0, h * 0.015)),
        Paint()
          ..color = const Color(0x77000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.03));
    canvas.drawPath(
      cloth,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD8402E), Color(0xFFA8241A)],
        ).createShader(Offset.zero & size),
    );
    // 內側金線
    final inset = w * 0.06;
    final inner = Path()
      ..moveTo(inset, inset)
      ..lineTo(w - inset, inset)
      ..lineTo(w - inset, bottom - notch - inset * 0.6)
      ..lineTo(w / 2, bottom - inset * 1.2)
      ..lineTo(inset, bottom - notch - inset * 0.6)
      ..close();
    canvas.drawPath(inner, _stroke(const Color(0xCCFFD36B), w * 0.012));
    canvas.drawPath(cloth, _stroke(const Color(0xFF6A140C), w * 0.016));
    // 流蘇：沿著燕尾下緣一排短金線
    final tassel = _stroke(const Color(0xFFF0B429), w * 0.014);
    for (var i = 0; i <= 16; i++) {
      final t = i / 16;
      final x = w * t;
      final y = t < 0.5 ? bottom - notch + notch * t * 2 : bottom - notch * (t - 0.5) * 2;
      canvas.drawLine(Offset(x, y), Offset(x, y + fringe), tassel);
    }
    // 上緣的橫桿
    final rod =
        RRect.fromRectAndRadius(Rect.fromLTWH(-w * 0.05, -h * 0.025, w * 1.1, h * 0.04), Radius.circular(h * 0.02));
    canvas.drawRRect(rod, Paint()..color = const Color(0xFFC99A3A));
    canvas.drawRRect(rod, _stroke(const Color(0xFF6A4214), w * 0.01));
  }

  @override
  bool shouldRepaint(_GateBannerPainter old) => false;
}
