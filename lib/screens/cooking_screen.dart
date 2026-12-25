import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/cooking.dart';
import '../game/cutlet_flavor.dart';
import '../game/night_market_data.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/sound_service.dart';
import '../widgets/cooking_art.dart';
import '../widgets/flavor_cutlet.dart';
import '../widgets/game_widgets.dart';
import '../widgets/home_buttons.dart';
import '../widgets/street_art.dart';
import 'game_launcher.dart';

/// 客人點餐：親手做一道菜，兩個步驟各自評分，做完端出去拿小費。
/// 點好幾份就一份一份炸，口味可以不同。
/// 中途按返回：做到一半的那份不算，炸好的留著，回來接著做；成本出餐時才扣。做完 pop 回傳淨賺多少（小費扣掉金幣成本；沒做完是 null）。
class CookingScreen extends StatefulWidget {
  const CookingScreen({super.key, required this.launcher, required this.order});

  final GameLauncher launcher;
  final StallOrder order;

  /// 每一步評分後停多久再進下一步。
  static const judgePause = Duration(milliseconds: 1100);

  /// 炸到這個熟度還不起鍋就自動起鍋（焦了）。
  static const burnOut = 1.25;

  /// 搖飲料最多搖幾秒，超過就算失手。
  static const shakeGiveUp = 8.0;

  @override
  State<CookingScreen> createState() => CookingScreenState();
}

@visibleForTesting
class CookingScreenState extends State<CookingScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  Duration _last = Duration.zero;

  /// 畫面動畫用的時間（秒）。
  double _time = 0;

  /// 正在做第幾份（0 開始）；上次做到一半離開的接著做。
  late int portion = widget.launcher.store.stallOrderGrades.length;

  /// 第幾步（0、1）。
  int step = 0;

  /// 這一份兩步的評分。
  final List<CookGrade> grades = [];

  /// 這一份的口味；飲料沒有口味。
  CutletFlavor get _flavor =>
      widget.order.flavors.isEmpty ? CutletFlavor.original : widget.order.flavors[min(portion, widget.order.count - 1)];

  /// 剛評完分、停一下給玩家看結果。
  String? _verdict;
  bool _judging = false;
  bool _finished = false;
  Timer? _pause;

  // 炸雞排
  bool _inPot = false;
  double _fried = 0;
  double _doneness = 0;
  double _pepperTime = 0;
  final List<({double at, bool hit})> _spots = [];
  double _puff = 0;

  /// 「撒中！」泡泡還要顯示幾秒。
  double _bubbleLeft = 0;

  /// 拿了哪一罐粉；只有一種口味時不用選。
  CutletFlavor? _can;

  /// 正在選粉罐：還沒選以前罐子不會動。
  bool get _pickingCan => _dish == CookDish.cutlet && step == 1 && _can == null;

  // 飲料
  bool _holding = false;
  double _level = 0;
  double _meter = 0;
  double _shakeTime = 0;
  bool _shakeStarted = false;

  /// 雞排插圖（載入前用程式畫的）。
  ui.Image? _cutletImage;

  /// 裝在紙袋裡的雞排、只有雞排那一塊。
  ui.Image? _bagImage;
  ui.Image? _bagTopImage;

  /// 上架口味的粉罐圖。
  final _canImages = <CutletFlavor, ui.Image>{};

  /// 空炸鍋插圖。
  ui.Image? _wokImage;

  CookDish get _dish => widget.order.dish;
  Food get _food => foods.firstWhere((f) => f.id == widget.order.foodId);
  SoundService get _sounds => widget.launcher.sounds;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    final flavors = widget.launcher.store.stallFlavors;
    if (flavors.length <= 1) _can = CutletFlavor.original;
    // 全部炸好、還沒端出去就離開了：回來直接結算
    if (portion >= widget.order.count) {
      _finished = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ticker.stop();
        _serve();
      });
    }
    if (_dish == CookDish.cutlet) {
      _loadArt('assets/street/cutlet.png', (img) => _cutletImage = img);
      _loadArt('assets/street/wok.png', (img) => _wokImage = img);
      _loadArt('assets/street/cutlet_bag.png', (img) => _bagImage = img);
      _loadArt('assets/street/cutlet_bag_top.png', (img) => _bagTopImage = img);
      for (final f in {CutletFlavor.original, ...flavors}) {
        _loadArt(f.canImage, (img) => _canImages[f] = img);
      }
    }
  }

  void _loadArt(String path, void Function(ui.Image) use) {
    loadCookingImage(path).then((img) {
      if (mounted) {
        setState(() => use(img));
      } else {
        img.dispose();
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _cutletImage?.dispose();
    _bagImage?.dispose();
    _bagTopImage?.dispose();
    for (final img in _canImages.values) {
      img.dispose();
    }
    _wokImage?.dispose();
    _pause?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  void _onTick(Duration now) {
    final dt = min(0.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (dt <= 0) return;
    setState(() {
      _time += dt;
      if (_puff > 0) _puff = max(0, _puff - dt * 2.5);
      if (_bubbleLeft > 0) {
        _bubbleLeft -= dt;
        // 評分的話要留著，撒一下的「撒中！」一會兒就收掉
        if (_bubbleLeft <= 0 && !_judging) _verdict = null;
      }
      if (_judging || _finished) return;
      switch ((_dish, step)) {
        case (CookDish.cutlet, 0):
          if (_inPot) {
            _fried += dt;
            _doneness = FryRules.doneness(_fried);
            if (_doneness >= CookingScreen.burnOut) _judge(CookGrade.poor, l10n.cook19);
          }
        case (CookDish.cutlet, _):
          if (!_pickingCan) _pepperTime += dt;
        case (CookDish.drink, 0):
          if (_holding) {
            _level += dt / PourRules.secondsToFull;
            if (_level >= 1) {
              _holding = false;
              _judge(CookGrade.poor, l10n.cook20);
            }
          }
        case (CookDish.drink, _):
          if (_shakeStarted) {
            _shakeTime += dt;
            _meter = max(0, _meter - ShakeRules.decayPerSecond * dt);
            if (_shakeTime >= CookingScreen.shakeGiveUp) _judge(CookGrade.poor, l10n.cook17);
          }
      }
    });
  }

  /// 這一步評分，停一下再進下一步或結算。
  void _judge(CookGrade grade, [String? detail]) {
    _judging = true;
    grades.add(grade);
    _verdict = detail ??
        switch (grade) {
          CookGrade.perfect => l10n.cook15,
          CookGrade.good => l10n.cook16,
          CookGrade.poor => l10n.cook17,
        };
    _sounds.play(switch (grade) {
      CookGrade.perfect => Sfx.combo,
      CookGrade.good => Sfx.match,
      CookGrade.poor => Sfx.miss,
    });
    _pause = Timer(CookingScreen.judgePause, () {
      if (!mounted) return;
      if (grades.length >= 2) {
        _portionDone();
        return;
      }
      setState(() {
        step++;
        _judging = false;
        _verdict = null;
      });
    });
  }

  /// 一份做好了：還有下一份就重新下鍋，都好了就端出去。
  Future<void> _portionDone() async {
    final last = portion + 1 >= widget.order.count;
    if (last) {
      _ticker.stop(); // 做完了，動畫停在最後一格
      setState(() => _finished = true);
    }
    await widget.launcher.store.addStallOrderGrade(overallGrade(grades[0], grades[1]));
    if (!mounted) return;
    if (last) {
      await _serve();
      return;
    }
    setState(() {
      portion++;
      step = 0;
      grades.clear();
      _judging = false;
      _verdict = null;
      _inPot = false;
      _fried = 0;
      _doneness = 0;
      _pepperTime = 0;
      _spots.clear();
      _puff = 0;
      if (widget.launcher.store.stallFlavors.length > 1) _can = null;
    });
  }

  // ---------- 操作 ----------

  void _fryOrLift() {
    if (_judging) return;
    if (!_inPot) {
      _sounds.play(Sfx.flip);
      setState(() => _inPot = true);
      return;
    }
    final grade = FryRules.grade(_doneness);
    setState(() => _judge(grade, grade == CookGrade.poor ? (_doneness < FryRules.goodFrom ? l10n.cook18 : l10n.cook19) : null));
  }

  /// 拿粉罐：拿對了開始撒，拿錯這一步就算失手。
  void _pickCan(CutletFlavor flavor) {
    if (_judging || !_pickingCan) return;
    final right = flavor == _flavor;
    if (right) _sounds.play(Sfx.flip);
    setState(() {
      _can = flavor;
      if (!right) _judge(CookGrade.poor, l10n.cookWrongCan(_flavor.label));
    });
  }

  void _shakePepper() {
    if (_judging || _spots.length >= PepperRules.shakes) return;
    final at = PepperRules.position(_pepperTime);
    final hit = PepperRules.hit(at);
    _sounds.play(hit ? Sfx.flip : Sfx.miss);
    setState(() {
      _spots.add((at: at, hit: hit));
      _puff = 1;
      _verdict = hit ? l10n.cook21 : l10n.cook22;
      _bubbleLeft = 0.9;
      if (_spots.length >= PepperRules.shakes) {
        _judge(PepperRules.grade(_spots.where((s) => s.hit).length));
      }
    });
  }

  void _pourDown() {
    if (_judging || step != 0 || _level > 0) return;
    _sounds.play(Sfx.flip);
    setState(() => _holding = true);
  }

  void _pourUp() {
    if (!_holding) return;
    setState(() {
      _holding = false;
      _judge(PourRules.grade(_level));
    });
  }

  void _shakeTap() {
    if (_judging) return;
    _sounds.play(Sfx.flip);
    setState(() {
      _shakeStarted = true;
      _meter = min(1, _meter + ShakeRules.perTap);
      if (_meter >= 1) _judge(ShakeRules.grade(_shakeTime));
    });
  }

  // ---------- 結算 ----------

  Future<void> _serve() async {
    final store = widget.launcher.store;
    final all = store.stallOrderGrades;
    final grade = orderGrade(all);
    final tip = store.stallOrderTip(all);
    final cost = store.stallOrderCost;
    final bonus = store.skinBonus(CoinSource.stallOrder, tip);
    final streak = store.stallStreakAfter(all);
    final popularity = all.fold(0, (sum, g) => sum + StallOrderRules.popularityGain(g)) + StallOrderRules.orderPopularity;
    _sounds.play(grade == CookGrade.poor ? Sfx.lose : Sfx.win);
    final choice = await showDialog<ResultChoice>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ResultDialog(
        title: switch (grade) {
          CookGrade.perfect => l10n.cook23,
          CookGrade.good => l10n.cook24,
          CookGrade.poor => l10n.cook25,
        },
        emphasisLine: (all.length > 1 ? 4 : 3) + (bonus > 0 ? 1 : 0),
        lines: [
          switch (grade) {
            CookGrade.perfect => l10n.cook26,
            CookGrade.good => l10n.cook27,
            CookGrade.poor => l10n.cook28,
          },
          if (all.length > 1)
            l10n.cookGrades(all.where((g) => g == CookGrade.perfect).length, all.where((g) => g == CookGrade.good).length,
                all.where((g) => g == CookGrade.poor).length),
          l10n.cook29(tip),
          if (bonus > 0) l10n.skinBonusLine(bonus),
          l10n.cook40(cost, store.stallOrderStock),
          l10n.cook41(tip + bonus - cost),
          l10n.cookPopularity(popularity),
          if (StallOrderRules.streakBonusPercent(streak) > 0) l10n.cookStreak(streak, StallOrderRules.streakBonusPercent(streak)),
        ],
        adLabel: l10n.cook42,
        primaryLabel: l10n.cook43(tip + bonus - cost),
        primaryAsLink: true,
        leaveLabel: l10n.cook31,
        // 右上角 X 一樣拿得到小費
        closeConfirm: ResultDialog.closeWithoutAsking,
      ),
    );
    if (!mounted) return;
    var doubled = false;
    if (choice == ResultChoice.watchAd) {
      _sounds.pauseMusic();
      doubled = await widget.launcher.ads.showRewarded();
      _sounds.resumeMusic();
    }
    final served = await store.serveStallOrder(widget.order.foodId, all, doubled: doubled);
    if (!mounted) return;
    Navigator.of(context).pop(served == null ? null : served.tip - served.cost);
  }

  // ---------- 畫面 ----------

  @override
  Widget build(BuildContext context) {
    final cutlet = _dish == CookDish.cutlet;
    final instruction = switch ((_dish, step)) {
      (CookDish.cutlet, 0) => l10n.cook06,
      (CookDish.cutlet, _) => _pickingCan ? l10n.cookPickCan(_flavor.dishName) : l10n.cook09(PepperRules.shakes),
      (CookDish.drink, 0) => l10n.cook11(_food.name),
      (CookDish.drink, _) => l10n.cook13,
    };
    final left = widget.order.left(widget.launcher.store.now);
    return Scaffold(
      backgroundColor: StreetColors.night,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('back'),
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: _finished ? null : () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                  ),
                  if (cutlet)
                    FlavorCutlet(_flavor, size: 42)
                  else if (_food.image != null)
                    Image.asset(_food.image!, width: 40, height: 40, excludeFromSemantics: true),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cutlet ? _flavor.dishName : widget.order.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        shadows: outline(StreetColors.ink, width: 1.4),
                      ),
                    ),
                  ),
                  Text(
                    '⏱ ${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')}',
                    key: const ValueKey('cook_order_left'),
                    style: const TextStyle(color: StreetColors.gold, fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            if (widget.order.count > 1) ...[_portions(), const SizedBox(height: 4)],
            Text(
                widget.order.count > 1
                    ? l10n.cookPortion(min(portion + 1, widget.order.count), widget.order.count, step + 1)
                    : l10n.cook05(step + 1),
                key: const ValueKey('cook_step'),
                style: const TextStyle(color: StreetColors.mist, fontSize: 14, fontWeight: FontWeight.w800)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
              child: Text(instruction,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, height: 1.35)),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12), child: _art())),
                  if (_verdict != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 20,
                      child: IgnorePointer(
                        child: Center(
                          child: SpeechBubble(_verdict!, key: const ValueKey('cook_verdict')),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (cutlet && step == 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 14, 28, 18),
                child: SizedBox(
                  key: const ValueKey('cook_doneness_bar'),
                  height: 40,
                  width: double.infinity,
                  child: CustomPaint(
                      painter: WoodMeterPainter.doneness(_doneness, glow: (sin(_time * 5) + 1) / 2)),
                ),
              ),
            Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 20), child: _controls()),
          ],
        ),
      ),
    );
  }

  /// 這張單每一份的口味：做好的打勾，正在做的有金框。
  Widget _portions() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            key: const ValueKey('cook_portions'),
            children: [
              for (final (i, f) in widget.order.flavors.indexed)
                Container(
                  width: 38,
                  height: 38,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: i == portion ? const Color(0x33FFD35A) : const Color(0x1FFFFFFF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: i == portion ? StreetColors.gold : Colors.transparent, width: 2),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Opacity(opacity: i < portion ? 0.45 : 1, child: FlavorCutlet(f, size: 30)),
                      if (i < portion) const Icon(Icons.check_circle_rounded, color: StreetColors.green, size: 22),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _art() {
    return switch ((_dish, step)) {
      (CookDish.cutlet, 0) => CustomPaint(
          key: const ValueKey('cook_fryer'),
          painter: FryerPainter(
              doneness: _doneness, frying: _inPot && !_judging, time: _time, inPot: _inPot, image: _cutletImage, wok: _wokImage)),
      (CookDish.cutlet, _) => CustomPaint(
          key: const ValueKey('cook_pepper'),
          painter: PepperPainter(
            doneness: _doneness,
            // 撒完或評分中罐子停住
            position: _judging ? (_spots.isEmpty ? 0 : _spots.last.at) : PepperRules.position(_pepperTime),
            spots: _spots,
            puff: _puff,
            flavor: _can ?? CutletFlavor.original,
            showCan: !_pickingCan,
            bagImage: _bagImage,
            topImage: _bagTopImage,
            canImage: _canImages[_can ?? CutletFlavor.original],
          )),
      (CookDish.drink, 0) => CustomPaint(
          key: const ValueKey('cook_pour'),
          painter: DrinkPainter(
              level: _level, color: _drinkColor, pouring: _holding, time: _time, pearls: _pearls)),
      (CookDish.drink, _) => GestureDetector(
          key: const ValueKey('cook_shake_cup'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _shakeTap(),
          child: Column(
            children: [
              SizedBox(height: 34, width: double.infinity, child: CustomPaint(painter: shakeMeterPainter(_meter))),
              Expanded(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: DrinkPainter(
                    level: _level,
                    color: _drinkColor,
                    pouring: false,
                    time: _time,
                    pearls: _pearls,
                    sealed: true,
                    shake: _shakeStarted && !_judging ? min(1.0, 0.4 + _meter) : 0,
                  ),
                ),
              ),
            ],
          ),
        ),
    };
  }

  /// 一罐粉：瓶身和口味名。
  Widget _canButton(CutletFlavor flavor, VoidCallback? onTap) => PressScale(
        key: ValueKey('cook_can_${flavor.name}'),
        onTap: onTap ?? () {},
        child: Semantics(
          button: true,
          child: Container(
            height: 112,
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
            decoration: BoxDecoration(
              color: Wood.plaque,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Wood.outline, width: 2),
            ),
            child: Column(
              children: [
                Expanded(child: Image.asset(flavor.canImage, excludeFromSemantics: true)),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(flavor.label,
                      style: const TextStyle(color: Wood.ink, fontSize: 16, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ),
      );

  bool get _pearls => widget.order.foodId == 'bubble_tea';
  Color get _drinkColor => _pearls ? const Color(0xFFC8915A) : const Color(0xFFF7B267);

  Widget _controls() {
    final enabled = !_judging && !_finished;
    Widget button(String key, String label, VoidCallback? onTap, {Color color = StreetColors.gold}) => StreetButton(
          key: ValueKey(key),
          label: label,
          color: color,
          edge: color == StreetColors.gold ? StreetColors.goldEdge : StreetColors.redInk,
          textColor: color == StreetColors.gold ? StreetColors.goldInk : Colors.white,
          height: 60,
          fontSize: 22,
          onTap: enabled ? onTap : null,
        );
    return switch ((_dish, step)) {
      (CookDish.cutlet, 0) => _inPot
          ? button('cook_lift', l10n.cook08, _fryOrLift, color: StreetColors.red)
          : button('cook_fry', l10n.cook07, _fryOrLift),
      (CookDish.cutlet, _) when _pickingCan => Row(
          children: [
            for (final (i, f) in widget.launcher.store.stallFlavors.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _canButton(f, enabled ? () => _pickCan(f) : null)),
            ],
          ],
        ),
      (CookDish.cutlet, _) => Row(
          children: [
            Expanded(child: button('cook_shake_pepper', l10n.cook10, _shakePepper)),
            const SizedBox(width: 12),
            Text('${_spots.length}/${PepperRules.shakes}',
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
          ],
        ),
      // 按住倒：用 Listener 才收得到按下和放開
      (CookDish.drink, 0) => Listener(
          onPointerDown: enabled ? (_) => _pourDown() : null,
          onPointerUp: (_) => _pourUp(),
          onPointerCancel: (_) => _pourUp(),
          child: AbsorbPointer(
            child: button('cook_pour_button', l10n.cook12, enabled && _level == 0 ? () {} : null),
          ),
        ),
      (CookDish.drink, _) => button('cook_shake', l10n.cook14, _shakeTap),
    };
  }
}
