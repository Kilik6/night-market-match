import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/sound_service.dart';
import '../game/cutlet_flavor.dart';
import '../game/stall_event.dart';
import '../l10n/l10n.dart';
import 'coin.dart';
import 'flavor_cutlet.dart';
import 'home_buttons.dart';
import 'stall_dialog.dart';
import 'street_art.dart';

/// 網紅、觀光團的通知（已經生效，只是告訴玩家）：攤車造型的視窗，來的人從雨棚後面探頭。
/// 網紅的多一張剛拍好的照片，拍的是玩家現在的攤車（[look]）和店名（[stallName]）。
Future<void> showStallEventNotice(
  BuildContext context,
  StallEvent event, {
  int portions = 0,
  int coins = 0,
  StallLook look = StallLook.cart,
  String? stallName,
}) =>
    showDialog<void>(
      context: context,
      builder: (context) {
        final star = event == StallEvent.influencer;
        return StallDialog(
          key: ValueKey('event_${event.name}'),
          title: star ? l10n.event08 : l10n.event10,
          face: star ? 'assets/street/influencer.png' : 'assets/street/tour_guide.png',
          actions: [
            StallDialogButton(
                key: const ValueKey('event_ok'), label: l10n.event07, onTap: () => Navigator.of(context).pop()),
          ],
          children: [
            if (star) ...[
              Center(child: _StallPhoto(look: look, name: stallName ?? l10n.street03)),
              const SizedBox(height: 14),
              TicketStrip(label: l10n.eventStarPerk, price: l10n.eventStarHours(StallEventRules.boost.inHours)),
            ] else if (coins > 0)
              TicketStrip(label: l10n.eventTourSold(portions), price: '+${CoinText.marker} $coins'),
            if (star || coins > 0) const SizedBox(height: 14),
            StallDialogNote(switch (event) {
              StallEvent.influencer => l10n.event09,
              _ when coins > 0 && portions < StallEventRules.tourPortions =>
                l10n.event38(StallEventRules.tourPortions, portions),
              _ when coins > 0 => l10n.event11,
              _ => l10n.event12,
            }),
          ],
        );
      },
    );

/// 網紅拍的照片：拍立得相框，裡面是玩家的攤車，下面寫店名和愛心。
class _StallPhoto extends StatelessWidget {
  const _StallPhoto({required this.look, required this.name});
  final StallLook look;
  final String name;

  @override
  Widget build(BuildContext context) {
    // 小螢幕照片小一點，按鈕才不會被擠到畫面外
    final small = MediaQuery.sizeOf(context).height < 700;
    return Transform.rotate(
      angle: 0.035,
      child: Container(
        key: const ValueKey('event_photo'),
        width: small ? 132 : 186,
        padding: const EdgeInsets.fromLTRB(9, 9, 9, 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCF4),
          borderRadius: BorderRadius.circular(5),
          boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 4), blurRadius: 6)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: small ? 62 : 124,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF35296B), Color(0xFF7A4B7C), Color(0xFF85746F)],
                  stops: [0, 0.78, 0.78],
                ),
              ),
              child: Image.asset(look.art, fit: BoxFit.contain, excludeFromSemantics: true),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.favorite_rounded, color: StreetColors.red, size: 18),
                const SizedBox(width: 5),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('#$name',
                        style: const TextStyle(color: Wood.ink, fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 警察來了：限時把擺攤的東西全點掉收進推車（雞排和粉罐從上架的 [flavors] 裡挑）。
/// 點到的東西飛進推車，收完演一段推車溜走、警察撲空的動畫（點一下可以跳過）。結束後在同一個框裡顯示結果，按「好」關掉。
/// 成功呼叫 [onEscaped]、失敗呼叫 [onCaught]（回傳沒收多少）。回傳有沒有躲過。
/// 有 [onReopen] 時，被抓的結果下面多一顆「看廣告，馬上復業」（回傳有沒有復業成功）。
Future<bool> showPoliceGame(
  BuildContext context, {
  required List<CutletFlavor> flavors,
  required int seconds,
  required Future<void> Function() onEscaped,
  required Future<int> Function() onCaught,
  Future<bool> Function()? onReopen,
  SoundService? sounds,
  Random? random,
  StallLook look = StallLook.cart,
}) async {
  final escaped = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: _PoliceGame(
          flavors: flavors,
          seconds: seconds,
          onEscaped: onEscaped,
          onCaught: onCaught,
          onReopen: onReopen,
          sounds: sounds,
          random: random,
          look: look),
    ),
  );
  return escaped ?? false;
}

class _PoliceGame extends StatefulWidget {
  const _PoliceGame(
      {required this.flavors,
      required this.seconds,
      required this.onEscaped,
      required this.onCaught,
      this.onReopen,
      this.sounds,
      this.random,
      this.look = StallLook.cart});

  /// 推車的樣子：玩家現在的攤車。
  final StallLook look;
  final List<CutletFlavor> flavors;
  final Random? random;
  final SoundService? sounds;
  final int seconds;
  final Future<void> Function() onEscaped;
  final Future<int> Function() onCaught;
  final Future<bool> Function()? onReopen;

  @override
  State<_PoliceGame> createState() => _PoliceGameState();
}

class _PoliceGameState extends State<_PoliceGame> with TickerProviderStateMixin {
  late final _timer = AnimationController(vsync: this, duration: Duration(seconds: widget.seconds));
  late final List<Widget> _items = _rollItems();

  /// 要收的 [StallEventRules.policeItems] 樣：油鍋、紙袋雞排，和兩種口味的雞排、粉罐（只上架一種就都是那種），位置打亂。
  List<Widget> _rollItems() {
    final random = widget.random ?? Random();
    final flavors = [
      ...widget.flavors.isEmpty ? const [CutletFlavor.original] : widget.flavors
    ]..shuffle(random);
    Widget art(String path) => Image.asset(path, fit: BoxFit.contain, excludeFromSemantics: true);
    return [
      art('assets/street/wok.png'),
      art('assets/street/cutlet_bag.png'),
      for (final f in [flavors.first, flavors[1 % flavors.length]]) ...[
        FittedBox(child: FlavorCutlet(f, size: 64)),
        art(f.canImage),
      ],
    ]..shuffle(random);
  }

  final Set<int> _packed = {};

  /// 正在飛進推車的東西。
  final Set<int> _flying = {};
  static const _flyTime = Duration(milliseconds: 300);

  /// 東西落進推車，推車彈一下。
  late final _bump = AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);

  /// 收完以後的動畫：主角推走攤車、警察追進來撲空、掉頭走掉。演完才跳結果。
  late final _chase = AnimationController(vsync: this, duration: const Duration(milliseconds: 4600))
    ..addListener(_chaseSound)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) setState(() => _escaped = true);
    });
  bool _chasing = false;
  bool _whistled = false;

  void _chaseSound() {
    if (_whistled || _chase.value < _policeIn || _chase.value >= 1) return;
    _whistled = true;
    widget.sounds?.play(Sfx.whistle);
  }

  /// 6 樣都點到了：當下就算躲過，只是等動畫演完才跳結果。
  bool _won = false;

  /// 結果：null 還在玩；true 躲過；false 被抓。
  bool? _escaped;
  int _taken = 0;

  /// 看廣告復業：播放中、已經復業。
  bool _reopening = false;
  bool _reopened = false;

  Future<void> _reopen() async {
    final reopen = widget.onReopen;
    if (reopen == null || _reopening || _reopened) return;
    setState(() => _reopening = true);
    final ok = await reopen();
    if (mounted) {
      setState(() {
        _reopening = false;
        _reopened = ok;
      });
    }
  }

  /// 上一次播滴答時還剩幾秒（整數），每少一秒「滴、答」交替一聲。
  late int _tickedAt = widget.seconds;

  void _tick() {
    if (_escaped != null || _won) return;
    final left = (widget.seconds * (1 - _timer.value)).ceil();
    if (left >= _tickedAt || left <= 0) return;
    _tickedAt = left;
    widget.sounds?.play(left.isOdd ? Sfx.hurry : Sfx.hurryTock);
  }

  @override
  void initState() {
    super.initState();
    _timer.addListener(_tick);
    _timer.forward().whenCompleteOrCancel(() {
      if (mounted && _escaped == null && _timer.isCompleted) _finish(false);
    });
  }

  @override
  void dispose() {
    _timer.dispose();
    _bump.dispose();
    _chase.dispose();
    super.dispose();
  }

  Future<void> _finish(bool escaped) async {
    if (_escaped != null || _won) return;
    _timer.stop();
    if (!escaped) {
      setState(() => _escaped = false);
      final taken = await widget.onCaught();
      if (mounted) setState(() => _taken = taken);
      return;
    }
    _won = true;
    final still = MediaQuery.of(context).disableAnimations;
    await widget.onEscaped();
    if (!mounted) return;
    if (still) {
      setState(() => _escaped = true);
      return;
    }
    // 等最後一樣飛進去、推車彈完再開演
    await Future<void>.delayed(_flyTime + const Duration(milliseconds: 150));
    if (!mounted) return;
    setState(() => _chasing = true);
    _chase.forward();
  }

  void _landed(int i) {
    if (!mounted) return;
    setState(() => _flying.remove(i));
    _bump.forward(from: 0);
  }

  void _pack(int i) {
    if (_escaped != null || _won || _packed.contains(i)) return;
    widget.sounds?.play(Sfx.flip);
    setState(() {
      _packed.add(i);
      if (!MediaQuery.of(context).disableAnimations) _flying.add(i);
    });
    if (_packed.length == _items.length) _finish(true);
  }

  @override
  Widget build(BuildContext context) {
    final escaped = _escaped;
    if (escaped != null) {
      return StallDialog(
        key: ValueKey(escaped ? 'police_escaped' : 'police_caught'),
        title: escaped ? l10n.event03 : l10n.event05,
        face: escaped ? 'assets/street/player_smug.png' : 'assets/street/player_cry.png',
        actions: [
          StallDialogButton(
              key: const ValueKey('event_ok'), label: l10n.event07, onTap: () => Navigator.of(context).pop(escaped)),
        ],
        children: [
          if (escaped)
            TicketStrip(label: l10n.eventPoliceReward, price: '+${CoinText.marker} ${StallEventRules.escapeReward}')
          else if (_taken > 0)
            TicketStrip(label: l10n.eventPoliceTaken, price: '-${CoinText.marker} $_taken'),
          if (escaped || _taken > 0) const SizedBox(height: 14),
          StallDialogNote(escaped
              ? l10n.event04
              : (_reopened ? l10n.eventReopenDone : l10n.event06(StallEventRules.pause.inMinutes))),
          if (!escaped && widget.onReopen != null && !_reopened) ...[
            const SizedBox(height: 12),
            StallDialogButton(
                key: const ValueKey('police_reopen_ad'),
                label: l10n.eventReopenAd,
                onTap: _reopening ? null : _reopen,
                primary: false),
          ],
        ],
      );
    }
    if (_chasing) {
      return StallDialog(
        key: const ValueKey('police_chase'),
        title: l10n.eventPoliceRun,
        face: null, // 警察在下面的街景裡
        actions: const [],
        children: [
          LayoutBuilder(
            builder: (context, c) => GestureDetector(
              key: const ValueKey('police_chase_skip'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _chase.value = 1,
              child: _chaseScene(c.maxWidth, MediaQuery.sizeOf(context).height < 700 ? 220 : 270),
            ),
          ),
        ],
      );
    }
    return StallDialog(
      key: const ValueKey('police_game'),
      title: l10n.event01,
      face: 'assets/street/police_stand.png',
      actions: const [],
      children: [
        StallDialogNote(l10n.event02(_items.length)),
        const SizedBox(height: 12),
        // 剩下的時間
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(color: Wood.outline, borderRadius: BorderRadius.circular(9)),
          child: AnimatedBuilder(
            animation: _timer,
            builder: (context, _) => ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: LinearProgressIndicator(
                key: const ValueKey('police_timer'),
                value: 1 - _timer.value,
                minHeight: 12,
                color: StreetColors.red,
                backgroundColor: Wood.edge,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) => _yard(c.maxWidth)),
      ],
    );
  }

  static const _columns = 3;
  static const _gap = 10.0;

  /// 上面是要收的東西（一排 3 樣，格子跟著視窗寬度放大，比較好點），下面是推車。
  Widget _yard(double w) {
    final cell = (w - _gap * (_columns - 1)) / _columns;
    final rows = (_items.length / _columns).ceil();
    final cartTop = rows * (cell + _gap) + 4;
    final cartH = MediaQuery.sizeOf(context).height < 700 ? 66.0 : 104.0;
    Offset cellAt(int i) => Offset(i % _columns * (cell + _gap), i ~/ _columns * (cell + _gap));
    final cartC = Offset(w / 2, cartTop + cartH * 0.55);
    return SizedBox(
      height: cartTop + cartH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < _items.length; i++)
            Positioned(left: cellAt(i).dx, top: cellAt(i).dy, width: cell, height: cell, child: _item(i)),
          Positioned(left: 0, right: 0, top: cartTop, height: cartH, child: _cart()),
          Positioned(
            right: 0,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: Wood.plaque,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Wood.outline, width: 2),
              ),
              child: Text('${_packed.length}/${_items.length}',
                  key: const ValueKey('police_progress'),
                  style: const TextStyle(color: Wood.ink, fontSize: 16, fontWeight: FontWeight.w900)),
            ),
          ),
          for (final i in _flying)
            TweenAnimationBuilder<double>(
              key: ValueKey('police_flying_$i'),
              tween: Tween(begin: 0, end: 1),
              duration: _flyTime,
              onEnd: () => _landed(i),
              builder: (context, t, child) {
                // 先往上拋一點，再落進推車，越飛越小
                final from = cellAt(i) + Offset(cell / 2, cell / 2);
                final at = Offset.lerp(from, cartC, Curves.easeIn.transform(t))! - Offset(0, 46 * sin(t * pi));
                final size = cell * 0.8 * (1 - 0.6 * t);
                return Positioned(
                  left: at.dx - size / 2,
                  top: at.dy - size / 2,
                  width: size,
                  height: size,
                  child: IgnorePointer(child: Transform.rotate(angle: t * 0.9, child: child)),
                );
              },
              child: _items[i],
            ),
        ],
      ),
    );
  }

  /// 推車：玩家現在的攤車。東西落進去彈一下。
  Widget _cart() => AnimatedBuilder(
        animation: _bump,
        builder: (context, child) {
          final hop = sin(_bump.value * pi);
          return Transform.scale(
              scaleX: 1 + 0.07 * hop, scaleY: 1 - 0.09 * hop, alignment: Alignment.bottomCenter, child: child);
        },
        child: Image.asset(widget.look.art,
            key: const ValueKey('police_cart'), fit: BoxFit.contain, excludeFromSemantics: true),
      );

  /// 警察什麼時候跑進來、停下來找人、掉頭走掉（整段的比例）。
  static const _policeIn = 0.26;
  static const _policeStop = 0.46;
  static const _policeTurn = 0.76;

  static const _pushArt = 'assets/street/player_push.png';
  static const _runArt = 'assets/street/police_run.png';
  static const _lookArt = 'assets/street/police_stand.png';
  static const _walkArt = 'assets/street/police_walk.png';

  /// 動畫的圖先載入，開演時才不會閃一下。
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final path in const [_pushArt, _runArt, _lookArt, _walkArt]) {
      precacheImage(AssetImage(path), context);
    }
  }

  /// 收完以後的街景：主角推著攤車往左溜走，警察從右邊追進來，左看右看找不到人，掉頭往右走掉。
  Widget _chaseScene(double w, double h) {
    final roadH = h * 0.26;
    final personH = h * 0.54;
    final cartH = h * 0.62;
    final feet = h * 0.09;
    Widget at(double x, double width, double height, Widget child, {double hop = 0}) =>
        Positioned(left: x - width / 2, bottom: feet + hop, width: width, height: height, child: child);
    Widget art(String path) =>
        Image.asset(path, fit: BoxFit.contain, alignment: Alignment.bottomCenter, excludeFromSemantics: true);
    return Container(
      height: h,
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Wood.outline, width: 2.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AnimatedBuilder(
          animation: _chase,
          builder: (context, _) {
            final t = _chase.value;
            double phase(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
            // 主角：先蹲一下使力，再推著車衝出左邊
            final push = Curves.easeInBack.transform(phase(0.02, 0.36));
            final cartX = w * 0.37 - push * w * 1.3;
            final sec = t * _chase.duration!.inMilliseconds / 1000;
            final pushing = push > 0 && push < 1;
            final run = Curves.easeOut.transform(phase(_policeIn, _policeStop));
            final walk = Curves.easeIn.transform(phase(_policeTurn, 1));
            final policeX = w * 1.3 - run * w * 0.78 + walk * w * 0.8;
            final looking = t >= _policeStop && t < _policeTurn;
            // 左看、右看、再左看
            final lookRight = looking && (phase(_policeStop, _policeTurn) * 4).floor().isOdd;
            return Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF241D47), Color(0xFF5B3F78)],
                      ),
                    ),
                  ),
                ),
                const Positioned(left: 0, right: 0, top: 4, child: BulbString()),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: roadH,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xFF756670),
                      border: Border(top: BorderSide(color: Color(0xFFB09C90), width: 4)),
                    ),
                  ),
                ),
                if (push < 1) ...[
                  at(cartX, cartH * 1.1, cartH,
                      Transform.rotate(angle: pushing ? 0.03 * sin(sec * 26) : 0, child: art(widget.look.art))),
                  // 手貼著攤車的右邊推
                  at(
                    cartX + cartH * 0.42 + personH * 0.29,
                    personH * 0.67,
                    personH,
                    art(_pushArt),
                    hop: pushing ? 6 * sin(sec * 20).abs() : 0,
                  ),
                ],
                if (run > 0)
                  at(
                    policeX,
                    personH,
                    personH,
                    looking
                        // 找人：身體往兩邊探
                        ? Transform.rotate(
                            angle: lookRight ? 0.1 : -0.1, alignment: Alignment.bottomCenter, child: art(_lookArt))
                        : Transform.flip(flipX: walk > 0, child: art(run < 1 ? _runArt : _walkArt)),
                    hop: run < 1
                        ? 7 * sin(sec * 18).abs()
                        : walk > 0
                            ? 4 * sin(sec * 10).abs()
                            : 0,
                  ),
                if (looking || (walk > 0 && walk < 0.25))
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: feet + personH + 6,
                    child: Center(child: SpeechBubble(l10n.event18, key: const ValueKey('police_lost'))),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _item(int i) {
    final packed = _packed.contains(i);
    return AnimatedScale(
      scale: packed ? 0 : 1,
      duration: const Duration(milliseconds: 120),
      child: GestureDetector(
        key: ValueKey('police_item_$i'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _pack(i),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Wood.plaque,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Wood.outline, width: 2),
            boxShadow: const [BoxShadow(color: Wood.edge, offset: Offset(0, 3))],
          ),
          // 飛走的那一份另外畫，格子裡的先拿掉
          child: _flying.contains(i) ? null : Center(child: _items[i]),
        ),
      ),
    );
  }
}
