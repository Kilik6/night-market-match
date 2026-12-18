import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'home_buttons.dart';

/// 新手導覽的提示：在 [child] 上方（或下方）出現一句話和一隻上下跳的手指。
///
/// 疊在最上層（OverlayPortal），不會被捲動區域裁掉；只有「跳過教學」可以點，其他地方點下去會點到底下的按鈕。
class TutorialTarget extends StatefulWidget {
  const TutorialTarget({
    super.key,
    required this.active,
    required this.text,
    required this.child,
    this.onSkip,
    this.above = true,
    this.alignRight = false,
    this.alignLeft = false,
    this.onNext,
    this.nextLabel,
  });

  final bool active;
  final String text;
  final Widget child;

  /// 有給才顯示「跳過教學」。
  final VoidCallback? onSkip;

  /// 提示在目標上方（手指朝下）；false 在下方（手指朝上）。
  final bool above;

  /// 目標靠螢幕右邊時，泡泡改成跟目標右緣對齊，才不會超出螢幕；手指指著目標中間。
  final bool alignRight;

  /// 目標靠螢幕左邊時，泡泡跟目標左緣對齊。
  final bool alignLeft;

  /// 有給才顯示「下一步」按鈕（只是介紹、不用點目標的導覽用）。
  final VoidCallback? onNext;

  /// 「下一步」按鈕的字（最後一步可以改成「知道了」）。
  final String? nextLabel;

  @override
  State<TutorialTarget> createState() => _TutorialTargetState();
}

class _TutorialTargetState extends State<TutorialTarget> {
  final _link = LayerLink();
  final _portal = OverlayPortalController();

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(TutorialTarget old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    // build 期間不能改 OverlayPortal，排到這一幀畫完
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.active && !_portal.isShowing) _portal.show();
      if (!widget.active && _portal.isShowing) _portal.hide();
    });
  }

  /// 手指的高度：泡泡和目標之間留這麼多給手指。
  static const _handGap = 44.0;

  @override
  Widget build(BuildContext context) {
    final x = widget.alignRight ? 1.0 : (widget.alignLeft ? -1.0 : 0.0);
    final edge = widget.above ? -1.0 : 1.0; // 目標的上緣或下緣
    // 泡泡和手指各自跟著目標：泡泡可以靠右（不超出螢幕），手指永遠對著目標中間
    Widget follow({required double ax, required Offset offset, required Widget child}) => CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: Alignment(ax, edge),
          followerAnchor: Alignment(ax, -edge),
          offset: offset,
          child: Align(alignment: Alignment(ax, -edge), child: child),
        );
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => Stack(
        children: [
          follow(
            ax: x,
            offset: Offset(0, widget.above ? -_handGap : _handGap),
            child: TutorialTip(
                text: widget.text,
                onSkip: widget.onSkip,
                onNext: widget.onNext,
                nextLabel: widget.nextLabel,
                above: widget.above,
                showHand: false),
          ),
          follow(
            ax: 0,
            offset: Offset.zero,
            child: SizedBox(
              height: _handGap,
              child: IgnorePointer(child: TutorialHand(pointDown: widget.above)),
            ),
          ),
        ],
      ),
      child: CompositedTransformTarget(link: _link, child: widget.child),
    );
  }
}

/// 泡泡＋手指。[above] 時泡泡在上、手指朝下。
class TutorialTip extends StatelessWidget {
  const TutorialTip(
      {super.key,
      required this.text,
      this.onSkip,
      this.above = true,
      this.showHand = true,
      this.onNext,
      this.nextLabel});

  final String text;
  final VoidCallback? onSkip;
  final VoidCallback? onNext;
  final String? nextLabel;
  final bool above;

  /// false 時只有泡泡（手指另外放）。
  final bool showHand;

  @override
  Widget build(BuildContext context) {
    final bubble = Container(
      key: const ValueKey('tutorial_tip'),
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Wood.outline, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Wood.ink, fontSize: 15, fontWeight: FontWeight.w900, height: 1.3)),
          if (onNext != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: GestureDetector(
                key: const ValueKey('tutorial_next'),
                behavior: HitTestBehavior.opaque,
                onTap: onNext,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
                  decoration: BoxDecoration(color: const Color(0xFFF2A33A), borderRadius: BorderRadius.circular(20)),
                  child: Text(nextLabel ?? l10n.tutorial11,
                      style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
                ),
              ),
            ),
          if (onSkip != null)
            GestureDetector(
              key: const ValueKey('tutorial_skip'),
              behavior: HitTestBehavior.opaque,
              onTap: onSkip,
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(l10n.tutorial05,
                    style: const TextStyle(
                        color: Color(0xFF8A7A6A),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline)),
              ),
            ),
        ],
      ),
    );
    final hand = IgnorePointer(child: TutorialHand(pointDown: above));
    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [if (!above && showHand) hand, bubble, if (above && showHand) hand],
      ),
    );
  }
}

/// 上下跳的手指（開了減少動態效果時不跳）。
class TutorialHand extends StatefulWidget {
  const TutorialHand({super.key, this.pointDown = true, this.size = 34});

  final bool pointDown;
  final double size;

  @override
  State<TutorialHand> createState() => _TutorialHandState();
}

class _TutorialHandState extends State<TutorialHand> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) =>
            Transform.translate(offset: Offset(0, (widget.pointDown ? 6 : -6) * _c.value), child: child),
        child: Text(widget.pointDown ? '👇' : '👆',
            textAlign: TextAlign.center,
            key: const ValueKey('tutorial_hand'),
            style: TextStyle(fontSize: widget.size, height: 1.1)),
      );
}
