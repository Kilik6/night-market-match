import 'dart:math';

import 'package:flutter/material.dart';

import '../game/rival.dart';
import '../l10n/l10n.dart';
import 'coin.dart';
import 'home_buttons.dart';
import 'rival_card.dart';
import 'street_art.dart';

/// 擂台的街景：左邊我的攤位、右邊對手的攤位，這週收入越多，攤前客人越多、燈光越亮。
class RivalStalls extends StatefulWidget {
  const RivalStalls({super.key, required this.week, required this.now, required this.look});

  final RivalWeek week;
  final DateTime now;

  /// 我的攤車現在的外觀。
  final StallLook look;

  /// 收入到大勝目標時攤前有幾位客人（小贏約 5 位、雖敗猶榮約 3 位）。
  static const maxCrowd = 8;

  /// 這個收入攤前有幾位客人：有收入至少 1 位。
  static int crowdOf(int coins, int gold) =>
      coins <= 0 ? 0 : (maxCrowd * coins / max(1, gold)).round().clamp(1, maxCrowd);

  @override
  State<RivalStalls> createState() => _RivalStallsState();
}

class _RivalStallsState extends State<RivalStalls> with SingleTickerProviderStateMixin {
  /// 客人原地輕輕跳、金幣往上飄的循環。
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  static const _height = 208.0;
  static const _roadTop = 124.0;
  static const _stallFeet = 138.0;
  static const _stallH = 96.0;
  static const _personH = 48.0;

  static const _myCrowd = [
    'walker_8',
    'walker_1',
    'fan_girl',
    'walker_2',
    'walker_6',
    'fan_office',
    'walker_5',
    'influencer',
  ];
  static const _rivalCrowd = [
    'walker_3',
    'fan_cap',
    'tour_girl',
    'reporter',
    'tour_boy',
    'tour_auntie',
    'tour_guide',
    'kid_boy_sit',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _anim.stop();
      _anim.value = 0;
    } else if (!_anim.isAnimating) {
      _anim.repeat();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final week = widget.week;
    final gold = week.goal(RivalTier.gold);
    final mine = week.earned;
    final theirs = week.rivalEarned(widget.now);
    return Column(
      children: [
        Container(
          key: const ValueKey('rival_stalls'),
          height: _height,
          foregroundDecoration:
              BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Wood.outline, width: 2)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _StreetPainter(
                        left: (mine / max(1, gold)).clamp(0.0, 1.0), right: (theirs / max(1, gold)).clamp(0.0, 1.0)),
                  ),
                ),
                Positioned.fill(
                  child: Row(
                    children: [
                      Expanded(
                        child: _side(
                          id: 'me',
                          name: l10n.rival12,
                          coins: mine,
                          crowd: RivalStalls.crowdOf(mine, gold),
                          people: _myCrowd,
                          stall: widget.look.art,
                          owner: mine > 0 && mine >= theirs ? 'player_smug' : 'player',
                          leading: mine > theirs,
                          tag: StreetColors.gold,
                          ink: StreetColors.goldInk,
                        ),
                      ),
                      Expanded(
                        child: _side(
                          id: 'rival',
                          name: rivalName(week.rival),
                          coins: theirs,
                          crowd: RivalStalls.crowdOf(theirs, gold),
                          people: _rivalCrowd,
                          stall: 'assets/street/rival_${week.rival.id}_stall.png',
                          owner: 'rival_${week.rival.id}',
                          leading: theirs > mine,
                          tag: const Color(0xFFF26A3A),
                          ink: Colors.white,
                          mirror: true,
                        ),
                      ),
                    ],
                  ),
                ),
                // 中間的 VS
                Positioned(
                  left: 0,
                  right: 0,
                  top: 62,
                  child: Center(
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: StreetColors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: StreetColors.cream, width: 2.5),
                        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2))],
                      ),
                      child: const Text('VS',
                          style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // 三個等級的目標，達到的變金色
        Row(
          children: [
            for (final (i, (tier, medal)) in const [
              (RivalTier.bronze, '🥉'),
              (RivalTier.silver, '🥈'),
              (RivalTier.gold, '🥇'),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  key: ValueKey('rival_medal_${tier.name}'),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  decoration: BoxDecoration(
                    color: mine >= week.goal(tier) ? StreetColors.gold : const Color(0xFFFFFAEE),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: mine >= week.goal(tier) ? StreetColors.goldEdge : Wood.plaqueEdge, width: 1.5),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: CoinText('$medal ${CoinText.marker} ${week.goal(tier)}',
                        style: const TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// 一邊的攤位：上面名牌、攤子和老闆、前面兩排客人、最下面是收入。[mirror] 是右邊，左右相反。
  Widget _side({
    required String id,
    required String name,
    required int coins,
    required int crowd,
    required List<String> people,
    required String stall,
    required String owner,
    required bool leading,
    required Color tag,
    required Color ink,
    bool mirror = false,
  }) =>
      LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        // 靠外側站老闆，攤子往中間靠一點
        double x(double fromOuter) => mirror ? w - fromOuter : fromOuter;
        Widget box(double center, double top, double width, double height, Widget child) =>
            Positioned(left: center - width / 2, top: top, width: width, height: height, child: child);
        Widget person(String file, {Key? key, bool flip = false}) => Transform.flip(
              flipX: flip,
              child: Image.asset('assets/street/$file.png',
                  key: key, fit: BoxFit.contain, gaplessPlayback: true, excludeFromSemantics: true),
            );
        // 兩排，每排最多 4 位；後排先畫、左右錯開半格
        final gap = min(30.0, (w - 34) / 3.6);
        Offset spot(int i) {
          final front = i.isEven;
          final n = i ~/ 2;
          return Offset(w / 2 + (n - 1.5) * gap + (front ? -gap / 4 : gap / 4), front ? 182 : 164);
        }

        // 客人先從中間站起，人少時才不會散在角落
        const order = [2, 5, 4, 3, 0, 7, 6, 1];
        final spots = [for (var i = 0; i < crowd; i++) (file: people[i], at: spot(order[i]), seed: i)]
          ..sort((a, b) => a.at.dy.compareTo(b.at.dy));
        return AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            final t = _anim.value;
            final coinT = (t + (mirror ? 0.5 : 0)) % 1;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                box(
                  x(w * 0.56),
                  _stallFeet - _stallH,
                  _stallH * 1.1,
                  _stallH,
                  ColorFiltered(
                    // 還沒有生意：燈暗下來
                    colorFilter: crowd == 0
                        ? const ColorFilter.matrix([.55, 0, 0, 0, 0, 0, .55, 0, 0, 0, 0, 0, .62, 0, 0, 0, 0, 0, 1, 0])
                        : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                    child: Image.asset(stall,
                        fit: BoxFit.contain, alignment: Alignment.bottomCenter, excludeFromSemantics: true),
                  ),
                ),
                box(x(24), _stallFeet + 8 - 62, 48, 62, person(owner, key: ValueKey('rival_owner_$id'))),
                for (final p in spots)
                  box(
                    p.at.dx,
                    // 輪流輕輕跳，人多看起來就熱鬧
                    p.at.dy - _personH - 4 * max(0.0, sin((t * 2 + p.seed * 0.37) * 2 * pi)),
                    44,
                    _personH,
                    person(p.file, key: ValueKey('rival_crowd_${id}_${p.seed}')),
                  ),
                // 有生意就冒金幣
                if (crowd > 0 && _anim.isAnimating)
                  box(
                    x(w * 0.56),
                    78 - 34 * coinT,
                    16,
                    16,
                    Opacity(opacity: sin(coinT * pi).clamp(0.0, 1.0), child: const CoinIcon(size: 16)),
                  ),
                Positioned(
                  left: 6,
                  right: 6,
                  top: 20,
                  height: 21,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _pill(
                        Text(leading ? '🔥 $name' : name,
                            key: ValueKey('rival_name_$id'),
                            style: TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w900)),
                        tag),
                  ),
                ),
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 5,
                  height: 20,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _pill(
                        CoinText('${CoinText.marker} $coins',
                            key: ValueKey('rival_coins_$id'),
                            style: const TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w900)),
                        Wood.plaque),
                  ),
                ),
              ],
            );
          },
        );
      });

  Widget _pill(Widget child, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Wood.outline, width: 1.5),
        ),
        child: child,
      );
}

/// 夜空、燈串、石板路；[left]、[right]（0～1）是兩邊攤位後面的燈光有多亮。
class _StreetPainter extends CustomPainter {
  const _StreetPainter({required this.left, required this.right});
  final double left, right;

  static const _roadTop = _RivalStallsState._roadTop;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final sky = Rect.fromLTWH(0, 0, w, _roadTop);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E1838), Color(0xFF453677)],
        ).createShader(sky),
    );
    canvas.drawRect(Rect.fromLTRB(0, _roadTop, w, size.height), Paint()..color = const Color(0xFF7A6A66));
    canvas.drawRect(Rect.fromLTRB(0, _roadTop, w, _roadTop + 4), Paint()..color = const Color(0xFFA8958A));
    final seam = Paint()
      ..strokeWidth = 1.5
      ..color = const Color(0x40402A1A);
    for (final (row, y) in [146.0, 168.0, 190.0].indexed) {
      canvas.drawLine(Offset(0, y), Offset(w, y), seam);
      for (var x = row.isEven ? 20.0 : 46.0; x < w; x += 52) {
        canvas.drawLine(Offset(x, y), Offset(x - 6, min(size.height, y + 22)), seam);
      }
    }
    // 攤位的燈光照在天空和地上
    for (final (x, v) in [(w * 0.27, left), (w * 0.73, right)]) {
      if (v <= 0) continue;
      final r = Rect.fromCircle(center: Offset(x, 112), radius: w * 0.3);
      canvas.drawRect(
        Rect.fromLTRB(x < w / 2 ? 0 : w / 2, 0, x < w / 2 ? w / 2 : w, size.height),
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFFC861).withValues(alpha: 0.2 + 0.6 * v),
            const Color(0x00FFC861),
          ]).createShader(r),
      );
    }
    // 燈串
    double lineY(double x) => 4 + 9 * sin(x / w * pi);
    final line = Path()..moveTo(0, lineY(0));
    for (var x = 0.0; x <= w; x += 8) {
      line.lineTo(x, lineY(x));
    }
    canvas.drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xFF1A1433));
    const bulbs = [Color(0xFFFFD25A), Color(0xFFFF8A6B), Color(0xFF8FD3FF)];
    for (var i = 0; i < 9; i++) {
      final at = Offset(w * (i + 0.5) / 9, lineY(w * (i + 0.5) / 9) + 2);
      final color = bulbs[i % 3];
      canvas.drawCircle(at, 6, Paint()..color = color.withValues(alpha: 0.25));
      canvas.drawCircle(at, 2.6, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_StreetPainter old) => old.left != left || old.right != right;
}
