import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/night_market_data.dart';
import '../game/stall.dart';
import '../l10n/l10n.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import '../widgets/coin.dart';
import '../widgets/home_buttons.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/street_art.dart';
import 'game_launcher.dart';

/// 我的攤位：客人排隊（生意好）或冷冷清清、領離線收入（看廣告 2 倍）、升級攤車、上架招牌菜、看食材剩多少。
/// 按「去翻牌補貨」回到夜市街（pop 回傳 true，夜市街走到翻牌攤）。
class StallScreen extends StatefulWidget {
  const StallScreen({super.key, required this.launcher});
  final GameLauncher launcher;

  @override
  State<StallScreen> createState() => _StallScreenState();
}

class _StallScreenState extends State<StallScreen> {
  ProgressStore get _store => widget.launcher.store;
  Timer? _tick;

  /// 每隔幾秒換一位客人說話（台詞見 [_orderLine]）。
  Timer? _orderTimer;
  int _order = 0;
  static const _orderEvery = Duration(seconds: 3);
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _start();
    // 收入每 30 秒更新一次
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    _orderTimer = Timer.periodic(_orderEvery, (_) {
      if (mounted) setState(() => _order++);
    });
  }

  Future<void> _start() async {
    // 開張（付開張費）在夜市街做，這裡只結算
    await _store.settleStall();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    _orderTimer?.cancel();
    super.dispose();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: CoinText(text), duration: const Duration(seconds: 2)));
  }

  Future<void> _collect({required bool doubled}) async {
    if (_busy) return;
    if (doubled) {
      setState(() => _busy = true);
      final sounds = widget.launcher.sounds;
      sounds.pauseMusic();
      final earned = await widget.launcher.ads.showRewarded();
      sounds.resumeMusic();
      if (!mounted) return;
      setState(() => _busy = false);
      if (!earned) {
        _toast(l10n.stall12);
        return;
      }
    }
    final got = await _store.collectStall(doubled: doubled);
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.stall11(got));
  }

  /// 幫攤位取名字（夜市街的木招牌也會換）。
  Future<void> _rename() async {
    if (await renameStall(context, _store) && mounted) setState(() {});
  }

  Future<void> _upgrade() async {
    if (!await _store.upgradeStall()) {
      _toast(l10n.stall24);
      return;
    }
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    final stats = _store.stallStats;
    _toast(l10n.stall28(stats.level, stats.price));
  }

  Future<void> _addDish() async {
    final cost = _store.stallStats.dishCost;
    if (cost == null) return;
    final candidates = _store.stallDishCandidates;
    if (candidates.isEmpty) {
      _toast(l10n.stall26);
      return;
    }
    if (_store.coins < cost) {
      _toast(l10n.stall24);
      return;
    }
    final food = await showModalBottomSheet<Food>(
      context: context,
      backgroundColor: StreetColors.panel,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.stall25,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final f in candidates)
                    InkWell(
                      key: ValueKey('dish_${f.id}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => Navigator.of(context).pop(f),
                      child: Container(
                        width: 92,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Wood.plaque,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Wood.plaqueEdge, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            _foodImage(f, 48),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(f.name,
                                  maxLines: 1,
                                  style: const TextStyle(color: Wood.ink, fontSize: 13, fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (food == null || !mounted) return;
    if (!await _store.addStallDish(food.id)) {
      _toast(l10n.stall24);
      return;
    }
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.stall27(food.name));
  }

  static Widget _foodImage(Food f, double size) => f.image != null
      ? Image.asset(f.image!, width: size, height: size, excludeFromSemantics: true)
      : SizedBox(
          width: size, height: size, child: Center(child: Text(f.emoji, style: TextStyle(fontSize: size * 0.7))));

  List<Food> get _menu {
    final ids = _store.stallMenu;
    return [for (final id in ids) ...foods.where((f) => f.id == id)];
  }

  @override
  Widget build(BuildContext context) {
    final stats = _store.stallStats;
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
                  Flexible(
                    child: Text(
                      _store.stallName ?? l10n.street03,
                      key: const ValueKey('stall_title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                        shadows: outline(StreetColors.ink, width: 1.4),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('stall_rename'),
                    tooltip: l10n.stall34,
                    onPressed: _rename,
                    icon: const Icon(Icons.edit_rounded, color: StreetColors.gold, size: 20),
                  ),
                  const Spacer(),
                  CoinBadge(coins: _store.coins),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                children: [
                  _hero(stats),
                  const SizedBox(height: 10),
                  _popularity(stats),
                  const SizedBox(height: 10),
                  _income(stats),
                  const SizedBox(height: 10),
                  _upgradeRow(stats),
                  const SizedBox(height: 8),
                  _dishRow(stats),
                  const SizedBox(height: 8),
                  _stockRow(stats),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 攤位街景：生意好時客人排隊、頭上冒金幣；冷清時燈暗一半，路人走掉。
  Widget _hero(StallStats stats) {
    final menu = _menu;
    final quiet = stats.quiet;
    final soldOut = stats.stock <= 0;
    final customers = stats.busy ? 3 : (quiet ? 0 : 2);
    final look = StallLook.of(stats.level);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        key: ValueKey(quiet ? 'stall_quiet' : (stats.busy ? 'stall_busy' : 'stall_normal')),
        height: 236,
        decoration: BoxDecoration(
          color: quiet ? const Color(0xFF1E1838) : StreetColors.panel,
          border: Border.all(color: StreetColors.panelBorder, width: 2),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(left: 0, right: 0, bottom: 0, height: 58, child: ColoredBox(color: StreetColors.ground)),
            Positioned(left: 0, right: 0, top: 0, child: BulbString(dim: quiet)),
            // 攤車
            Positioned(
              left: look == StallLook.cart ? 18 : 10,
              bottom: look == StallLook.cart ? 26 : 22,
              child: ColorFiltered(
                colorFilter: quiet
                    ? const ColorFilter.matrix([0.55, 0, 0, 0, 0, 0, 0.55, 0, 0, 0, 0, 0, 0.6, 0, 0, 0, 0, 0, 1, 0])
                    : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                // 升級換外觀時，新攤位從地面長出來
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 700),
                  layoutBuilder: (current, previous) =>
                      Stack(alignment: Alignment.bottomCenter, children: [...previous, if (current != null) current]),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity:
                        animation.drive(Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: const Interval(0, 0.6)))),
                    child: ScaleTransition(
                        scale:
                            animation.drive(Tween(begin: 0.7, end: 1.0).chain(CurveTween(curve: Curves.easeOutBack))),
                        alignment: Alignment.bottomCenter,
                        child: child),
                  ),
                  child: _stallArt(look),
                ),
              ),
            ),
            if (soldOut)
              Positioned(
                left: 40,
                top: 46,
                child: Transform.rotate(
                  angle: -0.12,
                  child: Container(
                    key: const ValueKey('stall_sold_out'),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: Wood.plaque,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: StreetColors.redInk, width: 2),
                    ),
                    child: Text(l10n.stall32,
                        style: const TextStyle(color: StreetColors.redInk, fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            Positioned.fill(child: LayoutBuilder(builder: (context, c) => _people(stats, c.maxWidth, customers))),
            // 上架的招牌菜
            if (menu.isNotEmpty)
              Positioned(
                right: 10,
                top: 38,
                child: Row(
                  children: [for (final f in menu.take(StallStats.maxDishes)) _foodImage(f, 26)],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 攤位的圖；升級後的外觀有空白木招牌，寫上攤位名稱。
  Widget _stallArt(StallLook look) {
    final sign = look.signOnArt;
    if (sign == null) return Image.asset(look.art, key: ValueKey(look), height: 150, excludeFromSemantics: true);
    return Stack(
      key: ValueKey(look),
      children: [
        Image.asset(look.art, width: 161, excludeFromSemantics: true),
        Positioned.fill(
          child: LayoutBuilder(
            builder: (context, c) => Padding(
              padding: EdgeInsets.fromLTRB(
                c.maxWidth * sign.left,
                c.maxHeight * sign.top,
                c.maxWidth * (1 - sign.right),
                c.maxHeight * (1 - sign.bottom),
              ),
              child: StallSignText(_store.stallName ?? l10n.street03),
            ),
          ),
        ),
      ],
    );
  }

  /// 排隊的客人（和夜市街櫃台前排隊的是同一批人）、冷清時路過的人。
  static const _customers = ['assets/street/walker_8.png', 'assets/street/walker_6.png', 'assets/street/walker_1.png'];
  static const _passerby = 'assets/street/walker_2.png';

  /// 客人依序點菜單上的每一道；菜單未滿時，中間穿插問一道吃過但還沒上架的小吃。
  String _orderLine(List<Food> menu) {
    final wanted = menu.length < StallStats.maxDishes ? _store.stallDishCandidates : const <Food>[];
    if (wanted.isEmpty) return l10n.stall29(menu[_order % menu.length].name);
    final turn = _order ~/ 2;
    return _order.isEven
        ? l10n.stall29(menu[turn % menu.length].name)
        : l10n.stall38(wanted[turn % wanted.length].name);
  }

  Widget _people(StallStats stats, double width, int customers) {
    const personH = 100.0;
    const bottom = 14.0;
    const bubbleW = 130.0;
    final menu = _menu;

    // 圖片預設面向右邊；客人面向左邊的攤車
    Widget person(String image, double x, {required bool facingLeft, Key? key}) => Positioned(
          key: key,
          left: x - 40,
          width: 80,
          bottom: bottom,
          child: Transform.flip(
            flipX: facingLeft,
            child: Image.asset(image, height: personH, excludeFromSemantics: true),
          ),
        );
    // 泡泡對著說話的人，靠邊時往內縮，不超出場景
    Widget above(double x, Widget child, {double lift = 0}) {
      final left = (x - bubbleW / 2).clamp(0.0, max(0.0, width - bubbleW - 4)).toDouble();
      return Positioned(
        left: left,
        width: bubbleW,
        bottom: bottom + personH + 3 + lift,
        child: Align(
          alignment: Alignment(((x - left) / bubbleW * 2 - 1).clamp(-1.0, 1.0), 1),
          heightFactor: 1,
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      );
    }

    if (stats.quiet) {
      final x = width - 62;
      return Stack(children: [
        person(_passerby, x, facingLeft: false, key: const ValueKey('stall_passerby')),
        above(x, SpeechBubble(stats.stock <= 0 ? l10n.stall30 : l10n.stall31)),
      ]);
    }
    final step = min(58.0, (width - 34 - 206) / 2);
    double x(int i) => 206 + i * step;
    final speaker = _order % customers;
    return Stack(children: [
      for (var i = customers - 1; i >= 0; i--)
        person(_customers[i], x(i), facingLeft: true, key: ValueKey('stall_customer_$i')),
      // 生意好：旁邊的客人剛付完錢
      if (stats.busy)
        above(x((speaker + 1) % customers),
            const CoinText('+🪙', style: TextStyle(color: StreetColors.gold, fontSize: 14)),
            lift: 22),
      if (menu.isNotEmpty) above(x(speaker), SpeechBubble(_orderLine(menu))),
    ]);
  }

  Widget _card({required Widget child, Key? key}) => Container(
        key: key,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: StreetColors.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: StreetColors.panelBorder, width: 2),
        ),
        child: child,
      );

  Widget _popularity(StallStats stats) {
    final p = stats.popularity;
    final label = stats.busy ? l10n.stall03 : (stats.quiet ? l10n.stall05 : l10n.stall04);
    final color = stats.busy ? const Color(0xFFF26A3A) : (stats.quiet ? StreetColors.shutter : StreetColors.gold);
    return _card(
      child: Row(
        children: [
          Text(l10n.stall02, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(width: 8),
          Text(label,
              key: const ValueKey('stall_mood'),
              style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w900)),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: p / 100,
                minHeight: 12,
                color: color,
                backgroundColor: const Color(0xFF241D47),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('$p%', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _income(StallStats stats) {
    final pending = _store.stallPendingPreview;
    final minutes = min(StallStats.maxHours * 60, _store.stallPendingMinutes.round());
    const sub = TextStyle(color: StreetColors.mist, fontSize: 12.5, fontWeight: FontWeight.w700);
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l10n.stall06,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
              const Spacer(),
              CoinText(
                '${CoinText.marker} $pending',
                key: const ValueKey('stall_pending'),
                style: const TextStyle(color: StreetColors.gold, fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(l10n.stall07(minutes ~/ 60, minutes % 60, StallStats.maxHours), style: sub),
          CoinText(l10n.stall08(stats.incomePerHour), style: sub),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _button(
                  key: 'stall_collect_ad',
                  label: '▶ ${l10n.stall09}',
                  color: StreetColors.gold,
                  edge: StreetColors.goldEdge,
                  textColor: StreetColors.goldInk,
                  onTap: pending > 0 && !_busy ? () => _collect(doubled: true) : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _button(
                  key: 'stall_collect',
                  label: l10n.stall10,
                  color: StreetColors.green,
                  edge: StreetColors.greenInk,
                  onTap: pending > 0 && !_busy ? () => _collect(doubled: false) : null,
                ),
              ),
            ],
          ),
          if (pending == 0) ...[
            const SizedBox(height: 6),
            Text(l10n.stall33, style: sub),
          ],
        ],
      ),
    );
  }

  Widget _row({
    required String key,
    required Widget icon,
    required String title,
    required String subtitle,
    required String action,
    required VoidCallback? onTap,
    Color color = StreetColors.green,
    Color edge = StreetColors.greenInk,
  }) =>
      _card(
        child: Row(
          children: [
            SizedBox(width: 44, height: 44, child: Center(child: icon)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  CoinText(subtitle,
                      style: const TextStyle(color: StreetColors.mist, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 104,
              child: _button(key: key, label: action, color: color, edge: edge, onTap: onTap, height: 40, fontSize: 14),
            ),
          ],
        ),
      );

  Widget _upgradeRow(StallStats stats) {
    final cost = stats.upgradeCost;
    return _row(
      key: 'stall_upgrade',
      icon: Image.asset(StallLook.of(stats.level).art, width: 44, height: 44, excludeFromSemantics: true),
      title: l10n.stall13(stats.level),
      subtitle: l10n.stall14(stats.price, stats.maxStock),
      action: cost == null ? l10n.stall16 : l10n.stall15(cost),
      onTap: cost == null ? null : _upgrade,
      color: const Color(0xFFF26A3A),
      edge: StreetColors.redInk,
    );
  }

  Widget _dishRow(StallStats stats) {
    final cost = stats.dishCost;
    final menu = _menu;
    return _row(
      key: 'stall_add_dish',
      icon: menu.isEmpty ? const Text('🍽️', style: TextStyle(fontSize: 28)) : _foodImage(menu.last, 40),
      title: l10n.stall17(stats.dishes, StallStats.maxDishes),
      subtitle: l10n.stall18,
      action: cost == null ? l10n.stall20 : l10n.stall19(cost),
      onTap: cost == null ? null : _addDish,
    );
  }

  Widget _stockRow(StallStats stats) => _row(
        key: 'stall_restock',
        icon: const Text('🧺', style: TextStyle(fontSize: 28)),
        title: l10n.stall21(stats.stock, stats.maxStock),
        subtitle: l10n.stall22(StallStats.restockPerGame),
        action: l10n.stall23,
        color: const Color(0xFF3F8FD6),
        edge: const Color(0xFF1E4F86),
        // 回傳 true：回到夜市街時走到翻牌攤
        onTap: () => Navigator.of(context).pop(true),
      );

  Widget _button({
    required String key,
    required String label,
    required Color color,
    required Color edge,
    required VoidCallback? onTap,
    Color textColor = Colors.white,
    double height = 44,
    double fontSize = 15,
  }) {
    final enabled = onTap != null;
    return PressScale(
      key: ValueKey(key),
      onTap: onTap ?? () {},
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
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
}

/// 跳出取名視窗；有按「好」存下來就回傳 true。我的攤位畫面和夜市街共用。
Future<bool> renameStall(BuildContext context, ProgressStore store) async {
  final name = await showDialog<String>(
    context: context,
    builder: (context) => _RenameDialog(initial: store.stallName ?? ''),
  );
  if (name == null) return false;
  await store.setStallName(name);
  return true;
}

/// 幫攤位取名字的視窗。輸入框的控制器跟著視窗一起釋放（關閉動畫播完才釋放）。
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});
  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(l10n.stall34),
        content: TextField(
          key: const ValueKey('stall_name_field'),
          controller: _controller,
          autofocus: true,
          maxLength: ProgressStore.stallNameMaxLength,
          decoration: InputDecoration(hintText: l10n.street03, helperText: l10n.stall35, helperMaxLines: 2),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.stall36)),
          FilledButton(
            key: const ValueKey('stall_name_save'),
            onPressed: () => Navigator.of(context).pop(_controller.text),
            child: Text(l10n.stall37),
          ),
        ],
      );
}
