import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/game_booth.dart';
import '../game/achievements.dart';
import '../game/card_skins.dart';
import '../game/items.dart';
import '../game/matching_game.dart';
import '../game/night_market_data.dart';
import 'shop_screen.dart';
import '../services/ad_service.dart';
import '../services/haptics.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/sound_service.dart';
import '../services/review_service.dart';
import '../theme.dart';
import '../widgets/card_widget.dart';
import '../widgets/coin.dart';
import '../widgets/flavor_cutlet.dart';
import '../widgets/game_widgets.dart';
import '../services/economy.dart';
import '../widgets/tutorial.dart';
import '../widgets/match_effects.dart';
import '../widgets/night_scaffold.dart';
import '../l10n/l10n.dart';
import 'booth_round.dart' show boothName;

/// 闖關畫面：招牌（返回鍵、夜市名稱、金幣）、時間／分數／連擊、牌桌、廣告按鈕。
class GameScreen extends StatefulWidget {
  GameScreen({
    super.key,
    required this.levelIndex,
    required this.store,
    required this.ads,
    required this.sounds,
    this.random,
    this.previewSeconds = previewMemorizeSeconds,
    this.purchases,
    this.reviews,
    List<Level>? levelList,
  }) : levelList = levelList ?? levels;

  /// 關卡列表。遊戲用正式的 [levels]；測試可以換成固定的關卡，讓遊戲機制的測試不受關卡調整影響。
  final List<Level> levelList;

  /// 開局翻開全部牌讓玩家記位置的秒數，0 表示不翻。
  final int previewSeconds;

  /// 商店付款（「強化裝備」打開的商店會用到）。沒給就用開發測試用的假商店。
  final PurchaseService? purchases;

  /// 評分提示：第一次拿到三顆星時問（沒給就不問）。
  final ReviewPrompter? reviews;

  /// 從哪一攤開始（過關後可以直接前往下一攤）。
  final int levelIndex;
  final ProgressStore store;
  final AdService ads;
  final SoundService sounds;

  /// 測試時傳入固定種子，讓洗牌結果可預測。
  final Random? random;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

/// 一個進行中的配對特效。
class _Burst {
  _Burst({required this.card, required this.intensity, required this.seed});

  /// 特效出現在哪一張牌上。
  final int card;
  final int intensity;
  final int seed;
}

/// 過關存好的結果：以前的最佳星數、這次的金幣、是否刷新星數、累計玩了幾局。
typedef _WinResult = ({int previousBest, int earned, int special, int signature, int bonus, bool isRecord, int games});

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  /// 每玩完幾局播一次插頁式廣告（過關、時間到都算）。
  static const interstitialEvery = 3;
  static const peekDuration = Duration(seconds: 2);

  late int _levelIndex;
  late MatchingGame _game;
  Timer? _clock;
  Timer? _hideTimer;
  Timer? _peekTimer;
  Timer? _previewTimer;

  /// 開局翻牌還剩幾秒。
  int _previewLeft = 0;

  /// 畫面上進行中的配對特效。
  final List<_Burst> _bursts = [];

  /// 配對成功後先定格，等這段時間才放爆開特效（特效本身還會再等 0.25 秒）：翻開 0.3 秒＋定格 0.4 秒。
  static const burstHold = Duration(milliseconds: 450);
  final List<Timer> _burstTimers = [];
  int _burstCount = 0;

  /// 這一局開始前已達成的成就，用來判斷這局新達成了哪些。
  Set<String> _achievedAtStart = {};

  /// 播廣告、問要不要離開時暫停倒數。
  bool _paused = false;

  /// App 不在前景（回訊息、接電話、下拉通知）：倒數先停住。
  bool _away = false;

  /// 正在離開這個畫面，不要再跳結算視窗。
  bool _leaving = false;

  /// 過關當下就存好的結果，結算視窗照這個顯示。
  Future<_WinResult>? _win;
  String _message = l10n.game01;

  ProgressStore get _store => widget.store;
  SoundService get _sounds => widget.sounds;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startLevel(widget.levelIndex.clamp(0, widget.levelList.length - 1));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelTimers();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _away = state != AppLifecycleState.resumed;

  void _cancelTimers() {
    _clock?.cancel();
    _hideTimer?.cancel();
    _peekTimer?.cancel();
    _previewTimer?.cancel();
    for (final t in _burstTimers) {
      t.cancel();
    }
    _burstTimers.clear();
  }

  void _startLevel(int index) {
    _cancelTimers();
    _paused = false;
    _levelIndex = index;
    Economy.levelStart('tour', level: index + 1);
    if (index == 0) _store.noteTutorialStep('first_level');
    _bursts.clear();
    _restock = null;
    _win = null;
    _game = MatchingGame(
      level: widget.levelList[index],
      random: widget.random,
      bonusSeconds: GearEffects.bonusSeconds(_store.gearLevel(GearType.hat)),
      coinMultiplier: GearEffects.coinMultiplier(_store.gearLevel(GearType.abacus)),
      // 偶爾混進一組稀有或當季小吃；測試傳了固定種子就不混，結果才可預測
      specials: widget.random == null ? specialFoodsOn(DateTime.now()) : const [],
      specialChance: widget.levelList[index].pairs > 2 ? MatchingGame.defaultSpecialChance : 0,
    );
    _achievedAtStart = {
      for (final a in achievements)
        if (_store.isAchieved(a)) a.id
    };
    _message = _startMessage;
    _startPreview();
  }

  /// 開局提示：這一攤有招牌小吃就提醒先吃招牌。
  String get _startMessage {
    final food = _game.level.signatureFood;
    return food == null ? l10n.game01 : l10n.signatureHint(food.name, (MatchingGame.signatureBonusRate * 100).round());
  }

  /// 開局先把牌全部翻開 [previewSeconds] 秒讓玩家記位置，蓋回去後才開始倒數。
  void _startPreview() {
    // 老花眼鏡：開局翻牌記憶多幾秒（關掉翻牌時不加）
    _previewLeft = widget.previewSeconds > 0
        ? widget.previewSeconds + GearEffects.previewBonusSeconds(_store.gearLevel(GearType.glasses))
        : 0;
    if (_previewLeft <= 0) {
      _startClock();
      return;
    }
    // 牌全部翻開，牌桌中央的提示框倒數
    _game.startPreview();
    _message = l10n.game02;
    _sounds.play(Sfx.countdown);
    // 等牌翻開、換頁動畫跑完才開始倒數，玩家才看得滿 [previewSeconds] 秒
    _previewTimer = Timer(previewStartDelay, () {
      _previewTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted || _paused || _away) return; // 問要不要離開、切到背景時先停住
        setState(() => _previewLeft--);
        if (_previewLeft > 0) {
          _sounds.play(Sfx.countdown);
          return;
        }
        timer.cancel();
        setState(() {
          _game.endPreview();
          _message = _startMessage;
        });
        _startClock();
      });
    });
  }

  void _startClock() {
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void _onTick() {
    if (!mounted || _paused || _away) return;
    final before = _game.timeLeft;
    final timeUp = _game.tick();
    setState(() {});
    // 最後幾秒像時鐘一樣「滴、答」提醒（翻牌記憶、清桌時計時暫停，不響）
    if (!timeUp && _game.timeLeft < before && _game.timeLeft <= hurrySeconds) {
      _sounds.play(_game.timeLeft.isOdd ? Sfx.hurry : Sfx.hurryTock);
    }
    if (timeUp) {
      _clock?.cancel();
      _hideTimer?.cancel();
      _sounds.play(Sfx.lose);
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted && !_leaving) _showLoseDialog();
      });
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: CoinText(text), duration: const Duration(seconds: 2)));
  }

  /// 這一局沒玩完就離開或重來。
  void _logQuit() => Economy.levelEnd('tour',
      success: false, level: _levelIndex + 1, stars: 0, revived: _game.revived, quit: true);

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    Navigator.of(context).pop();
  }

  /// 按重新開始：先確認（暫停倒數），確認後從頭開始。
  Future<void> _onRestart() async {
    if (_game.isEnded) return; // 過關或時間到了，等結算視窗
    setState(() => _paused = true);
    final restart = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: NightColors.paper,
        title: Text(l10n.game03, style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
        content: Text(l10n.game04, style: TextStyle(color: NightColors.ink)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.game05, style: TextStyle(color: NightColors.ink)),
          ),
          TextButton(
            key: const ValueKey('confirm_restart'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.game06, style: TextStyle(color: Color(0xFFC0392B), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (restart == true) {
      _sounds.play(Sfx.flip);
      _logQuit();
      setState(() => _startLevel(_levelIndex));
    } else {
      setState(() => _paused = false);
    }
  }

  /// 按返回鍵：遊戲進行中先問一下，避免誤觸。
  Future<void> _onBack() async {
    if (_game.isEnded) {
      await _win; // 過關的成績存好才離開
      if (mounted) _leave();
      return;
    }
    setState(() => _paused = true);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: NightColors.paper,
        title: Text(l10n.game07, style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
        content: Text(l10n.game04, style: TextStyle(color: NightColors.ink)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.game05, style: TextStyle(color: NightColors.ink)),
          ),
          TextButton(
            key: const ValueKey('confirm_leave'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.game08, style: TextStyle(color: Color(0xFFC0392B), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (leave == true) {
      _cancelTimers();
      _logQuit();
      _leave();
    } else {
      setState(() => _paused = false);
    }
  }

  /// 播全螢幕廣告時暫停背景音樂。
  Future<T> _duringAd<T>(Future<T> Function() show) async {
    _sounds.pauseMusic();
    try {
      return await show();
    } finally {
      _sounds.resumeMusic();
    }
  }

  /// 播放獎勵型廣告，播放期間暫停倒數。
  Future<bool> _watchRewarded() async {
    setState(() => _paused = true);
    final earned = await _duringAd(widget.ads.showRewarded);
    if (mounted) setState(() => _paused = false);
    if (!earned && mounted) _toast(l10n.game09);
    return earned;
  }

  /// 新手導覽：第一關、記牌時間過了、還沒配對成功。
  bool get _tutorialCards =>
      !_store.tutorialDone && _levelIndex == 0 && !_game.isPreviewing && !_game.isMatched.contains(true);

  /// 下一張要翻的牌：已經翻開一張就指另一張一樣的，不然指第一張。
  int get _tutorialCard {
    final cards = _game.cards;
    final open = [
      for (var i = 0; i < cards.length; i++)
        if (_game.isFaceUp(i) && !_game.isMatched[i]) i
    ];
    if (open.isEmpty) return 0;
    final first = open.first;
    return [
          for (var i = 0; i < cards.length; i++)
            if (i != first && cards[i].id == cards[first].id) i
        ].firstOrNull ??
        0;
  }

  void _onCardTap(int index) {
    if (_paused) return;
    // 翻錯的兩張還開著時點別的牌：不用等，馬上蓋回去，這一下當成新的第一張
    if (_game.secondPickedIndex != null && (_hideTimer?.isActive ?? false) && !_game.isMatched[index]) {
      _hideTimer!.cancel();
      setState(_game.hideMismatched);
    }
    final result = _game.pick(index);
    switch (result) {
      case PickResult.ignored:
        return;
      case PickResult.firstPicked:
        _sounds.play(Sfx.flip);
        setState(() {});
      case PickResult.mismatched:
        _sounds.play(Sfx.miss);
        setState(() => _message = l10n.game11);
        _hideTimer = Timer(mismatchHideDelay, () {
          if (mounted) setState(_game.hideMismatched);
        });
      case PickResult.matched:
      case PickResult.finished:
        _onMatched();
    }
  }

  /// 翻到雞排補了食材，從哪張牌跳出「+1」。
  ({int card, int amount, int id})? _restock;
  int _restockCount = 0;

  /// 配對到雞排：幫雞排店補食材，飄出補了幾份；已經滿了就不顯示。
  Future<void> _restockFrom(Food food, int card) async {
    final added = await _store.restockFromMatch(food);
    if (added <= 0 || !mounted) return;
    setState(() {
      _message = l10n.stallRestocked(_message, added);
      if (!MediaQuery.of(context).disableAnimations) _restock = (card: card, amount: added, id: _restockCount++);
    });
  }

  /// 配對成功（翻牌或放大鏡）：音效、震動、提示、圖鑑紀錄，全部配完就過關。
  void _onMatched() {
    final food = _game.lastMatched!;
    // 新手導覽：第一關第一次配對成功就算走完
    if (!_store.tutorialDone && _levelIndex == 0) _store.finishTutorial();
    _addBursts();
    final isNew = !_store.discoveredFoods.contains(food.id);
    _store.recordMatch(food);
    _sounds.play(_game.isWon ? Sfx.win : Sfx.match);
    vibrateOnMatch(_store, strong: _game.isWon);
    setState(() {
      final plain = l10n.game13(food.name);
      final head = food.isRare
          ? l10n.rareFoodMatched(plain)
          : (food.isSeasonal
              ? l10n.seasonalFoodMatched(plain)
              : (_game.signatureFirst && _game.matchedPairs == 1 ? l10n.signatureMatched(plain) : plain));
      _message = isNew ? l10n.game14(head) : head;
    });
    _restockFrom(food, _game.lastMatchedCards[1]);
    if (_game.isWon) {
      _clock?.cancel();
      _win = _saveWin();
      // 等最後一組定格、特效放完，再跳出過關視窗
      Future.delayed(burstHold + MatchBurst.duration, () {
        if (mounted && !_leaving) _showWinDialog();
      });
    }
  }

  /// 在剛配對的兩張牌上放特效，最後一組放大。
  void _addBursts() {
    if (MediaQuery.of(context).disableAnimations) return;
    final intensity = _game.isWon ? 7 : 2;
    final cards = _game.lastMatchedCards;
    final bursts = [
      _Burst(card: cards[0], intensity: intensity, seed: _burstCount++),
      _Burst(card: cards[1], intensity: intensity, seed: _burstCount++),
    ];
    // 先讓兩張牌翻開、發光定格一下，看清楚是一對，再爆開
    late final Timer timer;
    timer = Timer(burstHold, () {
      _burstTimers.remove(timer);
      if (mounted) setState(() => _bursts.addAll(bursts));
    });
    _burstTimers.add(timer);
  }

  Future<void> _onItem(ItemType type) async {
    if (_paused || !_game.canUseItem(type)) return;
    if (_store.itemCount(type) == 0) {
      await _offerFreeItem(type);
      return;
    }
    _game.useItem(type);
    _store.consumeItem(type);
    switch (type) {
      case ItemType.magnifier:
        _onMatched();
      case ItemType.hourglass:
        _sounds.play(Sfx.coin);
        setState(() => _message = l10n.game16(MatchingGame.hourglassSeconds));
      case ItemType.charm:
        break; // 大胃王限定，[MatchingGame.canUseItem] 已經擋掉
      case ItemType.luckyCat:
        _sounds.play(Sfx.coin);
        setState(() => _message = l10n.game18);
    }
  }

  /// 道具用完時：看廣告免費領一個。
  Future<void> _offerFreeItem(ItemType type) async {
    setState(() => _paused = true);
    final watch = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: NightColors.paper,
        title: Text(
          l10n.game19(type.emoji, type.label),
          style: const TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800),
        ),
        content: Text(type.description, style: const TextStyle(color: NightColors.ink)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.game20, style: TextStyle(color: NightColors.ink)),
          ),
          TextButton(
            key: const ValueKey('free_item'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              l10n.game21,
              style: TextStyle(color: Color(0xFFA2580A), fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (watch != true) {
      setState(() => _paused = false);
      return;
    }
    if (await _watchRewarded()) {
      await _store.addItem(type);
      if (mounted) {
        setState(() {});
        _toast(l10n.game22(type.label));
      }
    }
  }

  /// 看廣告：偷看全部卡片 2 秒（每局一次）。
  Future<void> _onPeek() async {
    if (!_game.canPeek || _paused) return;
    final earned = await _watchRewarded();
    if (!earned || !mounted || !_game.canPeek) return;
    _hideTimer?.cancel();
    _sounds.play(Sfx.flip);
    setState(() {
      _game.startPeek();
      _message = l10n.game23;
    });
    _peekTimer = Timer(peekDuration, () {
      if (mounted) setState(_game.endPeek);
    });
  }

  /// 過關當下就把星數、解鎖和金幣存好：結算視窗還沒跳出來就離開、或看廣告時 App 被關掉，都不會白玩。
  Future<_WinResult> _saveWin() async {
    // 重玩同一攤只有星數進步才發金幣，而且只拿差額（第一次過關之前是 0 顆星，就是全額）
    final previousBest = _store.bestStars(_levelIndex);
    final base = _game.coinsEarned(previousBest: previousBest);
    // 配到稀有／季節限定小吃：這一攤金幣多一成
    final special = _game.specialBonus(base);
    // 第一組就配到招牌小吃：這一攤金幣多兩成
    final signature = _game.signatureBonus(base);
    final earned = base + special + signature;
    final hasNext = _hasNext;
    final isRecord = await _store.recordStars(_levelIndex, _game.stars);
    if (hasNext) await _store.unlockUpTo(_levelIndex + 2);
    await _store.addClear();
    final games = await _store.addLevelGame();
    await _store.recordWin(stars: _game.stars, mistakes: _game.mistakes);
    Economy.levelEnd('tour', success: true, level: _levelIndex + 1, stars: _game.stars, revived: _game.revived);
    final bonus = await _store.addCoins(earned, source: CoinSource.tour);
    return (
      previousBest: previousBest,
      earned: earned,
      special: special,
      signature: signature,
      bonus: bonus,
      isRecord: isRecord,
      games: games,
    );
  }

  bool get _hasNext => _levelIndex + 1 < widget.levelList.length;

  Future<void> _showWinDialog() async {
    final (:previousBest, :earned, :special, :signature, :bonus, :isRecord, :games) = await _win!;
    if (!mounted || _leaving) return;
    setState(() {}); // 招牌上的金幣更新
    final hasNext = _hasNext;
    final newAchievements = achievements.where((a) => _store.isAchieved(a) && !_achievedAtStart.contains(a.id));
    final choice = await showDialog<ResultChoice>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ResultDialog(
        title: l10n.game24(_game.level.name),
        stars: _game.stars,
        lines: [
          l10n.game25(_game.timeLeft, _game.steps),
          if (previousBest == 0)
            l10n.game26(earned)
          else if (isRecord)
            l10n.game27(earned)
          else
            previousBest >= 3 ? l10n.game29 : l10n.game28(previousBest),
          if (signature > 0) l10n.signatureBonusLine(_game.level.signatureFood!.name, signature),
          if (special > 0) l10n.specialBonusLine(_game.special!.name, special),
          if (bonus > 0) l10n.skinBonusLine(bonus),
          // 第一次過這攤：撈金魚攤、射氣球攤開幕倒數，剛好過到開幕那攤就說開幕了（回夜市街會播開幕動畫）
          if (previousBest == 0 && _tourBoothLine() != null) _tourBoothLine()!,
          if (!hasNext) l10n.game30,
          for (final a in newAchievements) l10n.game31(a.name),
        ],
        adLabel: earned > 0 ? l10n.game32 : null,
        // 有金幣可以 ×2：看廣告是唯一的大按鈕（看完直接前往下一攤），不看廣告用下面的小字連結；
        // 最後一攤的小字是領金幣回到夜市列表。沒有金幣時照舊是大按鈕。
        primaryLabel: earned > 0
            ? (hasNext ? l10n.game51(earned + bonus) : l10n.game52(earned + bonus))
            : (hasNext ? l10n.game33(widget.levelList[_levelIndex + 1].name) : l10n.game34),
        primaryAsLink: true,
        leaveLabel: l10n.game35,
        // 右上角 X 回到夜市列表；過關沒有東西會損失，不用確認
        closeConfirm: ResultDialog.closeWithoutAsking,
        // 還沒有卡背加成、金幣又買得起：提醒可以去買卡背（點了去卡背商店，回來照常前往下一攤）
        tipLabel: widget.purchases != null && _store.skinTipDue ? l10n.skinTip : null,
      ),
    );
    if (!mounted) return;
    if (choice == ResultChoice.upgrade) {
      await Navigator.of(context).push(MaterialPageRoute<Object?>(
        builder: (_) => ShopScreen(
          store: _store,
          sounds: _sounds,
          purchases: widget.purchases!,
          ads: widget.ads,
          stall: ShopStall.cards,
          initialTab: ShopScreen.skinsTab,
        ),
      ));
      if (!mounted) return;
      setState(() {}); // 換了卡背，牌桌跟著換
    }

    // 過關時已經發過一份，看完廣告再補一份
    final watchedAd = choice == ResultChoice.watchAd && await _watchRewarded();
    if (watchedAd) await _store.addCoins(earned, source: CoinSource.tour, ad: true);
    if (!mounted) return;
    _sounds.play(Sfx.coin);
    if (watchedAd) _toast(l10n.game36((earned + bonus) * 2));

    // 每玩完 3 局播一次插頁式廣告；剛看完獎勵型廣告的那次不播，買了移除廣告也不播
    if (games % interstitialEvery == 0 && !watchedAd && !_store.adsRemoved) {
      await _duringAd(widget.ads.showInterstitial);
      if (!mounted) return;
    }

    // 第一次拿到三顆星、這次沒播任何廣告：請玩家評分
    final playedAd = watchedAd || (games % interstitialEvery == 0 && !_store.adsRemoved);
    if (isRecord && _game.stars == 3 && !playedAd) {
      await widget.reviews?.maybeAsk(ReviewMoment.threeStars);
      if (!mounted) return;
    }

    // 最後一攤按「領金幣回到夜市列表」的小字也是離開
    if (choice == ResultChoice.leave || (choice == ResultChoice.primary && !hasNext && earned > 0)) {
      _leave();
      return;
    }
    setState(() => _startLevel(hasNext ? _levelIndex + 1 : _levelIndex));
  }

  Future<void> _showLoseDialog() async {
    final choice = await showDialog<ResultChoice>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ResultDialog(
        title: l10n.game37,
        lines: [l10n.game38(_game.pairsLeft)],
        // 看廣告續命是唯一的大按鈕，重新開始改成小字連結；已經續過命就照舊是大按鈕。右上角 X 回到夜市列表
        adLabel: _game.canRevive ? l10n.game39(MatchingGame.reviveSeconds) : null,
        primaryLabel: l10n.game40,
        primaryAsLink: true,
        leaveLabel: l10n.game35,
        emphasizeAd: true,
        closeConfirm: ResultDialog.closeWithoutAsking,
      ),
    );
    if (!mounted) return;

    switch (choice) {
      case ResultChoice.watchAd:
        final earned = await _watchRewarded();
        if (!mounted) return;
        if (earned && _game.revive()) {
          Economy.event('revive', {'mode': 'tour', 'level': _levelIndex + 1});
          setState(() => _message = l10n.game42(MatchingGame.reviveSeconds));
          _startClock();
        } else {
          await _showLoseDialog(); // 廣告沒播成功，回到時間到的視窗
        }
      case ResultChoice.leave:
        await _endLostGame();
        if (mounted) _leave();
      case ResultChoice.primary:
      case ResultChoice.upgrade: // 時間到已經沒有強化裝備按鈕
      case null:
        await _endLostGame();
        if (mounted) setState(() => _startLevel(_levelIndex));
    }
  }

  /// 時間到、沒有續命：這一局算玩完，每玩完 3 局播一次插頁式廣告（買了移除廣告不播）。
  Future<void> _endLostGame() async {
    Economy.levelEnd('tour', success: false, level: _levelIndex + 1, stars: 0, revived: _game.revived);
    final games = await _store.addLevelGame();
    if (games % interstitialEvery == 0 && !_store.adsRemoved && mounted) {
      await _duringAd(widget.ads.showInterstitial);
    }
  }

  /// 走透透開幕的遊戲攤（撈金魚第 4 攤、射氣球第 6 攤）：剛好過到開幕那攤說開幕了，差兩攤以內倒數。
  String? _tourBoothLine() {
    for (final booth in GameBooth.values.where((b) => b.goal == BoothGoal.tour)) {
      final fish = booth == GameBooth.goldfish;
      if (_store.boothOpeningPending(booth) && _store.levelsCleared == booth.level) {
        return fish ? l10n.boothTourUnlocked : l10n.boothUnlockedNamed(boothName(booth));
      }
      if (!_store.boothOpen(booth) && _store.boothLevelsLeft(booth) <= 2) {
        final left = _store.boothLevelsLeft(booth);
        return fish ? l10n.boothTourCountdown(left) : l10n.boothTourCountdownNamed(left, boothName(booth));
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // 攔下 Android 返回鍵／iOS 返回手勢，改走 _onBack 的確認流程
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: NightScaffold(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSign(),
              const SizedBox(height: 12),
              // 開局記牌時，倒數提示條蓋在時間和步數上，不擋到牌
              Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [_buildHud(), const SizedBox(height: 8), _buildTimeBar()],
                  ),
                  if (_game.isPreviewing)
                    Positioned.fill(
                      child: IgnorePointer(child: PreviewHint(secondsLeft: _previewLeft, height: double.infinity)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(child: _buildBoard()),
              const SizedBox(height: 10),
              Text(
                _message,
                key: const ValueKey('message'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: NightColors.glow, fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              _buildItemBar(),
            ],
          ),
        ),
      ),
    );
  }

  /// 這一攤已經拿滿三顆星，重玩沒有金幣，招財貓用了也是浪費。
  bool _noCoinsLeft(ItemType type) => type == ItemType.luckyCat && _store.bestStars(_levelIndex) >= 3;

  /// 道具列：4 種道具加上看廣告偷看。
  Widget _buildItemBar() {
    return Row(
      children: [
        for (final type in ItemType.values) ...[
          Expanded(
            child: ItemTile(
              key: ValueKey('item_${type.name}'),
              emoji: type.emoji,
              label: type.label,
              // 護身符保的是連擊，走透透沒有；已經三顆星的攤位沒有金幣，招財貓不給用
              badge: type == ItemType.charm
                  ? l10n.game50
                  : _game.usedItems.contains(type)
                      ? l10n.game43
                      : (_noCoinsLeft(type) ? l10n.game12 : '×${_store.itemCount(type)}'),
              onTap: !_paused && _game.canUseItem(type) && !_noCoinsLeft(type) ? () => _onItem(type) : null,
            ),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: ItemTile(
            key: const ValueKey('peek'),
            emoji: '👀',
            label: l10n.game44,
            badge: l10n.game45,
            onTap: _game.canPeek && !_paused ? _onPeek : null,
          ),
        ),
      ],
    );
  }

  Widget _buildSign() {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 14, 8),
      decoration: BoxDecoration(
        color: NightColors.stall,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: NightColors.glow, width: 2),
        boxShadow: [BoxShadow(color: NightColors.glow.withValues(alpha: 0.25), blurRadius: 24)],
      ),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('back'),
            tooltip: l10n.game46,
            onPressed: _onBack,
            color: NightColors.paper,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 小螢幕放不下時縮小成一行，不要被擠成直排
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _game.level.name,
                    style: TextStyle(
                      color: NightColors.glow,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      shadows: [Shadow(color: NightColors.glow.withValues(alpha: 0.55), blurRadius: 12)],
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.game47(_levelIndex + 1, _game.level.city),
                    style: const TextStyle(color: NightColors.mist, fontSize: 13, letterSpacing: 1),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('restart'),
            tooltip: l10n.game06,
            onPressed: _onRestart,
            color: NightColors.paper,
            icon: const Icon(Icons.refresh_rounded),
          ),
          CoinBadge(coins: _store.coins),
        ],
      ),
    );
  }

  Widget _buildHud() {
    Widget cell(String label, String value, Key key, int pulseOn) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(color: NightColors.stall, borderRadius: BorderRadius.circular(8)),
            child: Column(
              children: [
                Text(label, style: const TextStyle(color: NightColors.mist, fontSize: 11, letterSpacing: 1.5)),
                PulseOnIncrease(
                  trigger: pulseOn,
                  scale: 1.3,
                  child: Text(
                    value,
                    key: key,
                    style: const TextStyle(
                      color: NightColors.paper,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
    return Row(
      children: [
        cell(l10n.game48, '${_game.timeLeft}', const ValueKey('time'), 0),
        const SizedBox(width: 8),
        cell(l10n.game49, '${_game.steps}', const ValueKey('steps'), _game.steps),
      ],
    );
  }

  Widget _buildTimeBar() {
    final low = _game.timeLeft <= 10;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(
        value: _game.timeLeft / max(_game.totalSeconds, _game.timeLeft),
        minHeight: 6,
        backgroundColor: NightColors.stall,
        color: low ? NightColors.lantern : NightColors.glow,
      ),
    );
  }

  /// 牌少的關卡固定的欄數：2 張排 2×1、4 張 2×2、6 張 3×2、8 張 4×2、10 張 5×2。
  static const smallBoardColumns = {2: 2, 4: 2, 6: 3, 8: 4, 10: 5};

  /// 牌少時卡片最大的寬度。
  static const maxCardWidth = 110.0;

  Widget _buildBoard() {
    const gap = 8.0;
    final count = _game.cards.length;
    final skin = skinById(_store.equippedSkin);
    return LayoutBuilder(builder: (context, constraints) {
      // 牌少的關卡用固定排法（2×1、2×2、3×2、4×2、5×2）；12 張以上試 4～6 欄，選卡片最大的排法。
      // 卡片比例 3:4，取「寬度放得下」和「高度放得下」中較小的尺寸；牌少時卡片不要大得太誇張
      double fit(int c) {
        final rows = (count / c).ceil();
        final byWidth = (constraints.maxWidth - gap * (c - 1)) / c;
        final byHeight = (constraints.maxHeight - gap * (rows - 1)) / rows * 3 / 4;
        return min(byWidth, byHeight);
      }

      var columns = smallBoardColumns[count] ?? 4;
      var cardWidth = fit(columns);
      if (!smallBoardColumns.containsKey(count)) {
        for (var c = 5; c <= 6; c++) {
          final w = fit(c);
          if (w > cardWidth + 0.5) {
            columns = c;
            cardWidth = w;
          }
        }
      }
      cardWidth = min(cardWidth, maxCardWidth);
      final cardHeight = cardWidth * 4 / 3;
      Offset cardCenter(int i) => Offset(
            (i % columns) * (cardWidth + gap) + cardWidth / 2,
            (i ~/ columns) * (cardHeight + gap) + cardHeight / 2,
          );
      return Center(
        // 每局換新的 key，讓卡片整組重建；否則換關時會播放上一局卡片蓋回去的動畫
        key: ObjectKey(_game),
        child: SizedBox(
          width: cardWidth * columns + gap * (columns - 1),
          // 特效畫在牌桌上層，可以超出牌桌範圍，也不會擋到點牌
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < count; i++)
                    SizedBox(
                      width: cardWidth,
                      height: cardHeight,
                      child: CardWidget(
                        key: ValueKey('card_$i'),
                        food: _game.cards[i],
                        isShow: _game.isFaceUp(i),
                        isMatched: _game.isMatched[i],
                        skin: skin,
                        width: cardWidth,
                        onTap: () => _onCardTap(i),
                      ),
                    ),
                ],
              ),
              // 新手導覽第 4 步：手指指著下一張要翻的牌
              if (_tutorialCards)
                Positioned(
                  left: cardCenter(_tutorialCard).dx - 130,
                  width: 260,
                  bottom: (cardHeight + gap) * ((count - 1) ~/ columns + 1) - gap - cardCenter(_tutorialCard).dy + 4,
                  child: IgnorePointer(child: TutorialTip(text: l10n.tutorial04)),
                ),
              for (final burst in _bursts)
                Positioned(
                  // key 要放在 Stack 的直接子元件上：前面的特效播完移除時，後面的才不會被當成新的重新播放
                  key: ObjectKey(burst),
                  left: cardCenter(burst.card).dx - MatchBurst.size / 2,
                  top: cardCenter(burst.card).dy - MatchBurst.size / 2,
                  child: IgnorePointer(
                    child: MatchBurst(
                      key: ObjectKey(burst),
                      intensity: burst.intensity,
                      seed: burst.seed,
                      onDone: () {
                        if (mounted) setState(() => _bursts.remove(burst));
                      },
                    ),
                  ),
                ),
              if (_restock case final restock?)
                Positioned(
                  key: ValueKey('restock_${restock.id}'),
                  left: cardCenter(restock.card).dx - RestockFloat.width / 2,
                  top: cardCenter(restock.card).dy - RestockFloat.height / 2,
                  child: RestockFloat(
                    amount: restock.amount,
                    onDone: () {
                      if (mounted && _restock?.id == restock.id) setState(() => _restock = null);
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}
