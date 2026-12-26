import 'dart:math';

import 'items.dart';
import 'night_market_data.dart';

/// 一局夜市翻牌的純邏輯，不含任何畫面，方便寫單元測試。
class MatchingGame {
  MatchingGame({
    required this.level,
    List<Food> pool = foods,
    Random? random,
    this.bonusSeconds = 0,
    this.coinMultiplier = 1,
    this.specials = const [],
    this.specialChance = 0,
    Random? specialRandom,
  })  : _pool = pool,
        _random = random ?? Random(),
        _specialRandom = specialRandom ?? Random() {
    reset();
  }

  /// 正式遊戲每一攤有幾成機會混進一組稀有或季節限定小吃（只有一組的第一攤不會）。
  static const defaultSpecialChance = 0.15;

  /// 第一組就配到這一攤的招牌小吃，金幣多幾成。
  static const signatureBonusRate = 0.2;

  /// 第一組就配到招牌小吃。
  bool signatureFirst = false;

  /// 先吃招牌多給的金幣（[earned] 是這一攤原本的金幣）。
  int signatureBonus(int earned) => !signatureFirst || earned <= 0 ? 0 : (earned * signatureBonusRate).ceil();

  /// 配到稀有／季節限定小吃，這一攤的金幣多幾成。
  static const specialBonusRate = 0.1;

  /// 可能混進來的稀有／季節限定小吃（[specialFoodsOn]）；空的就不會有。
  final List<Food> specials;
  final double specialChance;

  /// 另外一顆亂數，抽稀有小吃不會影響原本的洗牌結果。
  final Random _specialRandom;

  /// 這一攤混進來的稀有／季節限定小吃；沒有是 null。
  Food? special;

  /// 配到稀有／季節限定小吃多給的金幣（[earned] 是這一攤原本的金幣）。
  int specialBonus(int earned) => special == null || earned <= 0 ? 0 : (earned * specialBonusRate).ceil();

  static const hourglassSeconds = 10;
  static const luckyCatMultiplier = 1.5;

  final Level level;

  /// 裝備「老闆的帽子」多出來的秒數。
  final int bonusSeconds;

  /// 裝備「算盤」的金幣倍率。
  final double coinMultiplier;

  final List<Food> _pool;
  final Random _random;

  late List<Food> cards;
  late List<bool> isOpen;
  late List<bool> isMatched;

  int? firstPickedIndex;
  int? secondPickedIndex;

  /// 已用步數：翻兩張算 1 步（放大鏡不算）。只給玩家看，沒有上限。
  int steps = 0;
  int timeLeft = 0;
  bool isEnded = false;
  bool isWon = false;

  /// 看廣告「偷看全部」：每局一次，偷看期間不能翻牌。
  bool hintUsed = false;
  bool isPeeking = false;

  /// 開局翻開全部牌讓玩家記位置，這段時間不能翻牌、不倒數、不能偷看。
  bool isPreviewing = false;

  /// 看廣告「+15 秒繼續」：每局一次。
  bool revived = false;
  static const reviveSeconds = 15;

  /// 這一局翻錯的次數（零失誤成就用）。
  int mistakes = 0;

  /// 這一局用過的道具，每種限用一次。
  Set<ItemType> usedItems = {};

  /// 招財貓生效中：這一局金幣 ×1.5。
  bool luckyCatActive = false;

  /// 最近一次配對成功的小吃，給畫面顯示提示。
  Food? lastMatched;

  /// 最近一次配對成功的兩張牌（畫面放特效用）。
  List<int> lastMatchedCards = const [];

  /// 兩張翻錯、等待蓋回去的期間為 true，這段時間不能再翻牌。
  bool get isLocked => secondPickedIndex != null || isPeeking || isPreviewing;

  bool get canPeek => !hintUsed && !isEnded && !isPreviewing;
  bool get canRevive => isEnded && !isWon && !revived;

  int get matchedPairs => isMatched.where((m) => m).length ~/ 2;
  int get pairsLeft => level.pairs - matchedPairs;

  int get totalSeconds => level.seconds + bonusSeconds;

  /// 過關星數：剩餘時間超過一半 3 星、超過 1/4 兩星，其餘 1 星。
  int get stars {
    if (!isWon) return 0;
    final ratio = timeLeft / totalSeconds;
    if (ratio > 0.5) return 3;
    if (ratio > 0.25) return 2;
    return 1;
  }

  /// 過關金幣：每一組 20／30／40 枚（1／2／3 星），算盤和招財貓加成。
  /// [previousBest] 是這一攤以前的最佳星數：重玩只有星數進步才拿差額。
  int coinsEarned({int previousBest = 0}) {
    final base = max(0, coinsPerPair(stars) - coinsPerPair(previousBest)) * level.pairs;
    return (base * coinMultiplier * (luckyCatActive ? luckyCatMultiplier : 1)).round();
  }

  static int coinsPerPair(int stars) => stars <= 0 ? 0 : 10 + 10 * stars;

  void reset() {
    final picks = (_pool.toList()..shuffle(_random)).take(level.pairs).toList();
    // 招牌小吃一定上桌：沒抽到就換掉第一組（不多用亂數，固定種子的洗牌結果不變）
    final signature = level.signature == null ? null : _pool.where((f) => f.id == level.signature).firstOrNull;
    if (signature != null && !picks.contains(signature)) picks[0] = signature;
    signatureFirst = false;
    special = null;
    if (specials.isNotEmpty && picks.length >= 2 && _specialRandom.nextDouble() < specialChance) {
      // 換掉最後一組；最後一組剛好是招牌就換第一組，招牌不會被蓋掉
      final at = picks.last == signature ? 0 : picks.length - 1;
      special = picks[at] = specials[_specialRandom.nextInt(specials.length)];
    }
    cards = [...picks, ...picks]..shuffle(_random);
    isOpen = List.filled(cards.length, false);
    isMatched = List.filled(cards.length, false);
    firstPickedIndex = null;
    secondPickedIndex = null;
    steps = 0;
    timeLeft = totalSeconds;
    isEnded = false;
    isWon = false;
    hintUsed = false;
    isPeeking = false;
    isPreviewing = false;
    revived = false;
    mistakes = 0;
    usedItems = {};
    luckyCatActive = false;
    lastMatched = null;
    lastMatchedCards = const [];
  }

  PickResult pick(int index) {
    if (isEnded || isLocked || isOpen[index]) return PickResult.ignored;

    isOpen[index] = true;

    final first = firstPickedIndex;
    if (first == null) {
      firstPickedIndex = index;
      return PickResult.firstPicked;
    }

    steps++;
    if (cards[first] == cards[index]) {
      return _match(first, index);
    }

    secondPickedIndex = index;
    mistakes++;
    return PickResult.mismatched;
  }

  PickResult _match(int a, int b) {
    isOpen[a] = true;
    isOpen[b] = true;
    isMatched[a] = true;
    isMatched[b] = true;
    firstPickedIndex = null;
    lastMatched = cards[b];
    lastMatchedCards = [a, b];
    if (matchedPairs == 1 && cards[b].id == level.signature) signatureFirst = true;

    if (pairsLeft == 0) {
      isEnded = true;
      isWon = true;
      return PickResult.finished;
    }
    return PickResult.matched;
  }

  bool canUseItem(ItemType type) {
    if (isEnded || usedItems.contains(type)) return false;
    return switch (type) {
      ItemType.magnifier => !isLocked,
      ItemType.charm => false, // 走透透沒有連擊，護身符留給大胃王
      _ => true,
    };
  }

  /// 使用道具。不能用時回傳 false。放大鏡用完要看 [isWon] 判斷是否過關。
  bool useItem(ItemType type) {
    if (!canUseItem(type)) return false;
    usedItems.add(type);
    switch (type) {
      case ItemType.magnifier:
        // 已經翻開一張就配那一張，否則配第一組還沒配對的牌
        final a = firstPickedIndex ?? isMatched.indexOf(false);
        final b =
            List.generate(cards.length, (i) => i).firstWhere((i) => i != a && !isMatched[i] && cards[i] == cards[a]);
        _match(a, b);
      case ItemType.hourglass:
        timeLeft += hourglassSeconds;
      case ItemType.charm:
        break;
      case ItemType.luckyCat:
        luckyCatActive = true;
    }
    return true;
  }

  /// 翻錯後把兩張牌蓋回去（畫面會在延遲後呼叫）。
  void hideMismatched() {
    final first = firstPickedIndex;
    final second = secondPickedIndex;
    if (first == null || second == null) return;
    isOpen[first] = false;
    isOpen[second] = false;
    firstPickedIndex = null;
    secondPickedIndex = null;
  }

  /// 開局翻開全部牌讓玩家記位置，倒數結束畫面呼叫 [endPreview] 蓋回去。不會用掉偷看的機會。
  void startPreview() => isPreviewing = true;

  void endPreview() => isPreviewing = false;

  /// 開始偷看：先把翻錯等待中的牌蓋回去，再讓畫面顯示全部牌面。
  bool startPeek() {
    if (!canPeek) return false;
    hideMismatched();
    hintUsed = true;
    isPeeking = true;
    return true;
  }

  void endPeek() => isPeeking = false;

  /// 畫面要不要顯示這張牌的正面。
  bool isFaceUp(int index) => isPeeking || isPreviewing || isOpen[index];

  /// 時間到之後看廣告，多給 15 秒繼續。
  bool revive() {
    if (!canRevive) return false;
    revived = true;
    isEnded = false;
    timeLeft = reviveSeconds;
    hideMismatched();
    return true;
  }

  /// 每秒呼叫一次。時間到回傳 true。
  bool tick() {
    if (isEnded || isPreviewing) return false;
    timeLeft = max(0, timeLeft - 1);
    if (timeLeft == 0) {
      isEnded = true;
      return true;
    }
    return false;
  }
}

enum PickResult { ignored, firstPicked, matched, mismatched, finished }
