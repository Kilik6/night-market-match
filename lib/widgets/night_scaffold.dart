import 'package:flutter/material.dart';

import '../theme.dart';
import 'coin.dart';
import 'lanterns.dart';
import '../l10n/l10n.dart';

/// 所有畫面共用的夜空背景：深色底加上方暖色燈光暈染。
class NightScaffold extends StatelessWidget {
  const NightScaffold(
      {super.key,
      required this.child,
      this.title,
      this.titleStyle,
      this.actions,
      this.glow = defaultGlow,
      this.background,
      this.centerTitle,
      this.qBackdrop = true});

  /// 上方暈染的顏色（每日挑戰用月光的藍色）。
  final Color glow;
  static const defaultGlow = Color(0xFFFFB547);

  final Widget child;

  /// 有標題時顯示頂端列（含返回鍵）。
  final String? title;

  /// 標題的字，預設是米色粗體。
  final TextStyle? titleStyle;
  final List<Widget>? actions;

  /// 標題要不要置中；沒給照平台（iPhone 置中、Android 靠左）。
  final bool? centerTitle;

  /// 給的話用這個漸層當整個背景，取代上方的暈染（Q 版首頁用）。
  final Gradient? background;

  /// 用 Q 版夜空背景（預設）：紫色漸層、頂端一串小燈泡；glow 不是預設色時改成月光藍。
  /// 關掉就是舊的深色底加上方暈染。
  final bool qBackdrop;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NightColors.night,
      appBar: title == null
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: NightColors.paper,
              centerTitle: centerTitle,
              title: Text(title!, style: titleStyle ?? const TextStyle(fontWeight: FontWeight.w700)),
              actions: actions,
            ),
      extendBodyBehindAppBar: true,
      body: qBackdrop && background == null
          ? Stack(children: [
              Positioned.fill(child: QGameBackdrop(moon: glow != defaultGlow)),
              SafeArea(child: child),
            ])
          : DecoratedBox(
              decoration: BoxDecoration(
                gradient: background ??
                    RadialGradient(
                      center: Alignment.topCenter,
                      radius: 1.0,
                      colors: [glow.withValues(alpha: 0.16), glow.withValues(alpha: 0)],
                    ),
              ),
              child: SafeArea(child: child),
            ),
    );
  }
}

/// 立體按鈕：底下露出一條較深的厚邊，按下時整塊往下陷，放開再彈回來。
class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.face,
    required this.edge,
    required this.onTap,
    required this.child,
    this.radius = 16,
    this.depth = 4,
    this.padding = EdgeInsets.zero,
    this.gradient,
    this.border,
  });

  final Color face;

  /// 給的話按鈕面用漸層，face 只當備用色。
  final Gradient? gradient;

  /// 按鈕面的外框。
  final Color? border;
  final Color edge;
  final VoidCallback? onTap;
  final Widget child;
  final double radius;

  /// 厚邊的高度，也是按下去會陷的距離。
  final double depth;
  final EdgeInsetsGeometry padding;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  void _press(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final d = widget.depth;
    final radius = BorderRadius.circular(widget.radius);
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _press(true) : null,
        onTapUp: enabled ? (_) => _press(false) : null,
        onTapCancel: () => _press(false),
        onTap: widget.onTap,
        // passthrough：放在拉伸的 Row 裡時，按鈕面跟著撐滿整格高度
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            // 厚邊：從 depth 開始往下畫，按鈕面浮起來時只露出底下那一條
            Positioned.fill(
              top: d,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.edge,
                  borderRadius: radius,
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 4))],
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 70),
              margin: EdgeInsets.only(top: _down ? d : 0, bottom: _down ? 0 : d),
              padding: widget.padding,
              decoration: BoxDecoration(
                color: widget.face,
                gradient: widget.gradient,
                borderRadius: radius,
                border: widget.border == null ? null : Border.all(color: widget.border!, width: 2),
              ),
              child: widget.child,
            ),
          ],
        ),
      ),
    );
  }
}

/// 金幣數量標籤。
class CoinBadge extends StatelessWidget {
  CoinBadge({super.key, required this.coins, this.onTopUp, String? topUpLabel})
      : topUpLabel = topUpLabel ?? l10n.scaffold01;
  final int coins;

  /// 有給的話，顯示成金色膠囊加上發光的「＋」，點下去去儲值（首頁用）。
  final VoidCallback? onTopUp;

  /// 「＋」給螢幕報讀用的說明。
  final String topUpLabel;

  @override
  Widget build(BuildContext context) {
    final onTopUp = this.onTopUp;
    final text = CoinText(
      '🪙 $coins',
      key: const ValueKey('coins'),
      style: TextStyle(
        color: onTopUp == null ? NightColors.glow : _chipText,
        fontSize: onTopUp == null ? 18 : 17,
        fontWeight: FontWeight.w700,
      ),
    );
    if (onTopUp == null) return text;
    return Semantics(
      button: true,
      label: topUpLabel,
      child: Material(
        color: _chip,
        shape: const StadiumBorder(side: BorderSide(color: _chipBorder, width: 2)),
        child: InkWell(
          key: const ValueKey('top_up'),
          customBorder: const StadiumBorder(),
          onTap: onTopUp,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 3, 4, 3),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [text, const SizedBox(width: 8), const _GlowingPlus()],
            ),
          ),
        ),
      ),
    );
  }
}

// 首頁頂端膠囊的配色（和星數膠囊一樣）
const _chip = Color(0xFF3A3160);
const _chipBorder = Color(0xFF5E5488);
const _chipText = Color(0xFFFBF1DC);
const _plus = Color(0xFF3FBF8F);

/// 儲值膠囊尾端的「＋」：綠色圓形，光暈慢慢一明一暗。
class _GlowingPlus extends StatefulWidget {
  const _GlowingPlus();

  @override
  State<_GlowingPlus> createState() => _GlowingPlusState();
}

class _GlowingPlusState extends State<_GlowingPlus> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _controller.value = 0.5;
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: _plus,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: _plus.withValues(alpha: 0.35 + 0.45 * _controller.value),
              blurRadius: 6 + 10 * _controller.value,
            ),
          ],
        ),
        child: child,
      ),
      child: const Icon(Icons.add_rounded, size: 22, color: Colors.white),
    );
  }
}
