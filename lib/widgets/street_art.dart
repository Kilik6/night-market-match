import 'dart:math';

import 'package:flutter/material.dart';

import '../game/stall_decor.dart';
import '../l10n/l10n.dart';
import 'coin.dart';
import 'home_buttons.dart';

/// 夜市街的大插畫（原圖 5668×1365）。
const streetArtAsset = 'assets/street/street.jpg';

/// 插畫的寬度（以圖高 576 計）：原本 1728，撈金魚攤旁邊插了冠軍攤位那一格（tools/make_champion_slot.swift）後變寬。
/// 插畫上的座標都以這個單位計，撈金魚攤（含）以左的位置跟原本一樣，金幣攤以右都往右移了 221。
/// 之後最右邊又加了兩間即將開張（tools/make_soon_slots.swift），再寬 442。
const streetArtWidth = 2391.0;

/// 夜市街插畫，照畫面上實際要的寬度 [displayWidth]（邏輯像素）解碼。
///
/// 原圖整張解碼約 22MB，低階手機第一次畫會卡好幾秒；改成只解碼螢幕需要的大小。
/// 寬度取 256 的倍數，捲動或稍微改變大小時共用同一份快取，不會一直重新解碼。
ImageProvider streetArtImage(BuildContext context, double displayWidth) {
  final px = displayWidth * MediaQuery.devicePixelRatioOf(context);
  final width = min(5668, max(256, (px / 256).ceil() * 256));
  return ResizeImage(const AssetImage(streetArtAsset), width: width, policy: ResizeImagePolicy.fit);
}

/// 夜市街和我的攤位共用的顏色與圖：Q 版小人、對話泡泡、燈串。全部用程式畫，不另外放圖檔。
abstract final class StreetColors {
  static const night = Color(0xFF241D47);
  static const ground = Color(0xFF3B3168);
  static const groundEdge = Color(0xFF5B4E92);
  static const panel = Color(0xFF3A2F6B);
  static const panelBorder = Color(0xFF4B4080);
  static const ink = Color(0xFF1E1838);
  static const mist = Color(0xFFCFC6F2);
  static const cream = Color(0xFFFFF3DE);
  static const gold = Color(0xFFFFD25A);
  static const goldInk = Color(0xFF6B3A08);
  static const goldEdge = Color(0xFFA2580A);
  static const green = Color(0xFF3FA57A);
  static const greenInk = Color(0xFF1E6346);
  static const red = Color(0xFFD44A3C);
  static const redInk = Color(0xFF8A2018);
  static const shutter = Color(0xFF6E6590);
}

/// 我的攤位的外觀：攤車升到 Lv.4、Lv.7、Lv.10，之後每三級（Lv.13～28）和 Lv.30 各換一次。
/// 圖片由 tools/make_stall_looks.swift 產生（Lv.13 以後用 `tall` 模式：多層樓，街上的範圍往上加高）。
enum StallLook {
  cart(1, HomeArt.stall, null, null, null),
  bigCart(4, 'assets/street/stall_lv4.png', 'assets/street/mine_lv4.jpg', Rect.fromLTRB(0.315, 0.262, 0.685, 0.345),
      Rect.fromLTRB(251, 226, 330, 244)),
  shop(7, 'assets/street/stall_lv7.png', 'assets/street/mine_lv7.jpg', Rect.fromLTRB(0.27, 0.318, 0.725, 0.385),
      Rect.fromLTRB(242, 231, 339, 249)),
  famous(10, 'assets/street/stall_lv10.png', 'assets/street/mine_lv10.jpg', Rect.fromLTRB(0.265, 0.385, 0.735, 0.452),
      Rect.fromLTRB(240, 229, 341, 248)),
  oldShop(13, 'assets/street/stall_lv13.png', 'assets/street/mine_lv13.jpg', Rect.fromLTRB(0.305, 0.417, 0.693, 0.509),
      Rect.fromLTRB(239, 265, 340, 286), tall: true),
  goldTower(16, 'assets/street/stall_lv16.png', 'assets/street/mine_lv16.jpg', Rect.fromLTRB(0.307, 0.609, 0.692, 0.668),
      Rect.fromLTRB(239, 267, 340, 286), tall: true),
  brickHouse(19, 'assets/street/stall_lv19.png', 'assets/street/mine_lv19.jpg', Rect.fromLTRB(0.305, 0.599, 0.693, 0.669),
      Rect.fromLTRB(239, 263, 340, 286), tall: true),
  baroque(22, 'assets/street/stall_lv22.png', 'assets/street/mine_lv22.jpg', Rect.fromLTRB(0.304, 0.656, 0.696, 0.713),
      Rect.fromLTRB(239, 276, 341, 297), tall: true),
  neon(25, 'assets/street/stall_lv25.png', 'assets/street/mine_lv25.jpg', Rect.fromLTRB(0.304, 0.651, 0.696, 0.708),
      Rect.fromLTRB(239, 277, 341, 297), tall: true),
  pagoda(28, 'assets/street/stall_lv28.png', 'assets/street/mine_lv28.jpg', Rect.fromLTRB(0.304, 0.655, 0.696, 0.712),
      Rect.fromLTRB(239, 276, 341, 297), tall: true),
  headquarters(30, 'assets/street/stall_lv30.png', 'assets/street/mine_lv30.jpg', Rect.fromLTRB(0.304, 0.655, 0.696, 0.712),
      Rect.fromLTRB(239, 277, 341, 297), tall: true);

  const StallLook(this.fromLevel, this.art, this.streetArt, this.signOnArt, this.signOnStreet, {this.tall = false});

  /// 多層樓的外觀：街上的圖連同上面的夜空一起蓋（[streetRect] 比較高）。
  final bool tall;

  /// [streetArt] 蓋在夜市街插畫上的範圍（以圖寬 1728 計）。
  Rect get streetRect => tall
      ? const Rect.fromLTWH(337 / 4096 * 1728, 0, 680 / 4096 * 1728, 960 / 4096 * 1728)
      : const Rect.fromLTWH(387 / 4096 * 1728, 290 / 4096 * 1728, 576 / 4096 * 1728, 670 / 4096 * 1728);

  /// 從哪一級開始換成這個外觀。
  final int fromLevel;

  /// 攤位頁用的去背圖。
  final String art;

  /// 夜市街上蓋在我的攤位那一格的圖；最初的攤車本來就畫在插畫上，所以是 null。
  final String? streetArt;

  /// 木招牌寫字的範圍：在 [art] 上的比例、在夜市街插畫上的座標（以圖寬 1728 計）。
  final Rect? signOnArt;
  final Rect? signOnStreet;

  /// 換上的招牌在夜市街上的中心點，和燈串掛在棚子上的上緣（以圖寬 1728 計）。
  Offset get decorSignOnStreet => switch (this) {
        StallLook.cart => const Offset(285.5, 197),
        StallLook.bigCart => const Offset(290, 236),
        StallLook.shop => const Offset(290, 241),
        StallLook.famous => const Offset(290, 239),
        StallLook.oldShop => const Offset(290, 275),
        StallLook.goldTower => const Offset(290, 277),
        StallLook.brickHouse => const Offset(290, 274),
        StallLook.baroque || StallLook.pagoda => const Offset(290, 286),
        StallLook.neon || StallLook.headquarters => const Offset(290, 287),
      };
  double get lightsTopOnStreet => switch (this) {
        StallLook.cart => 128,
        StallLook.bigCart => 170,
        StallLook.shop => 186,
        StallLook.famous => 182,
        StallLook.oldShop || StallLook.goldTower => 240,
        StallLook.brickHouse => 239,
        StallLook.headquarters => 253,
        StallLook.baroque || StallLook.neon || StallLook.pagoda => 254,
      };

  /// 多層樓外觀的屋頂（最高點）在夜市街上的 y（以圖高 576 計）；一般攤位是 null（跟著插畫上攤位的頂）。
  double? get roofOnStreet => switch (this) {
        StallLook.oldShop => 170,
        StallLook.goldTower => 64,
        StallLook.brickHouse => 61,
        StallLook.baroque || StallLook.pagoda => 44,
        StallLook.neon => 50,
        StallLook.headquarters => 45,
        _ => null,
      };

  /// 換上的招牌在 [art] 上的中心點（比例）。
  Offset get decorSignOnArt => signOnArt?.center ?? const Offset(0.5, 0.37);

  /// 外觀名稱（升級慶祝用）；最初的攤車沒有名稱。
  String get label => switch (this) {
        StallLook.cart => '',
        StallLook.bigCart => l10n.stall59,
        StallLook.shop => l10n.stall60,
        StallLook.famous => l10n.stall61,
        StallLook.oldShop => l10n.stallLookOldShop,
        StallLook.goldTower => l10n.stallLookGoldTower,
        StallLook.brickHouse => l10n.stallLookBrickHouse,
        StallLook.baroque => l10n.stallLookBaroque,
        StallLook.neon => l10n.stallLookNeon,
        StallLook.pagoda => l10n.stallLookPagoda,
        StallLook.headquarters => l10n.stallLookHeadquarters,
      };

  static StallLook of(int level) => values.lastWhere((l) => level >= l.fromLevel);
}

/// 頭上的白色對話泡泡。
class SpeechBubble extends StatelessWidget {
  const SpeechBubble(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Wood.outline, width: 1.5),
        ),
        child:
            Text(text, maxLines: 1, style: const TextStyle(color: Wood.ink, fontSize: 12, fontWeight: FontWeight.w900)),
      );
}

/// 一串掛在頭上的小燈泡；[dim] 時只亮一半。
class BulbString extends StatelessWidget {
  const BulbString({super.key, this.dim = false, this.height = 34});
  final bool dim;
  final double height;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: SizedBox(height: height, child: CustomPaint(painter: _BulbPainter(dim), size: Size.infinite)),
      );
}

class _BulbPainter extends CustomPainter {
  _BulbPainter(this.dim);
  final bool dim;
  static const _colors = [Color(0xFFFFD76A), Color(0xFFFF8A6A), Color(0xFFFFD76A), Color(0xFF8FD6FF)];

  @override
  void paint(Canvas canvas, Size size) {
    // 每 400 寬垂一段
    final spans = max(1, (size.width / 400).round());
    final spanW = size.width / spans;
    double yAt(double x) => 6 + (size.height - 14) * sin(pi * ((x % spanW) / spanW));
    final wire = Path()..moveTo(0, yAt(0));
    for (var x = 4.0; x <= size.width; x += 4) {
      wire.lineTo(x, yAt(x));
    }
    canvas.drawPath(
        wire,
        Paint()
          ..color = const Color(0xFF151030)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    final count = max(4, (size.width / 44).floor());
    for (var i = 0; i < count; i++) {
      final x = (i + 0.5) * size.width / count;
      final y = yAt(x) + 4;
      final on = !dim || i.isOdd;
      final c = on ? _colors[i % _colors.length] : StreetColors.shutter;
      if (on) canvas.drawCircle(Offset(x, y), 8, Paint()..color = c.withValues(alpha: dim ? 0.12 : 0.22));
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = c);
    }
  }

  @override
  bool shouldRepaint(_BulbPainter old) => old.dim != dim;
}

/// 攤位木招牌上的名字：奶油色字加深褐描邊，太長自動縮小。
class StallSignText extends StatelessWidget {
  const StallSignText(this.name, {super.key, this.textKey});
  final String name;
  final Key? textKey;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          name,
          key: textKey,
          maxLines: 1,
          style: TextStyle(
            color: const Color(0xFFFCEDCC),
            fontSize: 40,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            shadows: outline(const Color(0xFF45210D), width: 2.4),
          ),
        ),
      );
}

/// 換上的招牌：圖加上攤位名稱。[width] 是招牌寬度。
class StallDecorSign extends StatelessWidget {
  const StallDecorSign(this.decor, this.name, {super.key, required this.width, this.textKey});
  final StallDecor decor;
  final String name;
  final double width;
  final Key? textKey;

  /// 圖的長寬比、寫字的範圍（比例）、字的顏色。
  (double, Rect, Color, List<Shadow>?) get _style => switch (decor) {
        StallDecor.signLightbox => (
            480 / 158,
            const Rect.fromLTRB(0.1, 0.18, 0.9, 0.82),
            const Color(0xFFB5301F),
            null,
          ),
        StallDecor.signNeon => (
            480 / 140,
            const Rect.fromLTRB(0.17, 0.2, 0.83, 0.82),
            const Color(0xFFFFF6C8),
            const [Shadow(color: Color(0xFFFF5FA8), blurRadius: 14), Shadow(color: Color(0xFFFF5FA8), blurRadius: 5)],
          ),
        _ => (
            480 / 150,
            const Rect.fromLTRB(0.12, 0.33, 0.88, 0.88),
            const Color(0xFF5A2E12),
            null,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final (ratio, area, color, shadows) = _style;
    final height = width / ratio;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(child: Image.asset(decor.image, fit: BoxFit.fill, excludeFromSemantics: true)),
          Positioned(
            left: width * area.left,
            top: height * area.top,
            width: width * area.width,
            height: height * area.height,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                key: textKey,
                maxLines: 1,
                style: TextStyle(
                    color: color, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 2, shadows: shadows),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 攤位頁和裝潢視窗的按鈕；[onTap] 是 null 時變淡、不能按。
class StreetButton extends StatelessWidget {
  const StreetButton({
    super.key,
    required this.label,
    required this.color,
    required this.edge,
    required this.onTap,
    this.textColor = Colors.white,
    this.height = 44,
    this.fontSize = 15,
  });
  final String label;
  final Color color;
  final Color edge;
  final VoidCallback? onTap;
  final Color textColor;
  final double height;
  final double fontSize;

  @override
  Widget build(BuildContext context) => PressScale(
        onTap: onTap ?? () {},
        child: Opacity(
          opacity: onTap != null ? 1 : 0.45,
          child: Container(
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: edge, width: 2.2),
              boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 3))],
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: CoinText(label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    shadows: textColor == Colors.white ? outline(edge, width: 1.1) : null,
                  )),
            ),
          ),
        ),
      );
}

/// 粗圓角的 V 字箭頭（夜市街左右換攤的按鈕用）。
class ChevronPainter extends CustomPainter {
  const ChevronPainter({required this.left, required this.color, this.width = 5});

  final bool left;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final d = left ? 1.0 : -1.0;
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w / 2 + d * w * 0.12, h * 0.28)
        ..lineTo(w / 2 - d * w * 0.14, h / 2)
        ..lineTo(w / 2 + d * w * 0.12, h * 0.72),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(ChevronPainter old) => old.left != left || old.color != color || old.width != width;
}
