import 'package:flutter/material.dart';

import 'home_buttons.dart';
import 'street_art.dart';

/// 木板列表頁（夜市商店、排行榜、成就、我的攤位…）共用的樣式。
abstract final class WoodText {
  /// 標題：白字描邊。
  static final title = TextStyle(
      color: Colors.white,
      fontSize: 17,
      fontWeight: FontWeight.w900,
      height: 1.25,
      shadows: outline(Wood.outline, width: 1.3));

  /// 說明：深褐色。
  static const body = TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w700, height: 1.4);

  /// 「滿級」「已領取」這類不能按的狀態。
  static const done = TextStyle(color: StreetColors.greenInk, fontSize: 15, fontWeight: FontWeight.w900);

  /// 頁面標題。
  static final page = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w900,
      letterSpacing: 2,
      shadows: outline(StreetColors.ink, width: 1.4));

  /// 分頁的字：選到的、沒選到的。
  static const tab = TextStyle(fontSize: 16, fontWeight: FontWeight.w900);
  static const tabOff = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
}

/// 上緣掛一排雨棚，[child] 往上捲時從雨棚底下收進去。
class AwningBody extends StatelessWidget {
  const AwningBody({super.key, required this.child});
  final Widget child;

  static const _height = 30.0;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned.fill(child: Padding(padding: const EdgeInsets.only(top: _height - 4), child: child)),
          const Positioned(
            top: 0,
            left: -2,
            right: -2,
            height: _height,
            child: IgnorePointer(child: CustomPaint(painter: AwningPainter(stripes: 13))),
          ),
        ],
      );
}

/// 木板左邊放圖示的米色圓盤。
class WoodDisc extends StatelessWidget {
  const WoodDisc({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: 50,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Wood.plaque,
          shape: BoxShape.circle,
          border: Border.all(color: Wood.edge, width: 2),
        ),
        child: child,
      );
}

/// 木板右邊「點進去」的金色圓箭頭。
class WoodArrow extends StatelessWidget {
  const WoodArrow({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: StreetColors.gold,
          shape: BoxShape.circle,
          border: Border.all(color: StreetColors.goldEdge, width: 2.2),
          boxShadow: const [BoxShadow(color: StreetColors.goldEdge, offset: Offset(0, 2.5))],
        ),
        child: const CustomPaint(painter: ChevronPainter(left: false, color: StreetColors.goldInk, width: 4)),
      );
}

/// 列表頁的小標題（「今日任務」「聲音」）。
class WoodHeading extends StatelessWidget {
  const WoodHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(
          color: StreetColors.cream,
          fontSize: 15,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
          shadows: outline(StreetColors.ink, width: 1.1)));
}

/// 一塊木板：左邊圓盤圖示（可以沒有）、中間標題和說明、右邊按鈕。
class WoodRow extends StatelessWidget {
  const WoodRow(
      {super.key,
      required this.seed,
      this.icon,
      required this.title,
      required this.lines,
      this.action,
      this.glow = false});

  /// 木紋的亂數種子。
  final int seed;
  final Widget? icon;
  final String title;
  final List<Widget> lines;
  final Widget? action;

  /// 外面加一圈金框（有東西可以領、使用中）。
  final bool glow;

  @override
  Widget build(BuildContext context) => Container(
        foregroundDecoration: glow
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(16), border: Border.all(color: StreetColors.gold, width: 3))
            : null,
        child: WoodPanel(
          seed: seed,
          radius: 16,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                if (icon != null) ...[WoodDisc(child: icon!), const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(title, style: WoodText.title), const SizedBox(height: 3), ...lines],
                  ),
                ),
                if (action != null) ...[const SizedBox(width: 10), action!],
              ],
            ),
          ),
        ),
      );
}

/// 木板上的進度條：深色凹槽加邊框。
class WoodBar extends StatelessWidget {
  const WoodBar({super.key, required this.value, required this.color, this.barKey, this.background = Wood.outline});

  /// 0～1。
  final double value;
  final Color color;
  final Key? barKey;

  /// 沒填滿的地方（人氣爆滿時是滿格的橘色，上面再疊金色）。
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        decoration:
            BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: Wood.outline, width: 1.5)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6.5),
          child: LinearProgressIndicator(
              key: barKey, value: value, minHeight: 12, color: color, backgroundColor: background),
        ),
      );
}

/// 從下面滑上來的木頭色視窗的外框。
const woodSheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
  side: BorderSide(color: Wood.outline, width: 2),
);

/// 米色菜單紙：字多的內容用它，比直接寫在木紋上好讀。
class PaperCard extends StatelessWidget {
  const PaperCard({super.key, required this.child, this.glow = false, this.padding = const EdgeInsets.all(12)});
  final Widget child;
  final EdgeInsets padding;

  /// 金色外框（需要馬上處理的事）。
  final bool glow;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Wood.plaque,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: glow ? StreetColors.gold : Wood.outline, width: glow ? 3 : 2),
          boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 5, offset: Offset(0, 3))],
        ),
        child: child,
      );
}
