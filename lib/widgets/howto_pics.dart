import 'package:flutter/material.dart';

import '../game/card_skins.dart';
import '../game/night_market_data.dart';
import '../theme.dart';
import 'card_widget.dart';
import 'coin.dart';
import 'food_icon.dart';
import 'q_home_art.dart';

/// 玩法說明用的小圖：用遊戲裡真的牌、小吃、星星拼出來，少字多圖。

/// 一張小牌：[food] 是 null 就是蓋著的牌背。[mark] 是角落的 ✓ 或 ✗。
class MiniCard extends StatelessWidget {
  const MiniCard({super.key, this.food, this.width = 30, this.mark});

  final Food? food;
  final double width;
  final String? mark;

  @override
  Widget build(BuildContext context) {
    final h = width * 1.3;
    final face = food == null
        ? CardBack(skin: skinById(defaultSkinId), width: width)
        : Container(
            decoration: BoxDecoration(
              color: NightColors.paper,
              borderRadius: BorderRadius.circular(width * 0.18),
              border: Border.all(color: NightColors.cardBorder, width: 1.5),
            ),
            alignment: Alignment.center,
            child: FoodIcon(food: food!, size: width * 0.42),
          );
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: face),
          if (mark != null)
            Positioned(
              right: -width * 0.2,
              top: -width * 0.2,
              child: Text(mark!, style: TextStyle(fontSize: width * 0.5)),
            ),
        ],
      ),
    );
  }
}

/// 一排星星（亮的 [lit] 顆，暗的補到 [of] 顆）。
class StarRow extends StatelessWidget {
  const StarRow(this.lit, {super.key, this.of = 3, this.size = 16});
  final int lit;
  final int of;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < of; i++) Opacity(opacity: i < lit ? 1 : 0.25, child: QIcon(QSvg.star, size: size)),
        ],
      );
}

/// 剩下時間和星數：一條時間條分三段，剩越多（右邊）星越多。
class StarTimeBar extends StatelessWidget {
  const StarTimeBar({super.key, this.height = 14});
  final double height;

  @override
  Widget build(BuildContext context) {
    // 左邊 1/4 一星、中間 1/4 兩星、右邊一半三星
    Widget zone(int flex, Color color, int stars, BorderRadius radius) => Expanded(
          flex: flex,
          child: Column(
            children: [
              StarRow(stars, of: stars, size: 15),
              const SizedBox(height: 4),
              Container(height: height, decoration: BoxDecoration(color: color, borderRadius: radius)),
            ],
          ),
        );
    const r = Radius.circular(8);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text('⏱️', style: TextStyle(fontSize: 18)),
        const SizedBox(width: 6),
        zone(1, const Color(0xFFE8432F), 1, const BorderRadius.horizontal(left: r)),
        const SizedBox(width: 2),
        zone(1, const Color(0xFFFFB547), 2, BorderRadius.zero),
        const SizedBox(width: 2),
        zone(2, const Color(0xFF3FBF8F), 3, const BorderRadius.horizontal(right: r)),
      ],
    );
  }
}

/// 一格圖解：上面是圖，下面一行短短的說明。
class PicPanel extends StatelessWidget {
  const PicPanel({super.key, required this.pic, required this.caption});
  final Widget pic;
  final String caption;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          SizedBox(height: 56, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: pic))),
          const SizedBox(height: 4),
          CoinText(
            caption,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF4A2A1C), fontSize: 12.5, fontWeight: FontWeight.w800, height: 1.25),
          ),
        ],
      );
}

/// 一排圖解，中間用箭頭連起來（[arrows] 是 false 就不畫箭頭，像並列的道具）。
class PicStrip extends StatelessWidget {
  const PicStrip(this.panels, {super.key, this.arrows = true});
  final List<PicPanel> panels;
  final bool arrows;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < panels.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text(arrows ? '›' : ' ',
                    style: const TextStyle(color: Color(0xFFB07A4A), fontSize: 22, fontWeight: FontWeight.w900)),
              ),
            Expanded(child: panels[i]),
          ],
        ],
      );
}

/// 幾樣東西排在一起（例如兩張牌、一條魚加金幣）。
Widget picRow(List<Widget> children, {double gap = 4}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(width: gap), children[i]],
      ],
    );
