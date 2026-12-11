import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/night_market_data.dart';
import '../widgets/lanterns.dart';
import '../widgets/q_home_art.dart';
import '../l10n/l10n.dart';

/// 開場動畫：夜市開張。串燈從左到右亮起、笑臉燈籠一盞盞點亮、圓章招牌一個個彈出來、小吃貼紙一張張跳上來。
/// 畫風和首頁一樣（Q 版），燈籠的位置也一樣，淡入首頁時接得起來。
///
/// 動畫和載入（音效、小吃圖片）同時進行，兩邊都好了才淡入 [next]。
/// 載入比動畫快就等動畫播完；載入比較慢，畫面停在「攤位準備中」繼續等，
/// 但最多等 [maxWait]，避免哪個資源卡住讓玩家進不了遊戲。
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.next,
    this.loading,
    this.images,
    this.minDuration = const Duration(milliseconds: 2400),
    this.maxWait = const Duration(seconds: 6),
  });

  /// 載入完成後要進入的畫面。
  final WidgetBuilder next;

  /// 要等的載入工作（例如音效初始化）。
  final Future<void>? loading;

  /// 要先載入記憶體的圖片，預設是所有小吃圖片。測試時可以給空的。
  final List<String>? images;

  /// 開場動畫至少播多久。
  final Duration minDuration;

  /// 載入最多等多久。
  final Duration maxWait;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  /// 開場的主時間軸，只播一次。
  late final AnimationController _intro = AnimationController(vsync: this, duration: widget.minDuration);

  /// 燈籠搖晃、燈光閃爍、載入中的點點，持續循環。
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  bool _started = false;
  bool _loaded = false;
  bool _leaving = false;

  /// 招牌下面展示的六樣小吃。
  static final _showcase = foods.where((f) => f.image != null).take(6).toList();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _intro.value = 1;
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
    if (_started) return;
    _started = true;
    if (!reduceMotion) _intro.forward();
    _load();
  }

  Future<void> _load() async {
    final images = widget.images ?? [for (final f in foods) if (f.image != null) f.image!];
    final work = Future.wait<void>([
      if (widget.loading != null) widget.loading!,
      for (final path in images) precacheImage(AssetImage(path), context),
    ]);
    try {
      await Future.wait<void>([
        work.timeout(widget.maxWait, onTimeout: () => <void>[]),
        Future<void>.delayed(widget.minDuration),
      ]);
    } catch (e) {
      // 某個資源載入失敗也照樣進遊戲，進去後缺的音效或圖片會自己略過。
      debugPrint('開場載入失敗：$e');
    }
    if (!mounted) return;
    setState(() => _loaded = true);
    // 讓「開市囉！」停留約一秒再換頁
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    if (mounted) _goNext();
  }

  void _goNext() {
    if (_leaving) return;
    _leaving = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (context, _, __) => widget.next(context),
      transitionsBuilder: (context, animation, _, child) =>
          FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child),
    ));
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  /// 主時間軸中 [begin]～[end] 這一段的進度，套上 [curve]。
  double _phase(double begin, double end, [Curve curve = Curves.easeOutCubic]) {
    final t = ((_intro.value - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    // 燈籠的大小和位置跟首頁一樣，淡入首頁時燈籠不會跳
    final scale = Lanterns.scaleFor(context);
    return Scaffold(
      key: const ValueKey('splash'),
      backgroundColor: QColors.skyTop,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: QColors.sky),
        child: AnimatedBuilder(
          animation: Listenable.merge([_intro, _loop]),
          builder: (context, _) {
            final subtitle = _phase(0.62, 0.74);
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.75),
                  radius: 1.1,
                  colors: [
                    // 燈籠亮起來後，夜空也跟著暖起來
                    Color.lerp(const Color(0x00FF9650), const Color(0x33FF9650), _phase(0.15, 0.6))!,
                    const Color(0x00FF9650),
                  ],
                ),
              ),
              child: SafeArea(
                child: DefaultTextStyle.merge(
                  style: const TextStyle(fontFamily: 'Huninn'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      children: [
                        Lanterns(
                          scale: scale,
                          // 小燈泡先從左到右亮，接著燈籠一盞盞點亮
                          bulbs: _phase(0.0, 0.24, Curves.linear),
                          lightOf: (i) => _phase(0.14 + i * 0.05, 0.24 + i * 0.05),
                        ),
                        const Spacer(flex: 3),
                        // 窄螢幕放不下時整塊縮小
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                            child: SignboardTitle(
                              text: l10n.splash01,
                              // 圓章一個個彈出來
                              coinOf: (i) => _phase(0.36 + i * 0.06, 0.56 + i * 0.06, Curves.elasticOut),
                              tape: _phase(0.62, 0.7, Curves.easeOutBack),
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: subtitle,
                          child: Transform.translate(
                            offset: Offset(0, 8 * (1 - subtitle)),
                            child: Text(
                              l10n.splash02,
                              style: const TextStyle(color: QColors.subtitle, fontSize: 15, letterSpacing: 2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _FoodRow(
                            foods: _showcase,
                            progressOf: (i) => _phase(0.55 + i * 0.06, 0.72 + i * 0.06, Curves.easeOutBack),
                            bob: _loop.value,
                          ),
                        ),
                        const Spacer(flex: 4),
                        _LoadingLabel(loaded: _loaded, tick: _loop.value, visible: _phase(0.7, 0.85)),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 一排小吃貼紙依序從下面彈上來，之後輕輕上下浮動。
class _FoodRow extends StatelessWidget {
  const _FoodRow({required this.foods, required this.progressOf, required this.bob});

  final List<Food> foods;
  final double Function(int i) progressOf;
  final double bob;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < foods.length; i++)
          Builder(builder: (context) {
            final p = progressOf(i);
            final float = sin(bob * 2 * pi + i * 0.9) * 3 * p.clamp(0.0, 1.0);
            return Opacity(
              opacity: p.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, (1 - p) * 40 + float),
                child: Transform.rotate(
                  // 貼紙左右交錯微微歪一邊
                  angle: (i.isEven ? -6 : 6) * pi / 180,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: FoodSticker(
                      size: 54,
                      child: Image.asset(foods[i].image!, width: 38, height: 38, excludeFromSemantics: true),
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}

/// 最下面的載入狀態：「攤位準備中…」，好了變成「開市囉！」。
class _LoadingLabel extends StatelessWidget {
  const _LoadingLabel({required this.loaded, required this.tick, required this.visible});

  final bool loaded;
  final double tick;
  final double visible;

  @override
  Widget build(BuildContext context) {
    final dots = l10n.splash03 * (1 + (tick * 6).floor() % 3);
    return Opacity(
      opacity: loaded ? 1 : visible,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: Text(
          loaded ? l10n.splash04 : l10n.splash05(dots.padRight(3, '　')),
          key: ValueKey(loaded ? 'open' : 'loading'),
          style: TextStyle(
            color: loaded ? QColors.coinGold : QColors.subtitle,
            fontSize: loaded ? 20 : 15,
            fontWeight: loaded ? FontWeight.w800 : FontWeight.w500,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
