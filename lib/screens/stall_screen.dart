import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/cooking.dart';
import '../game/cutlet_flavor.dart';
import '../game/night_market_data.dart';
import '../game/stall.dart';
import '../game/stall_customers.dart';
import '../game/season_names.dart';
import '../game/stall_decor.dart';
import '../game/stall_unlock.dart';
import '../l10n/l10n.dart';
import '../services/economy.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/sound_service.dart';
import '../widgets/coin.dart';
import '../widgets/flavor_cutlet.dart';
import '../widgets/home_buttons.dart';
import '../widgets/match_effects.dart';
import '../widgets/lanterns.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/rival_card.dart';
import '../widgets/stall_decor_picker.dart';
import '../widgets/stall_party.dart';
import '../widgets/stall_dialog.dart';
import '../widgets/tutorial.dart';
import '../widgets/served_food.dart';
import '../widgets/street_art.dart';
import '../widgets/wood_list.dart';
import '../services/leaderboard_service.dart';
import 'cooking_screen.dart';
import 'game_launcher.dart';
import 'shop_screen.dart';
import 'booth_round.dart' show boothName;
import '../game/game_booth.dart';

/// 我的攤位：客人排隊（生意好）或冷冷清清、領離線收入（看廣告 2 倍）、升級攤車、上架招牌菜、看食材剩多少。
/// 按「去翻牌補貨」回到夜市街（pop 回傳 true，夜市街走到翻牌攤）。
class StallScreen extends StatefulWidget {
  const StallScreen({super.key, required this.launcher, this.onTopUp, this.onServed});
  final GameLauncher launcher;

  /// 金幣旁的綠色＋：打開商店的儲值分頁（跟首頁、夜市街一樣）。
  final Future<void> Function()? onTopUp;

  /// 做好一道菜交給客人時通知夜市街（傳菜的 id），回到街上再演一次遞給客人。
  final ValueChanged<String>? onServed;

  @override
  State<StallScreen> createState() => _StallScreenState();
}

/// 攤位頁下面的三個分頁。
enum _StallTab {
  manage,
  rival,
  decor;

  /// 要攤車到某一級才開放的分頁。
  StallFeature? get feature => switch (this) {
        _StallTab.manage => null,
        _StallTab.rival => StallFeature.rival,
        _StallTab.decor => StallFeature.decor,
      };
}

class _StallScreenState extends State<StallScreen> with TickerProviderStateMixin {
  ProgressStore get _store => widget.launcher.store;
  Timer? _tick;

  bool _busy = false;
  _StallTab _tab = _StallTab.manage;

  /// 在裝潢分頁試擺的東西（還沒買也能先看）。
  ({DecorSlot slot, StallDecor? decor})? _trying;

  /// 攤車換外觀的慶祝：舊攤車搖晃 → 冒煙閃光 → 新攤位長出來、煙火彩帶、橫幅。
  late final _party = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));

  /// 慶祝開始、煙冒出來之前還先畫原本的外觀。
  StallLook? _oldLook;
  StallLook? _newLook;

  /// 剛換上裝潢的登場動畫。
  late final _entrance = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  DecorSlot? _entering;
  bool _entranceBought = false;

  final List<({Offset at, int intensity, int seed})> _bursts = [];
  final List<Timer> _partyTimers = [];
  int _burstSeed = 0;

  /// 出餐動畫：雞排從攤車飛到客人手上 → 客人開心跳一跳 → 拿著往左邊走掉 → 下一位客人補上。
  late final _serveAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));

  /// 正在送出去的那道菜（動畫跑完變回 null）。
  String? _servedFood;

  /// 新的一批客人從右邊走進來，走到攤位前才開口點餐。
  late final _arriveAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600), value: 1);
  bool get _arriving => _arriveAnim.value < 1;

  void _customersArrive() {
    if (MediaQuery.of(context).disableAnimations) return;
    _arriveAnim.forward(from: 0).whenComplete(() {
      if (mounted) setState(() {});
    });
  }

  StallDecor? _decor(DecorSlot slot) => _trying?.slot == slot ? _trying!.decor : _store.decorOn(slot);

  @override
  void initState() {
    super.initState();
    _start();
    // 收入每 30 秒更新一次
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    // 點餐單倒數每秒更新；順便看要不要來新客人點餐、等太久的客人走掉
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _checkOrder());
  }

  Timer? _clock;
  bool _checkingOrder = false;

  /// 看要不要來新的點餐單；等太久的客人走掉（扣人氣）。做菜畫面開著時不動，免得做到一半訂單被收掉；
  /// 正在把菜遞給客人時也先不動，等後面的客人補上來再點。
  Future<void> _checkOrder() async {
    if (!mounted || _checkingOrder || _servedFood != null || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    _checkingOrder = true;
    final hadOrder = _store.stallOrder != null;
    final before = _store.stallLine;
    await _store.maybeNewStallOrder(widget.launcher.random ?? _random);
    _checkingOrder = false;
    if (!mounted) return;
    if (before == 0 && _store.stallLine > 0) _customersArrive();
    // 有單才需要每秒重畫（倒數），單剛消失也重畫一次
    if (hadOrder || _store.stallOrder != null || _store.stallNextCustomerAt != null) setState(() {});
  }

  static final _random = Random();

  Future<void> _cook() async {
    final order = _store.stallOrder;
    if (order == null) {
      _toast(l10n.cook33);
      setState(() {});
      return;
    }
    // 成本不夠：訂單照樣等，先去補
    if (_store.stallOrderStockShort) {
      _toast(l10n.cook38(_store.stallOrderStock - _store.stallStock));
      return;
    }
    if (_store.stallOrderCoinsShort) {
      _toast(l10n.cook37(_store.stallOrderCost));
      return;
    }
    final net = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => CookingScreen(launcher: widget.launcher, order: order)),
    );
    if (!mounted) return;
    setState(() {});
    if (net != null) {
      widget.launcher.sounds.play(Sfx.coin);
      _toast(l10n.cook44(net));
      _deliver(order.foodId);
      widget.onServed?.call(order.foodId);
      await _checkOverflow();
    }
  }

  /// 人氣第一次衝破 100%：跳出慶祝視窗（只有一次）。
  Future<void> _checkOverflow() async {
    if (!await _store.notePopularityOverflow() || !mounted) return;
    final stats = _store.stallStats;
    widget.launcher.sounds.play(Sfx.win);
    await showDialog<void>(
      context: context,
      builder: (context) => StallDialog(
        key: const ValueKey('popularity_overflow'),
        title: l10n.popOverflowTitle,
        face: 'assets/street/player_smug.png',
        actions: [
          StallDialogButton(
              key: const ValueKey('popularity_overflow_ok'),
              label: l10n.popOverflowOk,
              onTap: () => Navigator.of(context).pop())
        ],
        children: [
          Center(
            child: Text('${stats.popularity}%',
                style: TextStyle(
                    color: StreetColors.gold,
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    shadows: outline(Wood.outline))),
          ),
          const SizedBox(height: 8),
          StallDialogNote(l10n.popOverflowBody(stats.popularityCap)),
        ],
      ),
    );
  }

  /// 擺裝潢後看有沒有第一次發現、湊齊的隱藏搭配；有就跳出視窗揭曉，之後再湊齊只跳提示。
  Future<void> _checkDecorSets() async {
    final news = await _store.noteDecorSets();
    if (!mounted) return;
    setState(() {});
    for (final set in {...news.found, ...news.done}) {
      if (!mounted) return;
      final done = news.done.contains(set);
      widget.launcher.sounds.play(Sfx.win);
      await showDialog<void>(
        context: context,
        builder: (context) => StallDialog(
          key: ValueKey('decor_set_${set.name}'),
          title: done ? l10n.decorSetDoneTitle : l10n.decorSetFoundTitle,
          face: 'assets/street/player.png',
          actions: [
            StallDialogButton(
                key: const ValueKey('decor_set_ok'),
                label: l10n.popOverflowOk,
                onTap: () => Navigator.of(context).pop())
          ],
          children: [
            Row(
              children: [
                for (final d in set.pieces)
                  Expanded(
                    child: Opacity(
                      opacity: _store.shownDecor.contains(d) ? 1 : 0.35,
                      child: SizedBox(height: 64, child: Image.asset(d.image, excludeFromSemantics: true)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            StallDialogNote(done
                ? l10n.decorSetDoneBody(set.label, set.bonusFor(set.pieces.length))
                : l10n.decorSetFoundBody(set.label, DecorSet.pairBonus)),
          ],
        ),
      );
    }
  }

  /// 把做好的菜遞給客人（只是動畫，錢已經在做菜畫面結算好了）。
  void _deliver(String foodId) {
    _serveAnim.value = 0;
    setState(() => _servedFood = foodId);
    // 等做菜畫面滑走再開始飛，不然開頭會被轉場蓋住
    _after(const Duration(milliseconds: 400), () {
      _serveAnim.forward(from: 0).whenComplete(() {
        if (mounted) {
          setState(() {
            _servedFood = null;
          });
          // 後面的客人補上來了，馬上點他的單
          _checkOrder();
        }
      });
    });
  }

  Future<void> _start() async {
    // 開張（付開張費）在夜市街做，這裡只結算
    await _store.settleStall();
    final before = _store.stallLine;
    await _store.maybeNewStallOrder(widget.launcher.random ?? _random);
    await _store.syncRival();
    if (!mounted) return;
    if (before == 0 && _store.stallLine > 0) _customersArrive();
    setState(() {});
    await _showRivalResult();
    // 在夜市商店買的裝潢：回到攤位才慶祝發現的搭配、人氣破 100%
    if (!mounted || !_store.stallFeatureOpen(StallFeature.decor)) return;
    await _checkDecorSets();
    if (mounted) await _checkOverflow();
  }

  /// 上週的擂台還沒領獎就跳結算。
  Future<void> _showRivalResult() async {
    final result = _store.rivalResult;
    if (result == null) return;
    final ok = await showRivalResult(context, result);
    if (ok != true || !mounted) return;
    final got = await _store.claimRival();
    if (!mounted) return;
    if (got > 0) {
      widget.launcher.sounds.play(Sfx.coin);
      _toast(l10n.rival26(got));
    }
    setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    _clock?.cancel();
    _party.dispose();
    _entrance.dispose();
    _serveAnim.dispose();
    _arriveAnim.dispose();
    for (final t in _partyTimers) {
      t.cancel();
    }
    super.dispose();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: CoinText(text), duration: const Duration(seconds: 2)));
  }

  Future<void> _collect({required bool doubled}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _collectNow(doubled: doubled);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _collectNow({required bool doubled}) async {
    if (doubled) {
      final sounds = widget.launcher.sounds;
      sounds.pauseMusic();
      final earned = await widget.launcher.ads.showRewarded();
      sounds.resumeMusic();
      if (!mounted) return;
      if (!earned) {
        _toast(l10n.stall12);
        return;
      }
    }
    final hadResult = _store.rivalResult != null;
    final got = await _store.collectStall(doubled: doubled);
    final boards = widget.launcher.leaderboards;
    if (got > 0 && boards.available) unawaited(boards.submit(Leaderboard.stallIncome, _store.stallIncomeTotal));
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.stall11(got));
    // 開著攤位頁跨過週一，領收入時才換週：上週的結果這時跳出來
    if (!hadResult) await _showRivalResult();
  }

  /// 被警察抓到暫停營業中：看廣告馬上復業。
  Future<void> _reopenWithAd() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final sounds = widget.launcher.sounds;
      sounds.pauseMusic();
      final earned = await widget.launcher.ads.showRewarded();
      sounds.resumeMusic();
      if (!mounted) return;
      if (!earned) {
        _toast(l10n.stall12);
        return;
      }
      if (await _store.reopenStall()) {
        widget.launcher.sounds.play(Sfx.coin);
        if (mounted) _toast(l10n.eventReopenDone);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _topUp() async {
    await widget.onTopUp!();
    if (mounted) setState(() {});
  }

  /// 幫攤位取名字（夜市街的木招牌也會換）。
  Future<void> _rename() async {
    await renameStall(context, widget.launcher);
    if (mounted) setState(() {}); // 去商店買券回來，金幣也要更新
  }

  void _after(Duration wait, VoidCallback action) => _partyTimers.add(Timer(wait, () {
        if (mounted) action();
      }));

  /// 依序放幾發煙火；位置以攤位場景的左上角為原點。
  void _fireworks(Duration start, List<(Offset, int)> shots) {
    for (final (i, (at, intensity)) in shots.indexed) {
      _after(start + const Duration(milliseconds: 170) * i,
          () => setState(() => _bursts.add((at: at, intensity: intensity, seed: _burstSeed++))));
    }
  }

  Future<void> _celebrateLook(StallLook from, StallLook to) async {
    if (MediaQuery.of(context).disableAnimations) return;
    setState(() {
      _oldLook = from;
      _newLook = to;
    });
    _after(_party.duration! * 0.19, () {
      widget.launcher.sounds.play(Sfx.win);
      setState(() => _oldLook = null);
    });
    _fireworks(_party.duration! * 0.26, const [
      (Offset(90, 60), 9), (Offset(215, 66), 8), (Offset(300, 84), 9), //
      (Offset(40, 100), 7), (Offset(170, 40), 9), (Offset(265, 50), 7),
    ]);
    await _party.forward(from: 0).orCancel.catchError((_) {});
    if (mounted) setState(() => _newLook = null);
  }

  Future<void> _celebrateDecor(StallDecor decor, {required bool bought}) async {
    widget.launcher.sounds.play(bought ? Sfx.win : Sfx.match);
    if (MediaQuery.of(context).disableAnimations) return;
    setState(() {
      _entering = decor.slot;
      _entranceBought = bought;
    });
    if (bought) {
      _fireworks(_entrance.duration! * 0.3, const [(Offset(0, 70), 7), (Offset(184, 60), 8), (Offset(92, 40), 7)]);
    }
    // 連續換好幾件時，前一段會被取消，由最後一段收尾
    await _entrance.forward(from: 0).orCancel.then((_) {
      if (mounted) setState(() => _entering = null);
    }, onError: (_) {});
  }

  Future<void> _upgrade() async {
    if (_busy) return; // 連點兩次只升一級
    _busy = true;
    final before = StallLook.of(_store.stallLevel);
    // 升級前已經開放的功能（老玩家全部都開了）不再跳解鎖
    final wasOpen = {
      for (final f in StallFeature.values)
        if (_store.stallFeatureOpen(f)) f
    };
    final done = await _store.upgradeStall();
    _busy = false;
    if (!done) {
      if (!mounted) return;
      _toast(l10n.stall24);
      return;
    }
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    final stats = _store.stallStats;
    _toast(l10n.stall28(stats.level, stats.price));
    final look = StallLook.of(stats.level);
    // 攤車換外觀的那一級：變身動畫播完，接著跳出解鎖新功能
    if (look != before) await _celebrateLook(before, look);
    if (StallFeature.unlockedAt(stats.level) case final feature? when mounted && !wasOpen.contains(feature)) {
      await _showUnlock(feature);
    }
    // 攤位升到彈珠台的開幕等級：提醒回夜市街看（回去會播開幕動畫）
    if (mounted && stats.level == GameBooth.pinball.level && _store.boothOpeningPending(GameBooth.pinball)) {
      _toast(l10n.boothUnlockedNamed(boothName(GameBooth.pinball)));
    }
  }

  /// 正在用手指指著哪個剛解鎖的分頁；點進去後換成分頁裡的說明。
  StallFeature? _guideTab;
  StallFeature? _guideInside;

  /// 升級解鎖新功能：提示框說明，有分頁的接著用手指帶過去。
  Future<void> _showUnlock(StallFeature feature) async {
    widget.launcher.sounds.play(Sfx.win);
    await showDialog<void>(
      context: context,
      builder: (context) => StallDialog(
        key: ValueKey('stall_unlock_${feature.name}'),
        title: l10n.unlockTitle(feature.label),
        face: 'assets/street/player_smug.png',
        actions: [
          StallDialogButton(
              key: const ValueKey('stall_unlock_ok'),
              label: feature == StallFeature.events ? l10n.tutorial12 : l10n.unlockGo,
              onTap: () => Navigator.of(context).pop())
        ],
        children: [
          SizedBox(
            height: 72,
            child: Center(
              child: switch (feature) {
                StallFeature.events => Image.asset('assets/street/influencer.png', excludeFromSemantics: true),
                StallFeature.decor => Image.asset(StallDecor.luckyCat.image, excludeFromSemantics: true),
                StallFeature.rival => const Text('⚔️', style: TextStyle(fontSize: 52)),
              },
            ),
          ),
          const SizedBox(height: 8),
          StallDialogNote(switch (feature) {
            StallFeature.events => l10n.unlockEventsBody,
            StallFeature.decor => l10n.unlockDecorBody,
            StallFeature.rival => l10n.unlockRivalBody,
          }),
        ],
      ),
    );
    if (!mounted) return;
    if (feature == StallFeature.rival) await _store.syncRival();
    if (!mounted) return;
    setState(() => _guideTab = feature == StallFeature.events ? null : feature);
  }

  /// 換分頁；離開裝潢時，試擺還沒買的東西收掉。
  void _openTab(_StallTab tab) {
    if (tab.feature case final f? when !_store.stallFeatureOpen(f)) {
      _toast(l10n.unlockLocked(f.level, f.label));
      return;
    }
    if (tab != _tab) Economy.screen('stall_${tab.name}');
    // 進出裝潢、擂台分頁：裡面能做的事都看過了，紅點熄掉
    if (tab == _StallTab.decor || _tab == _StallTab.decor) _store.markDecorDotSeen();
    if (tab == _StallTab.rival) _store.markRivalDotSeen();
    if (tab.feature case final f?) {
      _store.markStallFeatureSeen(f);
      if (_guideTab == f) {
        _guideTab = null;
        _guideInside = f;
      }
    }
    if (tab == _tab) return;
    setState(() {
      _tab = tab;
      _trying = null;
    });
  }

  /// 選一種新口味上架。
  Future<void> _addFlavor() async {
    final cost = _store.stallStats.dishCost;
    if (cost == null) return;
    final candidates = _store.stallFlavorCandidates;
    if (candidates.isEmpty) {
      _toast(l10n.stall26);
      return;
    }
    if (_store.coins < cost) {
      _toast(l10n.stall24);
      return;
    }
    final flavor = await showModalBottomSheet<CutletFlavor>(
      context: context,
      backgroundColor: Wood.mid,
      shape: woodSheetShape,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.stall25, style: WoodText.title.copyWith(fontSize: 19)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final f in candidates)
                    InkWell(
                      key: ValueKey('flavor_${f.name}'),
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
                            FlavorCutlet(f, size: 52),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(f.label,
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
    if (flavor == null || !mounted) return;
    if (!await _store.addStallFlavor(flavor)) {
      _toast(l10n.stall24);
      return;
    }
    if (!mounted) return;
    widget.launcher.sounds.play(Sfx.coin);
    setState(() {});
    _toast(l10n.stall27(flavor.dishName));
  }

  static Widget _foodImage(Food f, double size) => f.image != null
      ? Image.asset(f.image!, width: size, height: size, excludeFromSemantics: true)
      : SizedBox(
          width: size, height: size, child: Center(child: Text(f.emoji, style: TextStyle(fontSize: size * 0.7))));

  @override
  Widget build(BuildContext context) {
    final stats = _store.stallStats;
    return Scaffold(
      backgroundColor: StreetColors.night,
      // 取名字時鍵盤會打開，後面的版面不要跟著擠
      resizeToAvoidBottomInset: false,
      // 放在 bottomNavigationBar，提示訊息才會出現在分頁列上面，不會蓋住它
      bottomNavigationBar: _tabBar(stats),
      body: Stack(
        children: [
          const Positioned.fill(child: QGameBackdrop()),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 12, 6),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('back'),
                        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                      ),
                      // 店名寫在下面的木招牌上（[_nameSign]），這裡放不下 8 個字
                      Expanded(
                        child: Text(
                          l10n.street03,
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
                      if (widget.launcher.leaderboards.available)
                        IconButton(
                          key: const ValueKey('stall_leaderboard'),
                          visualDensity: VisualDensity.compact,
                          tooltip: l10n.stall62,
                          onPressed: () => widget.launcher.leaderboards.show(Leaderboard.stallIncome),
                          icon: const Icon(Icons.leaderboard_rounded, color: StreetColors.gold),
                        ),
                      CoinBadge(coins: _store.coins, onTopUp: widget.onTopUp == null ? null : _topUp),
                    ],
                  ),
                ),
                Expanded(
                  child: AwningBody(
                    child: LayoutBuilder(builder: (context, c) => _tabBody(stats, c.maxHeight)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _pagePadding = EdgeInsets.fromLTRB(14, 12, 14, 14);

  /// 目前分頁的內容；[height] 是雨棚和分頁列中間的高度，街景照它縮放，小螢幕才放得下。
  Widget _tabBody(StallStats stats, double height) {
    final sceneH = (height * 0.34).clamp(150.0, 236.0);
    switch (_tab) {
      // 每天要做的事都在這裡：看攤位、做菜、領錢、升級
      case _StallTab.manage:
        return ListView(
          key: const ValueKey('stall_page_manage'),
          padding: const EdgeInsets.only(top: 12, bottom: 14),
          children: [
            _inset(_nameSign()),
            const SizedBox(height: 4),
            _scene(stats, sceneH),
            _inset(_popularity(stats)),
            const SizedBox(height: 8),
            if (_store.stallOrder case final order? when !_arriving) ...[
              _inset(_orderCard(order)),
              const SizedBox(height: 8),
            ] else if (_store.stallNextCustomerAt case final next? when _store.stallPausedUntil == null) ...[
              Center(
                child: Text(l10n.stallNextCustomer(_clockText(next.difference(_store.now))),
                    key: const ValueKey('stall_next_customer'), style: _night.copyWith(fontSize: 14)),
              ),
              const SizedBox(height: 8),
            ] else if (_store.stallSoldOut && _store.stallPausedUntil == null && _store.stallOrdersLeftToday > 0) ...[
              Center(
                child: Text(l10n.stallSoldOutNext,
                    key: const ValueKey('stall_sold_out_next'), style: _night.copyWith(fontSize: 14)),
              ),
              const SizedBox(height: 8),
            ],
            _inset(_income(stats)),
            const SizedBox(height: 8),
            _inset(PaperCard(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(children: [_upgradeRow(stats), _divider, _dishRow(stats), _divider, _stockRow(stats)]),
            )),
          ],
        );
      case _StallTab.rival:
        return ListView(
          key: const ValueKey('stall_page_rival'),
          padding: _pagePadding,
          children: [
            if (_store.rivalWeek case final week?) ...[
              TutorialTarget(
                active: _guideInside == StallFeature.rival,
                above: false,
                text: l10n.unlockRivalGuide,
                onNext: () => setState(() => _guideInside = null),
                nextLabel: l10n.tutorial12,
                child: RivalCard(
                    week: week, now: _store.now, champion: _store.rivalChampion, look: StallLook.of(stats.level)),
              ),
              const SizedBox(height: 10),
            ],
            _income(stats),
          ],
        );
      // 街景固定在上面，挑裝潢時馬上看得到試擺的樣子
      case _StallTab.decor:
        return Column(
          key: const ValueKey('stall_page_decor'),
          children: [
            const SizedBox(height: 8),
            // 商品區大約 300 高，其餘都留給攤車
            _scene(stats, (height - 308).clamp(170.0, 330.0)),
            Expanded(
              child: SingleChildScrollView(
                padding: _pagePadding,
                child: PaperCard(
                  child: TutorialTarget(
                    active: _guideInside == StallFeature.decor,
                    text: l10n.unlockDecorGuide,
                    onNext: () => setState(() => _guideInside = null),
                    nextLabel: l10n.tutorial12,
                    child: StallDecorPicker(
                      store: _store,
                      onTry: (slot, decor) => setState(() => _trying = (slot: slot, decor: decor)),
                      onUsed: (decor, {required bool bought}) async {
                        _celebrateDecor(decor, bought: bought);
                        await _checkDecorSets();
                        await _checkOverflow();
                      },
                      onPutAway: () async {
                        setState(() {});
                        await _checkOverflow();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _inset(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: child);

  static const _divider = Divider(height: 1, thickness: 1.5, color: Wood.plaqueEdge);

  /// 整排寬的街景：照 236 高的原尺寸畫，再整個縮放成 [height]，裡面的人、攤車和慶祝動畫才不會跑位。
  Widget _scene(StallStats stats, double height) => LayoutBuilder(
        builder: (context, c) => SizedBox(
          height: height,
          width: c.maxWidth,
          child: FittedBox(
            child: SizedBox(width: c.maxWidth * _sceneH / height, height: _sceneH, child: _hero(stats)),
          ),
        ),
      );
  static const _sceneH = 236.0;
  static const _stageW = 380.0;

  /// 攤車中心的 x；裝潢分頁的舞台寬是它的兩倍，攤車就在正中間。
  static const _cartX = 92.0;

  /// 最下面的木板分頁列。
  Widget _tabBar(StallStats stats) {
    final rival = _store.rivalWeek?.rival;
    Widget tab(_StallTab tab, String label, Widget icon, {bool dot = false}) {
      final on = tab == _tab;
      final feature = tab.feature;
      final locked = feature != null && !_store.stallFeatureOpen(feature);
      final fresh = feature != null && !locked && !_store.stallFeatureSeen(feature);
      if (locked) {
        // 還沒解鎖：灰色加鎖頭，點了提示幾級解鎖
        icon = const Icon(Icons.lock_rounded, color: Wood.edge, size: 24);
      }
      return Expanded(
        child: TutorialTarget(
          active: feature != null && _guideTab == feature,
          text: l10n.unlockTapTab(label),
          alignRight: tab == _StallTab.decor,
          child: _tabButton(tab, label, icon, on: on, dot: dot, locked: locked, fresh: fresh),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        gradient:
            LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Wood.light, Wood.mid]),
        border: Border(top: BorderSide(color: Wood.outline, width: 2.5)),
      ),
      padding: EdgeInsets.fromLTRB(10, 8, 10, max(8, MediaQuery.of(context).padding.bottom - 4)),
      child: Row(
        children: [
          // 在別的分頁時，有客人在等就亮紅點
          tab(_StallTab.manage, l10n.stallTabManage, Image.asset(StallLook.of(stats.level).art),
              dot: _tab != _StallTab.manage && _store.stallOrder != null),
          const SizedBox(width: 8),
          // 現在領收入就能拿獎牌、或最後一天還沒拿到銅牌就亮紅點
          tab(_StallTab.rival, l10n.stallTabRival,
              rival == null ? const Center(child: Text('⚔️')) : rivalAvatar(rival, 32),
              dot: _tab != _StallTab.rival && _store.rivalDot),
          const SizedBox(width: 8),
          // 有新買得起的裝潢、或搭配差一件就亮紅點
          tab(_StallTab.decor, l10n.stallTabDecor, Image.asset(StallDecor.luckyCat.image),
              dot: _tab != _StallTab.decor && _store.decorDot),
        ],
      ),
    );
  }

  Widget _tabButton(_StallTab tab, String label, Widget icon,
      {required bool on, required bool dot, required bool locked, required bool fresh}) {
    final ink = locked ? Wood.edge : (on ? StreetColors.goldInk : Wood.ink);
    return PressScale(
      key: ValueKey('stall_tab_${tab.name}'),
      onTap: () => _openTab(tab),
      child: Semantics(
        button: true,
        selected: on,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              height: 50,
              decoration: BoxDecoration(
                color: on ? StreetColors.gold : Wood.plaque.withValues(alpha: locked ? 0.15 : 0.35),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: on ? StreetColors.goldEdge : Wood.edge, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 32, height: 32, child: icon),
                  const SizedBox(width: 5),
                  Text(label, style: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
            if (dot)
              Positioned(
                right: 4,
                top: -3,
                child: Container(
                  key: ValueKey('stall_dot_${tab.name}'),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                      color: StreetColors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2)),
                ),
              ),
            // 剛解鎖還沒點進去看過
            if (fresh)
              Positioned(
                right: 2,
                top: -8,
                child: Container(
                  key: ValueKey('stall_new_${tab.name}'),
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                      color: StreetColors.red,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1.5)),
                  child: const Text('NEW',
                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900, height: 1.2)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 店名的木招牌：整塊都可以點來改名，右邊的鉛筆提示可以改。還沒取名就寫「幫攤位取名字」。
  Widget _nameSign() {
    const pencil = 30.0;
    return Semantics(
      label: l10n.stall34,
      child: PressScale(
        key: const ValueKey('stall_rename'),
        onTap: _rename,
        child: WoodPanel(
          seed: 17,
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const SizedBox(width: pencil), // 跟鉛筆同寬，店名才會在正中間
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      child: StallSignText(_store.stallName ?? l10n.stall34, textKey: const ValueKey('stall_title')),
                    ),
                  ),
                  Container(
                    width: pencil,
                    height: pencil,
                    decoration: BoxDecoration(
                      color: StreetColors.gold,
                      shape: BoxShape.circle,
                      border: Border.all(color: StreetColors.goldEdge, width: 2),
                      boxShadow: const [BoxShadow(color: StreetColors.goldEdge, offset: Offset(0, 2))],
                    ),
                    child: const Icon(Icons.edit_rounded, color: StreetColors.goldInk, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 攤位街景：生意好時客人排隊、頭上冒金幣；人氣冷清時燈暗一半，路人走掉。食材賣光但有人氣時客人站著等補貨。
  /// 裝潢分頁：街景只放攤車（沒有客人和菜單），置中放大，焦點是裝潢。
  bool get _showcase => _tab == _StallTab.decor;

  Widget _hero(StallStats stats) {
    final menu = _store.stallFlavors;
    final quiet = stats.quiet && !_showcase;
    final soldOut = stats.stock <= 0 && !_showcase;
    final pausedUntil = _showcase ? null : _store.stallPausedUntil;
    final look = _oldLook ?? StallLook.of(stats.level);
    // 沒有外框：天空是透明的，直接融進夜市背景
    return ClipRect(
      child: Container(
        key: ValueKey(quiet ? 'stall_quiet' : (stats.busy ? 'stall_busy' : 'stall_normal')),
        color: quiet ? const Color(0x88120E26) : Colors.transparent,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(left: 0, right: 0, bottom: 0, height: 62, child: CustomPaint(painter: _RoadPainter())),
            Positioned(left: 0, right: 0, top: 0, child: _enter(DecorSlot.lights, _lights(quiet))),
            // 攤車和客人固定這麼寬、放在正中間，螢幕寬窄都不會偏一邊
            Positioned.fill(
                child: Transform.scale(
                    // 越後面的攤位越高，放太大會蓋住上面的燈串
                    scale: !_showcase ? 1 : switch (look) { StallLook.cart => 1.2, StallLook.bigCart => 1.15, _ => 1 },
                    alignment: const Alignment(0, 0.92),
                    child: Center(
                        child: SizedBox(
                            width: _showcase ? _cartX * 2 : _stageW,
                            height: _sceneH,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                if (_newLook != null)
                                  Positioned.fill(
                                    child: _partyPaint(
                                        (t) => PartyRaysPainter(progress: t, center: const Offset(92, 120)), _party),
                                  ),
                                // 攤車
                                Positioned(
                                  left: look == StallLook.cart ? 18 : 10,
                                  bottom: look == StallLook.cart ? 26 : 22,
                                  child: ColorFiltered(
                                    colorFilter: quiet
                                        ? const ColorFilter.matrix(
                                            [0.55, 0, 0, 0, 0, 0, 0.55, 0, 0, 0, 0, 0, 0.6, 0, 0, 0, 0, 0, 1, 0])
                                        : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
                                    // 升級換外觀時，新攤位從地面長出來
                                    child: AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 700),
                                      layoutBuilder: (current, previous) => Stack(
                                          alignment: Alignment.bottomCenter,
                                          children: [...previous, if (current != null) current]),
                                      transitionBuilder: (child, animation) => FadeTransition(
                                        opacity: animation.drive(Tween(begin: 0.0, end: 1.0)
                                            .chain(CurveTween(curve: const Interval(0, 0.6)))),
                                        child: ScaleTransition(
                                            scale: animation.drive(Tween(begin: 0.7, end: 1.0)
                                                .chain(CurveTween(curve: Curves.easeOutBack))),
                                            alignment: Alignment.bottomCenter,
                                            child: child),
                                      ),
                                      child: _shaking(_stallArt(look), key: ValueKey(look)),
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
                                            style: const TextStyle(
                                                color: StreetColors.redInk, fontSize: 14, fontWeight: FontWeight.w900)),
                                      ),
                                    ),
                                  ),
                                if (pausedUntil != null)
                                  Positioned(
                                    left: 24,
                                    top: soldOut ? 80 : 46,
                                    child: Transform.rotate(
                                      angle: 0.08,
                                      child: Container(
                                        key: const ValueKey('stall_paused'),
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Wood.plaque,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: StreetColors.redInk, width: 2),
                                        ),
                                        child: Text(l10n.event13(_minutesUntil(pausedUntil)),
                                            style: const TextStyle(
                                                color: StreetColors.redInk, fontSize: 14, fontWeight: FontWeight.w900)),
                                      ),
                                    ),
                                  ),
                                if (_decor(DecorSlot.ornament) case final ornament?)
                                  Positioned(
                                    left: 6,
                                    bottom: 10,
                                    child: _enter(
                                      DecorSlot.ornament,
                                      Image.asset(ornament.image,
                                          key: const ValueKey('stall_ornament'),
                                          height: 64,
                                          excludeFromSemantics: true),
                                    ),
                                  ),
                                if (!_showcase)
                                  Positioned.fill(
                                      child: LayoutBuilder(builder: (context, c) => _people(stats, c.maxWidth))),
                                // 上架的口味
                                if (menu.isNotEmpty && !_showcase)
                                  Positioned(
                                    right: 10,
                                    top: _decor(DecorSlot.lights) == null ? 38 : 48,
                                    child: Row(
                                      children: [for (final f in menu) FlavorCutlet(f, size: 28)],
                                    ),
                                  ),
                                ..._partyLayers(look),
                              ],
                            ))))),
          ],
        ),
      ),
    );
  }

  Widget _partyPaint(CustomPainter Function(double t) painter, Animation<double> animation, {Key? key}) =>
      IgnorePointer(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) => CustomPaint(key: key, painter: painter(animation.value)),
        ),
      );

  /// 換外觀前，舊攤車左右搖晃、越搖越大。
  Widget _shaking(Widget art, {required Key key}) => AnimatedBuilder(
        key: key,
        animation: _party,
        builder: (context, child) {
          final t = _oldLook == null ? 0.0 : partyPhase(_party.value, 0, 0.19);
          return Transform.rotate(angle: sin(t * 10 * pi) * 0.045 * t, alignment: Alignment.bottomCenter, child: child);
        },
        child: art,
      );

  /// 剛換上的裝潢用登場動畫，其他照常。
  Widget _enter(DecorSlot slot, Widget child) => AnimatedBuilder(
        animation: _entrance,
        builder: (context, child) => _entering != slot
            ? child!
            : switch (slot) {
                DecorSlot.sign => DecorEntrance.swing,
                DecorSlot.lights => DecorEntrance.drape,
                DecorSlot.ornament => DecorEntrance.drop,
              }
                .apply(_entrance.value, child!),
        child: child,
      );

  /// 慶祝的圖層：煙、彩帶、煙火、星星、橫幅。
  List<Widget> _partyLayers(StallLook look) {
    final newLook = _newLook;
    final entering = _entering;
    // 裝潢分頁的舞台只有攤車那麼寬，彩帶和星星往兩邊撐開
    final spread = _showcase ? 50.0 : 0.0;
    return [
      if (newLook != null) ...[
        Positioned.fill(
            child: _partyPaint((t) => PartySmokePainter(progress: t, ground: const Offset(92, 206)), _party)),
        Positioned.fill(
          child: _partyPaint((t) => ConfettiPainter(progress: partyPhase(t, 0.24, 1)), _party,
              key: const ValueKey('stall_party')),
        ),
      ],
      if (entering != null) ...[
        Positioned(
          left: -spread,
          right: -spread,
          top: 0,
          bottom: 0,
          child: LayoutBuilder(
            builder: (context, c) => _partyPaint(
                (t) => SparklePainter(
                      progress: t,
                      area: switch (entering) {
                        DecorSlot.sign => Rect.fromCenter(
                            center: Offset(_cartX + spread, look == StallLook.cart ? 112 : 104),
                            width: 120,
                            height: 44),
                        DecorSlot.lights => Rect.fromLTWH(10, 8, c.maxWidth - 20, 38),
                        DecorSlot.ornament => Rect.fromLTWH(4 + spread, c.maxHeight - 78, 56, 68),
                      },
                    ),
                _entrance,
                key: const ValueKey('decor_sparkles')),
          ),
        ),
        if (_entranceBought)
          Positioned(
            left: -spread,
            right: -spread,
            top: 0,
            bottom: 0,
            child: _partyPaint((t) => ConfettiPainter(progress: partyPhase(t, 0.2, 1)), _entrance,
                key: const ValueKey('decor_confetti')),
          ),
      ],
      for (final b in _bursts)
        Positioned(
          left: b.at.dx - MatchBurst.size / 2,
          top: b.at.dy - MatchBurst.size / 2,
          child: IgnorePointer(
            child: MatchBurst(
              key: ValueKey(b.seed),
              intensity: b.intensity,
              seed: b.seed,
              onDone: () {
                if (mounted) setState(() => _bursts.remove(b));
              },
            ),
          ),
        ),
      // 橫幅放在攤位右邊、客人頭上，不擋到新攤位
      if (newLook != null)
        Positioned(
          left: 178,
          right: 6,
          top: 72,
          height: 46,
          child: IgnorePointer(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedBuilder(
                animation: _party,
                builder: (context, _) => PartyBanner(l10n.stall58(newLook.label),
                    key: const ValueKey('stall_party_banner'), progress: _party.value),
              ),
            ),
          ),
        ),
    ];
  }

  /// 場景上方的燈串：原本是彩色燈泡，換上的燈串左右各掛一段；冷清時變暗。
  Widget _lights(bool quiet) {
    final lights = _decor(DecorSlot.lights);
    if (lights == null) return BulbString(dim: quiet);
    return Opacity(
      opacity: quiet ? 0.55 : 1,
      child: Row(
        key: const ValueKey('stall_lights'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < 2; i++) Expanded(child: Image.asset(lights.image, excludeFromSemantics: true)),
        ],
      ),
    );
  }

  /// 攤位的圖加招牌：有換招牌就掛上去，沒有就把名稱寫在升級後外觀的空白木牌上。
  Widget _stallArt(StallLook look) {
    final name = _store.stallName ?? l10n.street03;
    final decor = _decor(DecorSlot.sign);
    final board = look.signOnArt;
    final art = look == StallLook.cart
        ? Image.asset(look.art, height: 150, excludeFromSemantics: true)
        : Image.asset(look.art, width: 161, excludeFromSemantics: true);
    return Stack(
      children: [
        art,
        if (decor != null || board != null)
          Positioned.fill(
            child: LayoutBuilder(builder: (context, c) {
              if (decor != null) {
                final width = look == StallLook.cart ? 88.0 : 104.0;
                final at = look.decorSignOnArt;
                return Stack(
                  children: [
                    Positioned(
                      left: c.maxWidth * at.dx - width / 2,
                      top: c.maxHeight * at.dy - width * 0.16,
                      child: _enter(
                        DecorSlot.sign,
                        StallDecorSign(decor, name, key: const ValueKey('stall_sign'), width: width),
                      ),
                    ),
                  ],
                );
              }
              return Padding(
                padding: EdgeInsets.fromLTRB(
                  c.maxWidth * board!.left,
                  c.maxHeight * board.top,
                  c.maxWidth * (1 - board.right),
                  c.maxHeight * (1 - board.bottom),
                ),
                child: StallSignText(name),
              );
            }),
          ),
      ],
    );
  }

  /// 排隊的客人（和夜市街櫃台前排隊的是同一批人）、冷清時路過的人。
  /// 畫面上最多排幾位（和夜市街一樣）。
  static const _maxCustomers = StallOrderRules.maxGroup;
  static const _passerby = 'assets/street/walker_2.png';

  /// 畫面上的客人就是這一批還沒拿到菜的（[ProgressStore.stallLine]），最前面那位說的就是正在等的單；
  /// 食材賣光時是等補貨的人。
  Widget _people(StallStats stats, double width) {
    const personH = 100.0;
    const bottom = 14.0;
    const bubbleW = 130.0;

    // 圖片預設面向右邊；客人面向左邊的攤車
    Widget person(String image, double x, {required bool facingLeft, Key? key}) => Positioned(
          key: key,
          left: x - 40,
          width: 80,
          bottom: bottom,
          // 攤車換外觀時客人跳起來歡呼，每個人錯開一點
          child: AnimatedBuilder(
            animation: _party,
            builder: (context, child) {
              final t = _newLook == null ? 0.0 : partyPhase(_party.value, 0.28, 0.9);
              return Transform.translate(
                offset: Offset(0, t <= 0 || t >= 1 ? 0 : -14 * sin(t * 6 * pi + x * 0.02).abs() * sin(pi * t)),
                child: child,
              );
            },
            child: Transform.flip(
              flipX: facingLeft,
              child: Image.asset(image, height: personH, excludeFromSemantics: true),
            ),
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

    final paused = _store.stallPausedUntil != null;
    final serving = _servedFood != null;
    // 正在遞菜的那位已經從隊伍裡扣掉了，畫面上還要算他
    final count = min(
        _maxCustomers,
        (paused
            ? 0
            : serving
                ? _store.stallQueue + 1
                : _store.stallLine));
    // 冷清或暫停營業、沒有客人：只有一個路人經過
    if (count == 0) {
      if (!paused && !stats.deserted) return const SizedBox.shrink();
      final x = width - 62;
      final line = paused ? l10n.event16 : (stats.stock <= 0 ? l10n.stall30 : l10n.stall31);
      return Stack(children: [
        person(_passerby, x, facingLeft: false, key: const ValueKey('stall_passerby')),
        above(x, SpeechBubble(line)),
      ]);
    }
    final step = min(68.0, (width - 34 - 206) / max(2, count - 1));
    double x(int i) => 206 + i * step;
    final first = _store.stallCustomer - (serving ? 1 : 0);
    final queue = [for (var i = 0; i < count; i++) StallCustomers.of(first + i)];
    // 出餐時整排由 [_serveLayer] 畫：最前面的拿著菜走掉，後面的往前補
    if (serving) {
      return Stack(clipBehavior: Clip.none, children: [
        _serveLayer(queue.first, x(0),
            personH: personH,
            bottom: bottom,
            bubble: above,
            behind: [for (var j = 1; j < queue.length; j++) (who: queue[j], from: x(j), to: x(j - 1))]),
      ]);
    }
    // 從畫面右邊外面走到自己的位置，後面的晚一點到
    Widget walkIn(int i, Widget child) => Positioned.fill(
          child: AnimatedBuilder(
            animation: _arriveAnim,
            builder: (context, child) {
              final p = ((_arriveAnim.value - i * 0.12) / 0.76).clamp(0.0, 1.0);
              final away = 1 - Curves.easeOutSine.transform(p);
              return Transform.translate(
                offset: Offset(away * (width + 120 - x(0)), p > 0 && p < 1 ? -4 * sin(p * 34).abs() : 0),
                child: child,
              );
            },
            child: Stack(clipBehavior: Clip.none, children: [child]),
          ),
        );
    return Stack(clipBehavior: Clip.none, children: [
      for (var i = count - 1; i >= 0; i--)
        walkIn(i, person(queue[i].image, x(i), facingLeft: !queue[i].facesLeft, key: ValueKey('stall_customer_$i'))),
      // 慶祝時先不說話，讓位給橫幅
      if (_store.stallOrder case final order? when _newLook == null && !_arriving)
        above(x(0), SpeechBubble(order.speech))
      else if (_store.stallWaiting > 0 && _newLook == null && !_arriving) ...[
        above(x(0), SpeechBubble(l10n.stallSoldOutLine1, key: const ValueKey('stall_waiting_line'))),
        // 站得夠開才讓最後一位也說話，泡泡才不會疊在一起
        if (x(count - 1) - x(0) >= 110) above(x(count - 1), SpeechBubble(l10n.stallSoldOutLine2)),
      ],
    ]);
  }

  /// 出餐動畫：菜從攤車飛到最前面的客人手上 → 接到、開心跳 → 往左走出畫面（不再回來），
  /// [behind] 後面排隊的客人同時往前走一格補位。
  Widget _serveLayer(StallCustomer who, double x,
      {required double personH,
      required double bottom,
      required Widget Function(double x, Widget child, {double lift}) bubble,
      List<({StallCustomer who, double from, double to})> behind = const []}) {
    final food = foods.firstWhere((f) => f.id == _servedFood);
    const foodSize = 46.0;
    // 攤車檯面大約的位置（從場景左下角算）
    const from = Offset(104, 96);
    return AnimatedBuilder(
      key: const ValueKey('stall_serving'),
      animation: _serveAnim,
      builder: (context, _) {
        final t = _serveAnim.value;
        double phase(double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
        final fly = Curves.easeOut.transform(phase(0, 0.2));
        final joy = phase(0.2, 0.42);
        final walk = Curves.easeIn.transform(phase(0.42, 0.85));
        // 後面的客人在前一位走開後往前補
        final shift = Curves.easeInOut.transform(phase(0.55, 0.95));
        // 客人位置：跳兩下，再往左走到畫面外
        final px = x + (-110 - x) * walk;
        final hop = joy > 0 && joy < 1 ? 16 * sin(joy * 2 * pi).abs() : 0.0;
        final step = walk > 0 && walk < 1 ? 4 * sin(walk * 26).abs() : 0.0;
        final py = bottom + hop + step;
        // 手的位置（面向左邊，手在身體前面偏左）
        final hand = Offset(px - 22, py + personH * 0.42);
        final foodAt = fly < 1 ? Offset.lerp(from, hand, fly)! + Offset(0, 70 * sin(fly * pi)) : hand;
        Widget positioned(Offset bottomCenter, double w, Widget child) => Positioned(
              left: bottomCenter.dx - w / 2,
              bottom: bottomCenter.dy,
              width: w,
              child: child,
            );
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (j, p) in behind.indexed.toList().reversed)
              positioned(
                Offset(p.from + (p.to - p.from) * shift,
                    bottom + (shift > 0 && shift < 1 ? 3 * sin(shift * 18).abs() : 0)),
                80,
                Transform.flip(
                    flipX: !p.who.facesLeft,
                    child: Image.asset(p.who.image,
                        key: ValueKey('stall_customer_$j'), height: personH, excludeFromSemantics: true)),
              ),
            if (walk < 1)
              positioned(
                Offset(px, py),
                80,
                Transform.rotate(
                  angle: walk > 0 ? 0.05 * sin(walk * 26) : 0,
                  alignment: Alignment.bottomCenter,
                  child: Transform.flip(
                      flipX: !who.facesLeft,
                      child: Image.asset(who.image, height: personH, excludeFromSemantics: true)),
                ),
              ),
            if (walk < 1)
              positioned(
                foodAt - const Offset(0, foodSize / 2),
                foodSize,
                Transform.rotate(
                  angle: fly < 1 ? 0.25 * sin(fly * 2 * pi) : -0.12,
                  child: ServedFood(food, key: const ValueKey('stall_served_food'), size: foodSize),
                ),
              ),
            // 接到菜之後說謝謝，走到一半就收起來
            if (fly >= 1 && walk < 0.5)
              bubble(px,
                  SpeechBubble(StallCustomers.thanksOf(_store.stallCustomer - 1), key: const ValueKey('stall_thanks')),
                  lift: hop + step),
          ],
        );
      },
    );
  }

  static String _clockText(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  /// 客人點餐的卡片：要哪一道、還剩多久、完美出餐的小費，按「炸雞排」進做菜畫面。
  Widget _orderCard(StallOrder order) {
    final food = foods.firstWhere((f) => f.id == order.foodId);
    final left = order.left(_store.now);
    final time = _clockText(left);
    final short = _store.stallOrderCoinsShort || _store.stallOrderStockShort;
    return PaperCard(
      key: const ValueKey('stall_order'),
      glow: true,
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            if (order.flavor case final flavor?) FlavorCutlet(flavor, size: 44) else _foodImage(food, 40),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.cook01(order.portions, order.name), style: _rowTitle),
                  if (_store.stallOrderGrades.length case final done when done > 0)
                    Text(l10n.cookDone(done, order.count),
                        key: const ValueKey('stall_order_done'),
                        style: _sub.copyWith(color: StreetColors.greenInk, fontWeight: FontWeight.w900)),
                  CoinText(l10n.cook02(time, _store.stallOrderBestTip),
                      key: const ValueKey('stall_order_left'), style: _sub),
                  CoinText(l10n.cook39(_store.stallOrderCost, _store.stallOrderStock),
                      key: const ValueKey('stall_order_cost'), style: short ? _warn : _sub),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 88,
              child: _button(
                key: 'stall_cook',
                label: l10n.cook03,
                color: StreetColors.gold,
                edge: StreetColors.goldEdge,
                textColor: StreetColors.goldInk,
                onTap: _cook,
              ),
            ),
          ],
        ),
        // 口味明細放整行，小螢幕才不會一種一行
        if (order.byFlavor.length > 1) _flavorChips(order),
      ]),
    );
  }

  /// 混著點時，每種口味各幾份。
  Widget _flavorChips(StallOrder order) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Wrap(
          key: const ValueKey('stall_order_flavors'),
          spacing: 8,
          children: [
            for (final MapEntry(:key, :value) in order.byFlavor.entries)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FlavorCutlet(key, size: 20),
                  const SizedBox(width: 2),
                  Text('${key.label}×$value', style: _sub.copyWith(fontWeight: FontWeight.w900)),
                ],
              ),
          ],
        ),
      );

  static const _rowTitle = TextStyle(color: Wood.ink, fontSize: 16, fontWeight: FontWeight.w900);
  static const _sub = TextStyle(color: Wood.ink, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3);

  /// 警告字（錢不夠、人氣被扣、暫停營業）。
  static final _warn = _sub.copyWith(color: StreetColors.redInk, fontWeight: FontWeight.w900);

  Widget _popularity(StallStats stats) {
    final p = stats.popularity;
    final label = stats.overflowing
        ? l10n.stallOverflow
        : stats.packed
            ? l10n.stall03
            : stats.busy
                ? l10n.stallBusy
                : (stats.quiet ? l10n.stall05 : l10n.stall04);
    final color = stats.busy ? const Color(0xFFF26A3A) : (stats.quiet ? StreetColors.shutter : StreetColors.gold);
    final group = stats.packed ? '4～5' : '${StallOrderRules.groupSize(p, _random)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 6),
        Row(
          children: [
            Text(l10n.stall02, style: _night),
            const SizedBox(width: 6),
            Text(label, key: const ValueKey('stall_mood'), style: _night.copyWith(color: StreetColors.gold)),
            const SizedBox(width: 8),
            // 超過 100%：滿格的橘色上面再疊金色，疊到上限 200% 是滿的
            Expanded(
                child: stats.overflowing
                    ? WoodBar(
                        key: const ValueKey('stall_overflow_bar'),
                        value: (p - StallStats.overflowFrom) / (StallStats.maxPopularity - StallStats.overflowFrom),
                        color: StreetColors.gold,
                        background: color)
                    : WoodBar(value: p / 100, color: color)),
            const SizedBox(width: 8),
            Text('$p%', style: _night),
          ],
        ),
        const SizedBox(height: 2),
        // 賣光時沒生意，這行改提醒補貨
        if (stats.soldOut)
          Row(
            children: [
              Expanded(
                child: Text(l10n.stallSoldOutHint,
                    key: const ValueKey('stall_sold_out_hint'),
                    style: _night.copyWith(color: const Color(0xFFFFB3A0), fontSize: 13)),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 112,
                child: _button(
                  key: 'stall_restock_now',
                  label: l10n.stall23,
                  color: _restockBlue,
                  edge: _restockEdge,
                  height: 36,
                  fontSize: 14,
                  onTap: _goRestock,
                ),
              ),
            ],
          )
        else
          Text(l10n.stallPopularityPerk(label, group, StallOrderRules.maxCountFor(p)),
              key: const ValueKey('stall_popularity_perk'), style: _night.copyWith(fontSize: 13)),
        Text(l10n.stallPopularityHint(stats.popularityFloor),
            key: const ValueKey('stall_popularity_hint'),
            style: _night.copyWith(color: const Color(0xFFFFE2A8), fontSize: 12)),
      ],
    );
  }

  /// 直接寫在夜空上的字。
  static final _night = TextStyle(
      color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, shadows: outline(StreetColors.ink, width: 1.1));

  /// 到 [until] 還剩幾分鐘（無條件進位）。
  int _minutesUntil(DateTime until) => (until.difference(_store.now).inSeconds / 60).ceil();

  Widget _income(StallStats stats) {
    final pending = _store.stallPendingPreview;
    final minutes = min(StallStats.maxHours * 60, _store.stallPendingMinutes.round());
    return PaperCard(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.stall06, style: _sub),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: CoinText(
                        '${CoinText.marker} $pending',
                        key: const ValueKey('stall_pending'),
                        style: const TextStyle(color: Wood.ink, fontSize: 23, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 6,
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
                flex: 4,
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
          const SizedBox(height: 4),
          if (pending == 0) Text(stats.soldOut ? l10n.stallSoldOutIncome : l10n.stall33, style: _sub),
          // 快賣光了先提醒：賣光後收入就停了，玩家常不知道為什麼一直是 0
          if (_store.stallStockNow case final left when left > 0 && _store.stallPausedUntil == null)
            if (stats.minutesUntilSoldOut(left) case final m when m <= StallStats.lowStockMinutes)
              Text(l10n.stallLowStock(left, m),
                  key: const ValueKey('stall_low_stock'),
                  style: _sub.copyWith(color: StreetColors.red, fontWeight: FontWeight.w900)),
          Wrap(
            spacing: 10,
            children: [
              CoinText(l10n.stall08(stats.incomePerHour), style: _sub),
              Text(l10n.stall07(minutes ~/ 60, minutes % 60, StallStats.maxHours), style: _sub),
            ],
          ),
          if (_store.stallBoostUntil case final until?)
            Text(l10n.event14(_minutesUntil(until)),
                key: const ValueKey('stall_boost'),
                style: _sub.copyWith(color: StreetColors.greenInk, fontWeight: FontWeight.w900)),
          if (_store.stallPausedUntil case final until?) ...[
            Text(l10n.event13(_minutesUntil(until)), style: _warn),
            const SizedBox(height: 6),
            _button(
              key: 'stall_reopen_ad',
              label: l10n.eventReopenAd,
              color: StreetColors.gold,
              edge: StreetColors.goldEdge,
              textColor: StreetColors.goldInk,
              onTap: _busy ? null : _reopenWithAd,
            ),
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
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(width: 42, height: 42, child: Center(child: icon)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(title, style: _rowTitle), CoinText(subtitle, style: _sub)],
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 104,
              child: _button(key: key, label: action, color: color, edge: edge, onTap: onTap, fontSize: 14),
            ),
          ],
        ),
      );

  Widget _upgradeRow(StallStats stats) {
    final cost = stats.upgradeCost;
    return _row(
      key: 'stall_upgrade',
      icon: Image.asset(StallLook.of(stats.level).art, width: 40, height: 40, excludeFromSemantics: true),
      title: l10n.stall13(stats.level),
      subtitle: [
        l10n.stall14(stats.price, stats.maxStock),
        // 下一個要解鎖的功能，給升級一個目標
        if (StallFeature.nextAfter(stats.level) case final f? when !_store.stallFeatureOpen(f))
          l10n.unlockNext(f.level, f.label),
      ].join('\n'),
      action: cost == null ? l10n.stall16 : l10n.stall15(cost),
      onTap: cost == null ? null : _upgrade,
      color: const Color(0xFFF26A3A),
      edge: StreetColors.redInk,
    );
  }

  Widget _dishRow(StallStats stats) {
    final cost = stats.dishCost;
    final menu = _store.stallFlavors;
    return _row(
      key: 'stall_add_dish',
      icon: FlavorCutlet(menu.lastOrNull ?? CutletFlavor.original, size: 40),
      title: l10n.stall17(stats.dishes, StallStats.maxDishes),
      subtitle: l10n.stall18,
      action: cost == null ? l10n.stall20 : l10n.stall19(cost),
      onTap: cost == null ? null : _addFlavor,
    );
  }

  Widget _stockRow(StallStats stats) => _row(
        key: 'stall_restock',
        icon: const Text('🧺', style: TextStyle(fontSize: 25)),
        title: l10n.stall21(stats.stock, stats.maxStock),
        subtitle: l10n.stall22(StallStats.restockPerMatch),
        action: l10n.stall23,
        color: _restockBlue,
        edge: _restockEdge,
        onTap: _goRestock,
      );

  static const _restockBlue = Color(0xFF3F8FD6);
  static const _restockEdge = Color(0xFF1E4F86);

  /// 去翻牌補貨。回傳 true：回到夜市街時走到翻牌攤。
  void _goRestock() => Navigator.of(context).pop(true);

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
    return StreetButton(
      key: ValueKey(key),
      label: label,
      color: color,
      edge: edge,
      onTap: onTap,
      textColor: textColor,
      height: height,
      fontSize: fontSize,
    );
  }
}

/// 攤位前的石板路：整排寬，接著夜空。
class _RoadPainter extends CustomPainter {
  const _RoadPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF85746F), Color(0xFF5F5266)],
        ).createShader(rect),
    );
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 4), Paint()..color = const Color(0xFFB09C90));
    final seam = Paint()
      ..strokeWidth = 1.5
      ..color = const Color(0x40201428);
    for (final (row, y) in [20.0, 40.0].indexed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), seam);
      for (var x = row.isEven ? 24.0 : 54.0; x < size.width; x += 60) {
        canvas.drawLine(Offset(x, y), Offset(x - 7, y + 20), seam);
      }
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => false;
}

/// 取名或改名；名字有換就回傳 true。我的攤位畫面和夜市街共用。
/// 第一次免費；取過名字後要有招牌重置券，沒有就說明去哪裡買、可以直接去商店。
/// [required] 時一定要取名：沒有取消、點旁邊和返回鍵都關不掉。
Future<bool> renameStall(BuildContext context, GameLauncher launcher, {bool required = false}) async {
  final store = launcher.store;
  if (store.stallName != null && store.renameTickets <= 0) {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => StallDialog(
        key: const ValueKey('rename_need_ticket'),
        title: l10n.rename03,
        face: 'assets/street/player.png',
        actions: [
          StallDialogButton(label: l10n.stall36, primary: false, onTap: () => Navigator.of(context).pop()),
          StallDialogButton(
            key: const ValueKey('rename_go_shop'),
            label: l10n.rename05,
            onTap: () => Navigator.of(context).pop(true),
          ),
        ],
        children: [
          TicketStrip(label: l10n.rename06, price: renameTicketPriceLabel(launcher.purchases)),
          const SizedBox(height: 12),
          StallDialogNote(l10n.rename04),
        ],
      ),
    );
    if (go != true || !context.mounted) return false;
    await Navigator.of(context).push(MaterialPageRoute<Object?>(
      builder: (_) =>
          // 招牌重置券在金幣攤
          ShopScreen(
              store: store,
              sounds: launcher.sounds,
              purchases: launcher.purchases,
              ads: launcher.ads,
              initialTab: ShopScreen.topUpTab),
    ));
    return false;
  }
  final name = await showDialog<String>(
    context: context,
    barrierDismissible: !required,
    builder: (context) => _RenameDialog(
      initial: store.stallName ?? '',
      note: store.stallName == null ? l10n.rename01 : l10n.rename02(store.renameTickets),
      required: required,
    ),
  );
  return name != null && await store.renameStall(name);
}

/// 幫攤位取名字的視窗。輸入框的控制器跟著視窗一起釋放（關閉動畫播完才釋放）。
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial, required this.note, this.required = false});
  final String initial;

  /// 輸入框下面的說明。
  final String note;

  /// 一定要取名才能關掉。
  final bool required;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  /// 確認視窗開著時先藏起來，兩個小攤車才不會疊在一起。
  bool _confirming = false;

  /// 名字有髒話、電話、網址這類不能公開的字（排行榜上會給別人看到）。
  bool _rejected = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 空白或沒改就不能存，免得白白用掉一張券。
  bool _canSave(String text) => text.trim().isNotEmpty && text.trim() != widget.initial;

  /// 再問一次才定案：打錯字要花錢才能改。按「再想想」回到輸入框繼續改。
  Future<void> _save() async {
    if (!_canSave(_controller.text)) return;
    final name = _controller.text.trim();
    if (!nameAllowed(name)) {
      setState(() => _rejected = true);
      return;
    }
    setState(() => _confirming = true);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => StallDialog(
        key: const ValueKey('stall_name_confirm'),
        title: l10n.rename10,
        face: 'assets/street/player_smug.png',
        actions: [
          StallDialogButton(
              key: const ValueKey('stall_name_confirm_no'),
              label: l10n.rename12,
              primary: false,
              onTap: () => Navigator.of(context).pop()),
          StallDialogButton(
              key: const ValueKey('stall_name_confirm_yes'),
              label: l10n.rename13,
              onTap: () => Navigator.of(context).pop(true)),
        ],
        children: [
          StallNamePreview(name, key: const ValueKey('stall_name_preview')),
          const SizedBox(height: 12),
          StallDialogNote(l10n.rename11),
        ],
      ),
    );
    if (!mounted) return;
    if (sure == true) {
      Navigator.of(context).pop(name);
    } else {
      setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !widget.required,
        child: Opacity(opacity: _confirming ? 0 : 1, child: _dialog(context)),
      );

  Widget _dialog(BuildContext context) {
    OutlineInputBorder border(Color color) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: color, width: 2.2));
    return StallDialog(
      title: l10n.stall34,
      face: 'assets/street/player.png',
      actions: [
        if (!widget.required)
          StallDialogButton(
              key: const ValueKey('stall_name_cancel'),
              label: l10n.stall36,
              primary: false,
              onTap: () => Navigator.of(context).pop()),
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, value, _) => StallDialogButton(
            key: const ValueKey('stall_name_save'),
            label: l10n.stall37,
            onTap: _canSave(value.text) ? _save : null,
          ),
        ),
      ],
      children: [
        TextField(
          key: const ValueKey('stall_name_field'),
          controller: _controller,
          autofocus: true,
          maxLength: ProgressStore.stallNameMaxLength,
          textAlign: TextAlign.center,
          cursorColor: StreetColors.red,
          style: const TextStyle(color: Wood.ink, fontSize: 20, fontWeight: FontWeight.w900),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: const Color(0xFFFFFAEE),
            hintText: l10n.street03,
            hintStyle: TextStyle(color: Wood.ink.withValues(alpha: 0.35), fontWeight: FontWeight.w800),
            counterStyle: const TextStyle(color: Wood.ink, fontSize: 12, fontWeight: FontWeight.w800),
            enabledBorder: border(Wood.edge),
            focusedBorder: border(StreetColors.gold),
            errorText: _rejected ? l10n.stallNameNotAllowed : null,
            errorStyle: const TextStyle(color: StreetColors.red, fontSize: 13, fontWeight: FontWeight.w900),
            errorBorder: border(StreetColors.red),
            focusedErrorBorder: border(StreetColors.red),
          ),
          onChanged: (_) {
            if (_rejected) setState(() => _rejected = false);
          },
          // 留著鍵盤：還沒打字就按完成時不收起來
          onEditingComplete: _save,
        ),
        const SizedBox(height: 6),
        StallDialogNote(widget.note),
      ],
    );
  }
}
