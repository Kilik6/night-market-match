import 'dart:math';

import 'package:flutter/material.dart';

import 'street_art.dart';

/// 慶祝彩帶（開張、攤車換外觀、買裝潢）：從上方飄落、邊轉邊左右擺，最後淡掉。
class ConfettiPainter extends CustomPainter {
  ConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    Color(0xFFFFD25A),
    Color(0xFFD44A3C),
    Color(0xFF4FB3E8),
    Color(0xFF6CCB7A),
    Color(0xFFF58BC2),
    Color(0xFFFFFFFF),
  ];

  static final _pieces = () {
    final r = Random(7);
    return [
      for (var i = 0; i < 46; i++)
        (
          x: r.nextDouble(),
          delay: r.nextDouble() * 0.35,
          speed: 0.7 + r.nextDouble() * 0.6,
          sway: r.nextDouble() * 2 * pi,
          spin: (r.nextDouble() - 0.5) * 14,
          color: _colors[i % _colors.length],
          w: 5.0 + r.nextDouble() * 4,
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final fade = 1 - ((progress - 0.75) / 0.25).clamp(0.0, 1.0);
    final paint = Paint();
    for (final p in _pieces) {
      final t = ((progress - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;
      final y = -20 + t * p.speed * (size.height + 40);
      final x = p.x * size.width + sin(p.sway + t * 9) * 14;
      paint.color = p.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * t);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.w, height: p.w * 0.5), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter old) => old.progress != progress;
}

/// 把整段動畫的進度 [t] 換成 [a]～[b] 之間的 0～1。
double partyPhase(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

/// 攤車換外觀時，新攤位背後旋轉的金色光芒。
class PartyRaysPainter extends CustomPainter {
  PartyRaysPainter({required this.progress, required this.center});
  final double progress;
  final Offset center;

  @override
  void paint(Canvas canvas, Size size) {
    final show = partyPhase(progress, 0.2, 0.32) * (1 - partyPhase(progress, 0.82, 1));
    if (show <= 0) return;
    const rays = 14;
    const radius = 210.0;
    final paint = Paint()
      ..shader =
          const RadialGradient(colors: [Color(0xB3FFE08A), Color(0x55FFC24A), Color(0x00FFC24A)], stops: [0, 0.5, 1])
              .createShader(Rect.fromCircle(center: Offset.zero, radius: radius));
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(progress * 1.6)
      ..scale(0.5 + 0.5 * show);
    paint.color = Colors.white.withValues(alpha: show);
    final path = Path();
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * pi / rays;
      path
        ..moveTo(0, 0)
        ..lineTo(cos(a - 0.11) * radius, sin(a - 0.11) * radius)
        ..lineTo(cos(a + 0.11) * radius, sin(a + 0.11) * radius)
        ..close();
    }
    canvas
      ..drawPath(path, paint)
      ..restore();
  }

  @override
  bool shouldRepaint(PartyRaysPainter old) => old.progress != progress || old.center != center;
}

/// 攤車換外觀的瞬間：一團煙往兩邊散開、加一下閃光。[ground] 是攤位腳下的位置。
class PartySmokePainter extends CustomPainter {
  PartySmokePainter({required this.progress, required this.ground});
  final double progress;
  final Offset ground;

  static final _puffs = () {
    final r = Random(11);
    return [
      for (var i = 0; i < 22; i++)
        (
          dx: (r.nextDouble() - 0.5) * 2,
          up: r.nextDouble(),
          size: 12 + r.nextDouble() * 16,
          delay: r.nextDouble() * 0.2
        )
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = partyPhase(progress, 0.14, 0.46);
    if (t > 0 && t < 1) {
      for (final p in _puffs) {
        final q = partyPhase(t, p.delay, 1);
        if (q <= 0) continue;
        final out = Curves.easeOutCubic.transform(q);
        final at = ground + Offset(p.dx * (50 + 70 * out), -p.up * (30 + 110 * out) + 4);
        canvas.drawCircle(
            at,
            p.size * (0.5 + out),
            Paint()
              ..color = const Color(0xFFFFF4DC).withValues(alpha: 0.8 * (1 - q))
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9));
      }
    }
    final flash = partyPhase(progress, 0.16, 0.2) * (1 - partyPhase(progress, 0.2, 0.34));
    if (flash > 0) {
      canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFF6D8).withValues(alpha: 0.6 * flash));
    }
  }

  @override
  bool shouldRepaint(PartySmokePainter old) => old.progress != progress;
}

/// 換上裝潢時，從那件裝潢的範圍往外冒的小星星。
class SparklePainter extends CustomPainter {
  SparklePainter({required this.progress, required this.area});
  final double progress;
  final Rect area;

  static const _colors = [Color(0xFFFFE27A), Color(0xFFFFFFFF), Color(0xFFFFB84A)];
  static final _stars = () {
    final r = Random(5);
    return [
      for (var i = 0; i < 18; i++)
        (
          x: r.nextDouble(),
          y: r.nextDouble(),
          delay: r.nextDouble() * 0.4,
          size: 5 + r.nextDouble() * 6,
          color: _colors[i % 3]
        )
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in _stars) {
      final t = partyPhase(progress, 0.25 + s.delay, 0.6 + s.delay);
      if (t <= 0 || t >= 1) continue;
      final from = Offset(area.left + s.x * area.width, area.top + s.y * area.height);
      final at = from + (from - area.center) * (0.35 * t) + Offset(0, -14 * t);
      final r = s.size * sin(pi * t);
      final path = Path();
      for (var i = 0; i < 8; i++) {
        final a = i * pi / 4 + t;
        final d = i.isEven ? r : r * 0.32;
        final p = at + Offset(cos(a) * d, sin(a) * d);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path..close(), Paint()..color = s.color.withValues(alpha: 1 - t * 0.4));
    }
  }

  @override
  bool shouldRepaint(SparklePainter old) => old.progress != progress || old.area != area;
}

/// 慶祝用的紅底金字橫幅，彈出來再淡掉。
class PartyBanner extends StatelessWidget {
  const PartyBanner(this.text, {super.key, required this.progress});
  final String text;
  final double progress;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: partyPhase(progress, 0.36, 0.4) * (1 - partyPhase(progress, 0.92, 1)),
        child: Transform.scale(
          scale: Curves.elasticOut.transform(partyPhase(progress, 0.36, 0.6)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: StreetColors.red,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: StreetColors.gold, width: 2.5),
              boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 3))],
            ),
            child: Text(
              text,
              style: const TextStyle(
                  color: StreetColors.gold, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2),
            ),
          ),
        ),
      );
}

/// 剛換上的裝潢登場：招牌掉下來晃兩下、燈串垂下來閃亮、擺飾落地彈跳。
enum DecorEntrance {
  swing,
  drape,
  drop;

  Widget apply(double t, Widget child) {
    switch (this) {
      case DecorEntrance.swing:
        final fall = Curves.bounceOut.transform(partyPhase(t, 0, 0.45));
        final swing = partyPhase(t, 0.2, 1);
        return Transform.translate(
          offset: Offset(0, -46 * (1 - fall)),
          child: Transform.rotate(
            angle: 0.16 * (1 - swing) * sin(swing * 5 * pi),
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      case DecorEntrance.drape:
        final blink = partyPhase(t, 0.35, 0.8);
        return Transform.translate(
          offset: Offset(0, -56 * (1 - Curves.easeOutBack.transform(partyPhase(t, 0, 0.4)))),
          child: Opacity(
            opacity: blink <= 0 || blink >= 1 ? 1 : 0.65 + 0.35 * cos(blink * 6 * pi).abs(),
            child: child,
          ),
        );
      case DecorEntrance.drop:
        final land = partyPhase(t, 0.16, 0.7);
        final squash = land <= 0 || land >= 1 ? 0.0 : sin(land * 3 * pi) * 0.14 * (1 - land);
        return Transform.translate(
          offset: Offset(0, -150 * (1 - Curves.bounceOut.transform(partyPhase(t, 0, 0.5)))),
          child:
              Transform.scale(scaleX: 1 + squash, scaleY: 1 - squash, alignment: Alignment.bottomCenter, child: child),
        );
    }
  }
}
