import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import '../l10n/l10n.dart';
import '../services/sound_service.dart';
import '../widgets/coin.dart';
import '../widgets/home_buttons.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/street_art.dart';
import 'game_launcher.dart';
import 'stall_screen.dart';

/// 街上的一攤。
enum StreetStall { mine, cards, fish, balloons, rings, pinball }

/// 夜市街：橫向的一條街，點攤位小人就走過去，下面跳出這攤的玩法。
/// 記憶翻牌攤裡有夜市大胃王、每日挑戰、夜市走透透；我的攤位可以領收入、升級。
class StreetScreen extends StatefulWidget {
  const StreetScreen({super.key, required this.launcher, this.onTopUp, this.initial = StreetStall.cards});

  final GameLauncher launcher;

  /// 金幣旁的「＋」（打開商店儲值）。
  final VoidCallback? onTopUp;

  /// 一進來站在哪一攤。
  final StreetStall initial;

  @override
  State<StreetScreen> createState() => _StreetScreenState();
}

class _StreetScreenState extends State<StreetScreen> {
  /// 夜市街插畫（3:1），高度撐滿街景區，左右捲動。
  static const _art = 'assets/street/street.jpg';
  static const _player = 'assets/street/player.png';
  static const _artAspect = 1728 / 576;

  /// 各攤在插畫上的中心 x（以圖寬 1728 計）。
  static const _stallCenters = [285.0, 505.0, 727.0, 948.0, 1170.0, 1390.0];
  static const _stallHalfW = 100.0;

  /// 攤位（遮雨棚到櫃台）的上下緣、地面（小孩腳底）的 y，以圖高 576 計。
  static const _stallTop = 100.0;
  static const _stallBottom = 395.0;
  static const _feetY = 532.0;

  /// 我的攤位木招牌（插畫上留空）寫字的範圍，以圖寬 1728 計。
  static const _signRect = Rect.fromLTRB(243, 185, 328, 206);

  double _centerX(StreetStall s) => _stallCenters[s.index] * _scale;

  /// 街上散步的路人：在 [from]～[to] 之間來回走（以圖寬 1728 計），[feetY] 越大站得越前面。
  static const _walkers = [
    _Walker('assets/street/walker_1.png', from: 380, to: 900, feetY: 506, seconds: 16, phase: 0.2, height: 112),
    _Walker('assets/street/walker_2.png', from: 700, to: 1250, feetY: 548, seconds: 20, phase: 0.6, height: 118),
    _Walker('assets/street/walker_3.png', from: 1000, to: 1560, feetY: 514, seconds: 18, phase: 0.1, height: 116),
    _Walker('assets/street/walker_4.png', from: 230, to: 700, feetY: 556, seconds: 14, phase: 0.8, height: 100),
    _Walker('assets/street/walker_5.png', from: 1200, to: 1680, feetY: 524, seconds: 15, phase: 0.4, height: 98),
  ];

  final _scroll = ScrollController();
  late StreetStall _at = widget.initial;
  bool _facingLeft = false;

  /// 插畫原尺寸到畫面的比例（街景區高度 ÷ 576）。
  double _scale = 1;
  double _viewport = 0;

  GameLauncher get _launcher => widget.launcher;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(_at, animate: false));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollTo(StreetStall s, {bool animate = true, Duration? duration}) {
    if (!_scroll.hasClients) return;
    final target = (_centerX(s) - _viewport / 2).clamp(0.0, _scroll.position.maxScrollExtent);
    if (animate) {
      _scroll.animateTo(target, duration: duration ?? _walkTime, curve: Curves.easeInOut);
    } else {
      _scroll.jumpTo(target);
    }
  }

  /// 手指滑完（含甩動後慣性滑完）停下來：走到畫面正中間最近的那一攤；還是同一攤就拉回置中。
  bool _onUserScroll(UserScrollNotification n) {
    if (n.direction != ScrollDirection.idle || !_scroll.hasClients) return false;
    final center = _scroll.offset + _viewport / 2;
    var nearest = _at;
    for (final s in StreetStall.values) {
      if ((_centerX(s) - center).abs() < (_centerX(nearest) - center).abs()) nearest = s;
    }
    if (nearest != _at) {
      _goTo(nearest);
    } else {
      _scrollTo(_at, duration: const Duration(milliseconds: 300));
    }
    return false;
  }

  /// 這一趟要走多久：每一攤約 0.35 秒，走越遠越久。
  Duration _walkTime = const Duration(milliseconds: 450);

  /// 正在走路（身體一跳一跳、左右搖），走到了就停。
  bool _walking = false;

  void _goTo(StreetStall s) {
    if (s == _at) return;
    _launcher.sounds.play(Sfx.flip);
    setState(() {
      _walkTime = Duration(milliseconds: 150 + 350 * (s.index - _at.index).abs());
      _walking = true;
      _facingLeft = s.index < _at.index;
      _at = s;
    });
    _scrollTo(s);
  }

  Future<void> _open(Widget page) async {
    _launcher.sounds.play(Sfx.flip);
    final result = await Navigator.of(context).push(MaterialPageRoute<Object?>(builder: (_) => page));
    if (!mounted) return;
    // 從我的攤位按「去翻牌補貨」回來：走到翻牌攤
    if (result == true) {
      _goTo(StreetStall.cards);
    } else {
      setState(() {});
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
  }

  /// 攤位名稱；我的攤位用玩家取的名字。
  String name(StreetStall s) => switch (s) {
        StreetStall.mine => _launcher.store.stallName ?? l10n.street03,
        StreetStall.cards => l10n.street04,
        StreetStall.fish => l10n.street05,
        StreetStall.balloons => l10n.street06,
        StreetStall.rings => l10n.street07,
        StreetStall.pinball => l10n.street08,
      };

  static String _short(StreetStall s) => switch (s) {
        StreetStall.mine => l10n.street24,
        StreetStall.cards => l10n.street25,
        StreetStall.fish => l10n.street26,
        StreetStall.balloons => l10n.street27,
        StreetStall.rings => l10n.street28,
        StreetStall.pinball => l10n.street29,
      };

  static Color _awning(StreetStall s) => switch (s) {
        StreetStall.mine => const Color(0xFFE5473B),
        StreetStall.cards => StreetColors.red,
        StreetStall.fish => const Color(0xFF3F8FD6),
        StreetStall.balloons => const Color(0xFF8B6BD6),
        StreetStall.rings => StreetColors.green,
        StreetStall.pinball => const Color(0xFFF2A53A),
      };

  static bool _closed(StreetStall s) => s.index >= StreetStall.balloons.index;

  @override
  Widget build(BuildContext context) {
    final store = _launcher.store;
    return Scaffold(
      backgroundColor: StreetColors.night,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('back'),
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                  ),
                  Expanded(
                    child: Text(
                      l10n.street01,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                        shadows: outline(StreetColors.ink, width: 1.4),
                      ),
                    ),
                  ),
                  CoinBadge(coins: store.coins, onTopUp: widget.onTopUp),
                ],
              ),
            ),
            Expanded(child: _street()),
            _miniMap(),
            Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 12), child: _panel()),
          ],
        ),
      ),
    );
  }

  /// 可以左右滑的街景：整張插畫撐滿高度，上面疊點擊區、箭頭、收入泡泡和玩家。
  Widget _street() {
    return LayoutBuilder(builder: (context, c) {
      final scale = c.maxHeight / 576;
      // 街景大小變了（字體放大、視窗高度變化）：照新比例重新把所在攤位置中
      if (_scroll.hasClients && (scale - _scale).abs() > 0.001) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(_at, animate: false));
      }
      _scale = scale;
      _viewport = c.maxWidth;
      return Stack(
        children: [
          Positioned.fill(
            child: NotificationListener<UserScrollNotification>(
              onNotification: _onUserScroll,
              child: SingleChildScrollView(
                key: const ValueKey('street_scroll'),
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: c.maxHeight * _artAspect,
                  height: c.maxHeight,
                  child: _streetContent(c.maxHeight),
                ),
              ),
            ),
          ),
          if (_at.index > 0) _arrow(left: true),
          if (_at.index < StreetStall.values.length - 1) _arrow(left: false),
        ],
      );
    });
  }

  Widget _arrow({required bool left}) => Positioned(
        left: left ? 4 : null,
        right: left ? null : 4,
        top: 0,
        bottom: 0,
        child: Center(
          child: Material(
            color: const Color(0xCC3A2F6B),
            shape: const CircleBorder(side: BorderSide(color: StreetColors.panelBorder, width: 2)),
            child: IconButton(
              key: ValueKey(left ? 'street_left' : 'street_right'),
              tooltip: left ? l10n.street21 : l10n.street22,
              onPressed: () => _goTo(StreetStall.values[_at.index + (left ? -1 : 1)]),
              icon: Icon(left ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, color: Colors.white),
            ),
          ),
        ),
      );

  Widget _streetContent(double height) {
    final k = _scale;
    final pending = _launcher.store.stallPendingPreview;
    final playerH = 92 * k * 1.15;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: Image.asset(_art, fit: BoxFit.fill, excludeFromSemantics: true)),
        for (final s in StreetStall.values)
          Positioned(
            left: (_stallCenters[s.index] - _stallHalfW) * k,
            top: _stallTop * k,
            width: _stallHalfW * 2 * k,
            height: (_stallBottom - _stallTop) * k,
            child: GestureDetector(
              key: ValueKey('street_stall_${s.name}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _goTo(s),
              child: Semantics(button: true, selected: s == _at, label: name(s), child: const SizedBox.expand()),
            ),
          ),
        // 我的攤位招牌：寫玩家取的名字
        Positioned(
          left: _signRect.left * k,
          top: _signRect.top * k,
          width: _signRect.width * k,
          height: _signRect.height * k,
          child: IgnorePointer(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name(StreetStall.mine),
                key: const ValueKey('street_stall_sign'),
                maxLines: 1,
                style: TextStyle(
                  color: const Color(0xFFFCEDCC),
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  shadows: outline(const Color(0xFF45210D), width: 2.4),
                ),
              ),
            ),
          ),
        ),
        // 目前所在攤位頭上的金色箭頭
        AnimatedPositioned(
          duration: _walkTime,
          curve: Curves.easeInOut,
          left: _centerX(_at) - 14,
          top: max(2.0, _stallTop * k - 34),
          child: const IgnorePointer(child: _BouncingMarker()),
        ),
        if (pending > 0)
          Positioned(
            left: (_stallCenters[StreetStall.mine.index] + 40) * k,
            top: _stallTop * k + 4,
            child: IgnorePointer(child: _coinBubble(pending)),
          ),
        // 站在玩家後面的路人先畫，前面的後畫（被擋住的感覺）
        for (final w in _walkers.where((w) => w.feetY < _feetY)) _Passerby(walker: w, scale: k),
        // 玩家：走到所在攤位前面
        AnimatedPositioned(
          duration: _walkTime,
          curve: Curves.easeInOut,
          onEnd: () => setState(() => _walking = false),
          left: _centerX(_at) - 40,
          top: _feetY * k - playerH - 22,
          width: 80,
          child: IgnorePointer(
            child: Column(
              key: const ValueKey('street_player'),
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: StreetColors.gold,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: StreetColors.goldEdge, width: 2),
                  ),
                  child: Text(l10n.street11,
                      style: const TextStyle(color: StreetColors.goldInk, fontSize: 12, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 2),
                _WalkBob(
                  walking: _walking,
                  child: Transform.flip(
                    flipX: _facingLeft,
                    child: Image.asset(_player, height: playerH, excludeFromSemantics: true),
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final w in _walkers.where((w) => w.feetY >= _feetY)) _Passerby(walker: w, scale: k),
      ],
    );
  }

  Widget _coinBubble(int coins) => Container(
        key: const ValueKey('street_stall_pending'),
        padding: const EdgeInsets.fromLTRB(8, 2, 9, 3),
        decoration: BoxDecoration(
          color: StreetColors.gold,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: StreetColors.goldEdge, width: 2),
        ),
        child: CoinText('${CoinText.marker} $coins',
            style: const TextStyle(color: StreetColors.goldInk, fontSize: 13, fontWeight: FontWeight.w900)),
      );

  /// 一排圓點代表整條街，點了直接走過去。
  Widget _miniMap() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Row(
          children: [
            for (final s in StreetStall.values) ...[
              if (s.index > 0)
                Expanded(
                    child: Container(
                        height: 3, margin: const EdgeInsets.only(bottom: 16), color: StreetColors.panelBorder)),
              GestureDetector(
                key: ValueKey('street_dot_${s.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _goTo(s),
                child: Semantics(
                  button: true,
                  selected: s == _at,
                  label: name(s),
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: s == _at ? 18 : 12,
                          height: s == _at ? 18 : 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: s == _at ? StreetColors.gold : (_closed(s) ? StreetColors.shutter : _awning(s)),
                            border: Border.all(color: s == _at ? StreetColors.goldEdge : StreetColors.ink, width: 2),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(_short(s),
                            style: TextStyle(
                              color: s == _at ? StreetColors.gold : StreetColors.mist,
                              fontSize: 11,
                              fontWeight: s == _at ? FontWeight.w900 : FontWeight.w700,
                            )),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );

  /// 下面的木頭視窗：目前站的這一攤可以做什麼。
  /// 下方視窗出現過的最高高度。每一攤的視窗都至少這麼高，街景大小才不會跟著視窗忽大忽小。
  double _panelMinH = 0;
  final _panelKey = GlobalKey();

  Widget _panel() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = _panelKey.currentContext?.size?.height ?? 0;
      if (mounted && h > _panelMinH + 0.5) setState(() => _panelMinH = h);
    });
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: _panelMinH),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: KeyedSubtree(key: _panelKey, child: _panelSwitcher()),
      ),
    );
  }

  Widget _panelSwitcher() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: WoodPanel(
        key: ValueKey('street_panel_${_at.name}'),
        seed: 11,
        radius: 16,
        depth: 5,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _panelTitle(),
              const SizedBox(height: 2),
              ..._panelBody(),
            ],
          ),
        ),
      ),
    );
  }

  /// 下方視窗的攤位名稱：置中；我的攤位旁邊有鉛筆可以改名（左邊留同寬的空位，名字才會在正中間）。
  Widget _panelTitle() {
    final mine = _at == StreetStall.mine;
    const side = 34.0;
    return SizedBox(
      height: side,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (mine) const SizedBox(width: side),
          Flexible(
            child: Text(
              name(_at),
              key: const ValueKey('street_panel_title'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                shadows: outline(Wood.outline),
              ),
            ),
          ),
          if (mine)
            SizedBox.square(
              dimension: side,
              child: IconButton(
                key: const ValueKey('street_rename'),
                tooltip: l10n.stall34,
                padding: EdgeInsets.zero,
                onPressed: () async {
                  if (await renameStall(context, _launcher.store) && mounted) setState(() {});
                },
                icon: const Icon(Icons.edit_rounded, color: StreetColors.gold, size: 20),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _panelBody() {
    const desc = TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w700, height: 1.35);
    Widget note(String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Wood.plaque,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Wood.plaqueEdge, width: 1.2),
          ),
          child: Text(text, style: desc),
        );
    final store = _launcher.store;
    switch (_at) {
      case StreetStall.mine:
        final pending = store.stallPendingPreview;
        return [
          note(store.stallOpened ? l10n.street19 : l10n.street30),
          const SizedBox(height: 8),
          _bigButton(
            key: 'open_stall',
            label: pending > 0 ? l10n.street20(pending) : l10n.street31,
            color: StreetColors.green,
            edge: StreetColors.greenInk,
            onTap: () => _open(StallScreen(launcher: _launcher)),
          ),
        ];
      case StreetStall.cards:
        final daily = store.dailyChallengePlayed;
        return [
          note(l10n.street12),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ModeCard(
                    buttonKey: 'endless',
                    image: HomeArt.bowl,
                    title: l10n.street13,
                    subtitle: store.endlessBest > 0 ? l10n.street16(store.endlessBest) : l10n.street17,
                    color: StreetColors.red,
                    edge: StreetColors.redInk,
                    onTap: () => _open(_launcher.endless()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeCard(
                    buttonKey: 'daily_challenge',
                    image: HomeArt.dart,
                    title: l10n.street14,
                    subtitle: daily ? l10n.home05(store.dailyChallengeBest) : store.dailyRule.title,
                    color: const Color(0xFFF2A53A),
                    edge: const Color(0xFF8A4F0A),
                    dot: !daily,
                    dim: daily,
                    badge: store.dailyStreak > 0 ? l10n.home20(store.dailyStreak) : null,
                    onTap: daily ? () => _toast(l10n.home14) : () => _open(_launcher.endless(daily: true)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ModeCard(
                    buttonKey: 'start',
                    image: HomeArt.map,
                    title: l10n.street15,
                    subtitle: l10n.street18(_launcher.latestLevel + 1),
                    color: StreetColors.green,
                    edge: StreetColors.greenInk,
                    onTap: () => _open(_launcher.levelSelect()),
                  ),
                ),
              ],
            ),
          ),
        ];
      case StreetStall.fish:
        return [note(l10n.street10)];
      case StreetStall.balloons:
      case StreetStall.rings:
      case StreetStall.pinball:
        return [note(l10n.street23)];
    }
  }

  Widget _bigButton(
          {required String key,
          required String label,
          required Color color,
          required Color edge,
          required VoidCallback onTap}) =>
      PressScale(
        key: ValueKey(key),
        onTap: onTap,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: edge, width: 2.5),
            boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 4))],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: CoinText(label,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    shadows: outline(edge, width: 1.2))),
          ),
        ),
      );
}

/// 翻牌攤裡的一種玩法：彩色方塊，上面玩法名稱、下面一行小字。
class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.buttonKey,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.edge,
    required this.onTap,
    this.dot = false,
    this.dim = false,
    this.badge,
  });

  final String buttonKey;

  /// 上面的插圖（跟首頁原本的三個玩法按鈕同一套）。
  final String image;
  final String title;
  final String subtitle;
  final Color color;
  final Color edge;
  final VoidCallback onTap;
  final bool dot;
  final bool dim;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      key: ValueKey(buttonKey),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Opacity(
            opacity: dim ? 0.6 : 1,
            child: Container(
              // 撐滿分到的寬度，三格一樣寬
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 68),
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: edge, width: 2.5),
                boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 4))],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(image, height: 50, excludeFromSemantics: true),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(title,
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                          shadows: outline(edge, width: 1.3),
                        )),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(subtitle,
                        maxLines: 1,
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                  if (badge != null) ...[
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(badge!,
                          key: ValueKey('${buttonKey}_badge'),
                          maxLines: 1,
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (dot)
            Positioned(
              top: -5,
              right: -5,
              child: Container(
                key: ValueKey('${buttonKey}_dot'),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5473B),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 所在攤位頭上上下跳的金色箭頭。
class _BouncingMarker extends StatefulWidget {
  const _BouncingMarker();

  @override
  State<_BouncingMarker> createState() => _BouncingMarkerState();
}

class _BouncingMarkerState extends State<_BouncingMarker> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void initState() {
    super.initState();
    // 減少動態效果時不跳
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.of(context).disableAnimations) _c.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, child) => Transform.translate(offset: Offset(0, -6 * _c.value), child: child),
        child: const Icon(Icons.arrow_drop_down_circle_rounded, size: 28, color: StreetColors.gold, shadows: [
          Shadow(color: StreetColors.goldEdge, offset: Offset(0, 2)),
        ]),
      );
}

/// 走路的樣子：每一步身體輕輕上下、微微左右擺；停下來就站好。開了減少動態效果時不晃。
class _WalkBob extends StatefulWidget {
  const _WalkBob({required this.walking, required this.child, this.stride = const Duration(milliseconds: 600)});
  final bool walking;
  final Widget child;

  /// 左右各踏一步的時間：走得慢的人步伐也慢，才不會像在原地發抖。
  final Duration stride;

  @override
  State<_WalkBob> createState() => _WalkBobState();
}

class _WalkBobState extends State<_WalkBob> with SingleTickerProviderStateMixin {
  /// 一個循環是左右各踏一步。
  late final _c = AnimationController(vsync: this, duration: widget.stride);

  @override
  void initState() {
    super.initState();
    // 一出現就在走（路人）
    if (widget.walking) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.walking && !MediaQuery.of(context).disableAnimations) _c.repeat();
      });
    }
  }

  @override
  void didUpdateWidget(_WalkBob old) {
    super.didUpdateWidget(old);
    if (widget.walking == old.walking) return;
    if (widget.walking && !MediaQuery.of(context).disableAnimations) {
      _c.repeat();
    } else {
      _c.animateTo(0, duration: const Duration(milliseconds: 120));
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
        builder: (context, child) {
          final t = _c.value * 2 * pi;
          // 一個循環兩步：每一步平順地起伏一次（不是硬彈跳），身體隨步伐微微左右擺
          final bob = (1 - cos(t * 2)) / 2;
          final sway = sin(t) * 0.03;
          return Transform.translate(
            offset: Offset(0, -2.5 * bob),
            child: Transform.rotate(angle: sway, alignment: Alignment.bottomCenter, child: child),
          );
        },
        child: widget.child,
      );
}

/// 一位路人的設定。
class _Walker {
  const _Walker(this.image,
      {required this.from,
      required this.to,
      required this.feetY,
      required this.seconds,
      required this.phase,
      required this.height});
  final String image;
  final double from;
  final double to;
  final double feetY;

  /// 走一趟（單程）要幾秒。
  final int seconds;

  /// 一開始走到來回的哪裡（0～1），大家才不會同時轉身。
  final double phase;

  /// 身高（以圖高 576 計）。
  final double height;
}

/// 在街上來回散步的路人：一跳一跳地走，到底就轉身往回走。開了減少動態效果時站著不動。
class _Passerby extends StatefulWidget {
  const _Passerby({required this.walker, required this.scale});
  final _Walker walker;
  final double scale;

  @override
  State<_Passerby> createState() => _PasserbyState();
}

class _PasserbyState extends State<_Passerby> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.walker.seconds * 2),
    value: widget.walker.phase,
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.of(context).disableAnimations;
    if (_still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.walker;
    final k = widget.scale;
    final h = w.height * k;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        // 前半段往右走，後半段往左走
        final t = _c.value;
        final goingRight = t < 0.5;
        final p = goingRight ? t * 2 : 2 - t * 2;
        final x = (w.from + (w.to - w.from) * Curves.easeInOut.transform(p)) * k;
        return Positioned(
          left: x - h * 0.3,
          top: w.feetY * k - h,
          child: IgnorePointer(
            child: Transform.flip(flipX: !goingRight, child: child),
          ),
        );
      },
      child: _WalkBob(
        walking: !_still,
        stride: const Duration(milliseconds: 1100),
        child: Image.asset(w.image, height: h, excludeFromSemantics: true),
      ),
    );
  }
}
