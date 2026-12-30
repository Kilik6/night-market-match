import 'dart:math';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:shared_preferences/shared_preferences.dart';

import 'economy.dart';

import '../game/achievements.dart';
import '../game/season.dart';
import '../game/season_names.dart';
import '../game/card_skins.dart';
import '../game/cooking.dart';
import '../game/cutlet_flavor.dart';
import '../game/daily_challenge.dart';
import '../game/game_booth.dart';
import '../game/goldfish_game.dart';
import '../game/collections.dart';
import '../game/balloon_shop.dart';
import '../game/pinball_shop.dart';
import '../game/ring_shop.dart';
import '../game/fish_shop.dart';
import '../game/items.dart';
import '../game/night_market_data.dart';
import '../game/rival.dart';
import '../game/stall.dart';
import '../game/stall_decor.dart';
import '../game/stall_unlock.dart';
import '../game/stall_event.dart';
import '../game/wheel.dart';
import 'purchase_service.dart';

/// 存在手機裡的遊戲進度與設定。key 名稱上架後不要改，否則玩家的存檔會讀不到。
class ProgressStore {
  ProgressStore._(this._prefs, this._clock);

  /// [clock] 讓測試可以指定「今天」。
  static Future<ProgressStore> load({DateTime Function()? clock}) async {
    final store = ProgressStore._(await SharedPreferences.getInstance(), clock ?? DateTime.now);
    await store._initTutorial();
    await store._initStallUnlocks();
    return store;
  }

  static const _coinsKey = 'coins';
  static const _unlockedKey = 'unlocked';
  static const _clearsKey = 'clears';
  static const _adsRemovedKey = 'ads_removed';
  static const _mutedKey = 'muted';
  static const _musicOnKey = 'music_on';
  static const _hapticsOnKey = 'haptics_on';
  static const _musicVolumeKey = 'music_volume';
  static const _monthCardEndKey = 'month_card_end';
  static const _starterPackKey = 'starter_pack';
  static const _reminderOnKey = 'reminder_on';
  static const _reminderAskedKey = 'reminder_asked';
  static const _monthCardClaimedKey = 'month_card_claimed';
  static const _adFreeClaimedKey = 'ad_free_bonus_claimed';
  static const _starterOfferShownKey = 'starter_offer_shown';
  static const _sfxVolumeKey = 'sfx_volume';
  static const _ownedSkinsKey = 'owned_skins';
  static const _equippedSkinKey = 'equipped_skin';
  static const _bestComboKey = 'stat_best_combo';
  static const _perfectRunsKey = 'stat_perfect_runs';
  static const _foodsKey = 'foods';
  static const _achievementsKey = 'ach_claimed';
  static const _dailyDateKey = 'daily_date';
  static const _dailyClaimedKey = 'daily_claimed';
  static const _checkInDateKey = 'checkin_last';
  static const _checkInStreakKey = 'checkin_streak';
  static const _endlessBestKey = 'endless_best_score';
  static const _endlessBestMatchesKey = 'stat_endless_best_matches';
  static const _endlessRoundsKey = 'stat_endless_rounds';
  static const _levelGamesKey = 'stat_level_games';
  static const _challengeStreakKey = 'daily_challenge_streak';
  static const _challengeLastKey = 'daily_challenge_last';
  static const _challengeBestStreakKey = 'stat_challenge_best_streak';
  static String _starsKey(int level) => 'stars_$level';
  static String _itemKey(ItemType type) => 'item_${type.name}';
  static String _gearKey(GearType type) => 'gear_${type.name}';
  static String _dailyProgressKey(String id) => 'daily_p_$id';

  /// 重置進度時要清掉的 key 前綴。
  static const _tutorialDoneKey = 'tutorial_done';
  static const _tutorialBegunKey = 'tutorial_begun';
  static const _homeTourKey = 'tutorial_home_tour';
  static const _streetIntroKey = 'street_intro_seen';
  static const _resetPrefixes = [
    'stars_',
    'best_score_',
    'item_',
    'gear_',
    'stat_',
    'daily_',
    'checkin_',
    'stall_',
    'fish_'
  ];

  final SharedPreferences _prefs;
  final DateTime Function() _clock;

  int get coins => _prefs.getInt(_coinsKey) ?? 0;
  int get unlocked => _prefs.getInt(_unlockedKey) ?? 1;
  int get clears => _prefs.getInt(_clearsKey) ?? 0;

  /// 買了「永久移除廣告」：不再播插頁廣告（獎勵廣告保留，玩家可以自己選擇看）。
  bool get adsRemoved => _prefs.getBool(_adsRemovedKey) ?? false;
  Future<void> setAdsRemoved(bool value) => _prefs.setBool(_adsRemovedKey, value);

  /// 音效靜音。
  bool get muted => _prefs.getBool(_mutedKey) ?? false;
  Future<void> setMuted(bool value) => _prefs.setBool(_mutedKey, value);

  /// 背景音樂開關，預設開。
  bool get musicOn => _prefs.getBool(_musicOnKey) ?? true;
  Future<void> setMusicOn(bool value) => _prefs.setBool(_musicOnKey, value);

  /// 配對成功的震動開關，預設開。重置進度不會清掉。
  bool get hapticsOn => _prefs.getBool(_hapticsOnKey) ?? true;
  Future<void> setHapticsOn(bool value) => _prefs.setBool(_hapticsOnKey, value);

  /// 設定頁的音量滑桿（0～1）。沒存過時用預設值。重置進度不會清掉。
  double musicVolume(double fallback) => _prefs.getDouble(_musicVolumeKey) ?? fallback;
  Future<void> setMusicVolume(double value) => _prefs.setDouble(_musicVolumeKey, value);
  double sfxVolume(double fallback) => _prefs.getDouble(_sfxVolumeKey) ?? fallback;
  Future<void> setSfxVolume(double value) => _prefs.setDouble(_sfxVolumeKey, value);

  /// 每日提醒（晚上 8 點的通知）開關，預設關；玩家同意後才打開。重置進度不會清掉。
  bool get reminderOn => _prefs.getBool(_reminderOnKey) ?? false;
  Future<void> setReminderOn(bool value) => _prefs.setBool(_reminderOnKey, value);

  /// 開過或關過每日提醒（含預設開啟）。玩家關掉後就不再自動打開。
  bool get reminderDecided => _prefs.containsKey(_reminderOnKey);

  /// 玩過幾局（翻牌關卡、大胃王、撈金魚），第一局玩完才問要不要提醒。
  int get gamesPlayed => levelGames + endlessRounds + fishRounds;

  /// 已經問過要不要每日提醒了（只在第一次簽到後問一次）。
  bool get reminderAsked => _prefs.getBool(_reminderAskedKey) ?? false;
  Future<void> setReminderAsked() => _prefs.setBool(_reminderAskedKey, true);

  static const _reviewFirstSeenKey = 'review_first_seen';
  static const _reviewAskedVersionKey = 'review_asked_version';

  /// 第一次開到有評分提示的版本的時間（評分提示要等裝了幾天後才問）。重置進度不會清掉。
  DateTime get reviewFirstSeen {
    final s = _prefs.getString(_reviewFirstSeenKey);
    final parsed = s == null ? null : DateTime.tryParse(s);
    if (parsed != null) return parsed;
    final now = _clock();
    _prefs.setString(_reviewFirstSeenKey, now.toIso8601String());
    return now;
  }

  /// 上次跳出評分提示時的 App 版本（每個版本最多問一次）。
  String? get reviewAskedVersion => _prefs.getString(_reviewAskedVersionKey);
  Future<void> setReviewAskedVersion(String version) => _prefs.setString(_reviewAskedVersionKey, version);

  DateTime get now => _clock();

  /// 加金幣（[source] 記到經濟統計，[ad] 是看廣告多拿的）。扣金幣請用 [_spendCoins]。
  /// 玩出來的金幣另外加上卡背加成（[skinBonus]），回傳加成多給了幾枚。
  Future<int> addCoins(int amount, {CoinSource? source, bool ad = false}) async {
    final bonus = source == null ? 0 : skinBonus(source, amount);
    final total = amount + bonus;
    // 記憶體裡的數字要在第一個 await 之前就改好，連點兩次才不會都用舊的金額算
    final writes = [
      _keepEarnedBaseline(),
      _prefs.setInt(_coinsKey, coins + total),
      if (source != null && total > 0 && !_boughtSources.contains(source))
        _prefs.setInt(_coinsEarnedKey, coinsEarned + total),
    ];
    if (source != null) Economy.earn(source, total, ad: ad);
    await Future.wait(writes);
    return bonus;
  }

  /// 哪些金幣收入算「玩出來的」、對應哪種卡背加成；其他（簽到、任務、轉盤、儲值…）沒有加成。
  static SkinPerk? _perkFor(CoinSource source) => switch (source) {
        CoinSource.tour => SkinPerk.tour,
        CoinSource.endless => SkinPerk.endless,
        CoinSource.dailyChallenge => SkinPerk.daily,
        CoinSource.goldfish => SkinPerk.goldfish,
        CoinSource.stall => SkinPerk.stall,
        CoinSource.stallOrder => SkinPerk.stallOrder,
        CoinSource.pinball => SkinPerk.pinball,
        _ => null,
      };

  /// 收藏加成：擁有越多款卡背，玩出來的金幣越多。
  int get skinCollectionPercent => SkinBonusRules.collection(ownedSkins.length);

  /// [source] 這種金幣現在的卡背加成 %：裝備中的卡背效果加上收藏加成。
  int skinBonusPercent(CoinSource source) {
    // 射氣球：看裝備中的飛鏢造型（卡背不加射氣球）
    if (source == CoinSource.balloons) return dartSkinById(equippedDartSkin).perkPercent;
    // 套圈圈：看裝備中的圈圈造型（卡背不加套圈圈）
    if (source == CoinSource.rings) return ringSkinById(equippedRingSkin).perkPercent;
    final perk = _perkFor(source);
    if (perk == null) return 0;
    // 撈金魚：卡背加成再加上裝備中的網框
    final net = source == CoinSource.goldfish ? netSkinById(equippedNetSkin).perkPercent : 0;
    // 彈珠台：卡背加成再加上裝備中的彈珠造型
    final marble = source == CoinSource.pinball ? marbleSkinById(equippedMarbleSkin).perkPercent : 0;
    return skinById(equippedSkin).perkFor(perk) + skinCollectionPercent + net + marble;
  }

  /// 撈金魚拿到 [amount] 枚時，[skinBonus] 裡屬於網框的那部分（結算分開顯示）。
  /// 彈珠台拿到 [amount] 枚金幣時，彈珠造型那一份多給幾枚（結算分開顯示用）。
  int marbleSkinBonus(int amount) => amount <= 0 ? 0 : amount * marbleSkinById(equippedMarbleSkin).perkPercent ~/ 100;

  int netSkinBonus(int amount) => amount <= 0 ? 0 : amount * netSkinById(equippedNetSkin).perkPercent ~/ 100;

  /// 拿到 [amount] 枚 [source] 金幣時，卡背加成多給幾枚（無條件捨去）。
  int skinBonus(CoinSource source, int amount) => amount <= 0 ? 0 : amount * skinBonusPercent(source) ~/ 100;

  /// 有還沒擁有、金幣又買得起的卡背（商店亮紅點）。
  bool get skinAffordable {
    final owned = ownedSkins;
    return cardSkins.any((s) => s.buyable && skinStallReady(s) && !owned.contains(s.id) && s.price <= coins);
  }

  /// 還沒有任何卡背加成（只有預設的紅燈籠），金幣又夠買一款：過關結算提醒可以去買。
  bool get skinTipDue => ownedSkins.length <= 1 && skinAffordable;

  /// 卡背加成的公告看過了沒（更新後跳一次）。
  bool get skinIntroShown => _prefs.getBool(_skinIntroShownKey) ?? false;
  static const _skinIntroShownKey = 'skin_intro_shown';
  Future<void> markSkinIntroShown() => _prefs.setBool(_skinIntroShownKey, true);

  /// 累計賺過的金幣（不含儲值買的），圖鑑的金幣收藏用。
  /// 更新前就在玩的人沒有紀錄：第一次加減金幣前，先用當時持有的金幣當起點。
  int get coinsEarned => _prefs.getInt(_coinsEarnedKey) ?? coins;
  static const _coinsEarnedKey = 'stat_coins_earned';
  static const _boughtSources = {
    CoinSource.coinPack,
    CoinSource.starterPack,
    CoinSource.monthCard,
    CoinSource.adFreeBonus
  };

  Future<void> _keepEarnedBaseline() async {
    if (!_prefs.containsKey(_coinsEarnedKey)) await _prefs.setInt(_coinsEarnedKey, coins);
  }

  Future<void> _spendCoins(int amount, String item) async {
    // 跟 [addCoins] 一樣，第一個 await 之前就扣好
    final writes = [_keepEarnedBaseline(), _prefs.setInt(_coinsKey, coins - amount)];
    Economy.spend(item, amount);
    await Future.wait(writes);
  }

  /// 開遊戲時記下目前的經濟狀況。
  void logEconomySnapshot() => Economy.snapshot(
        coins: coins,
        stallOpened: stallOpened,
        stallLevel: stallLevel,
        stallDishes: stallFlavors.length,
        // 上次結算後還在賣：送現在實際剩的份數
        stallStock: stallOpened ? _stockAt(_clock()) : 0,
        stallStockMax: stallStats.maxStock,
        tourCleared: levelsCleared,
        gearLevels: GearType.values.fold(0, (sum, g) => sum + gearLevel(g)),
        skins: ownedSkins.length,
      );

  Future<void> unlockUpTo(int count) async {
    if (count > unlocked) await _prefs.setInt(_unlockedKey, count);
  }

  /// 走透透累計玩完的局數（過關或時間到放棄都算，續命不算），決定插頁廣告的頻率。
  int get levelGames => _prefs.getInt(_levelGamesKey) ?? 0;

  /// 走透透玩完一局，局數加一，回傳新的局數。
  Future<int> addLevelGame() async {
    final next = levelGames + 1;
    await _prefs.setInt(_levelGamesKey, next);
    return next;
  }

  /// 累計過關次數加一，回傳新的次數。
  Future<int> addClear() async {
    final next = clears + 1;
    await _prefs.setInt(_clearsKey, next);
    return next;
  }

  // ---------- 星數 ----------

  /// 每一攤的最佳星數（0 表示還沒過關）。
  int bestStars(int level) => _prefs.getInt(_starsKey(level)) ?? 0;

  /// 記錄星數，只有比之前好才更新。回傳是否刷新紀錄。
  Future<bool> recordStars(int level, int stars) async {
    if (stars <= bestStars(level)) return false;
    await _prefs.setInt(_starsKey(level), stars);
    return true;
  }

  int get totalStars => List.generate(levels.length, bestStars).reduce((a, b) => a + b);
  int get levelsCleared => List.generate(levels.length, bestStars).where((s) => s > 0).length;

  // ---------- 卡背 ----------

  Set<String> get ownedSkins => {defaultSkinId, ...?_prefs.getStringList(_ownedSkinsKey)};
  String get equippedSkin {
    final id = _prefs.getString(_equippedSkinKey) ?? defaultSkinId;
    return ownedSkins.contains(id) ? id : defaultSkinId;
  }

  Future<void> _grantSkin(String id) =>
      _prefs.setStringList(_ownedSkinsKey, {...ownedSkins, id}.where((s) => s != defaultSkinId).toList());

  /// 卡背要求的攤車等級到了沒（沒要求的一律 true）。
  bool skinStallReady(CardSkin skin) => skin.stallLevel == null || stallLevel >= skin.stallLevel!;

  /// 用金幣買卡背。金幣不夠、已經擁有、攤車等級不夠或只能靠成就、禮包取得就回傳 false。
  Future<bool> buySkin(CardSkin skin) async {
    if (!skin.buyable || !skinStallReady(skin) || ownedSkins.contains(skin.id) || coins < skin.price) return false;
    await _spendCoins(skin.price, 'skin_${skin.id}');
    await _grantSkin(skin.id);
    return true;
  }

  Future<void> equipSkin(String id) async {
    if (ownedSkins.contains(id)) await _prefs.setString(_equippedSkinKey, id);
  }

  // ---------- 道具 ----------

  int itemCount(ItemType type) => _prefs.getInt(_itemKey(type)) ?? 0;

  Future<void> addItem(ItemType type, [int amount = 1]) => _prefs.setInt(_itemKey(type), itemCount(type) + amount);

  Future<bool> buyItem(ItemType type) async {
    if (coins < type.price) return false;
    await _spendCoins(type.price, 'item_${type.name}');
    await addItem(type);
    return true;
  }

  /// 用掉一個道具，並計入每日任務。
  Future<bool> consumeItem(ItemType type) async {
    if (itemCount(type) <= 0) return false;
    await addItem(type, -1);
    _bumpDaily('item');
    return true;
  }

  // ---------- 裝備 ----------

  int gearLevel(GearType type) => _prefs.getInt(_gearKey(type)) ?? 0;

  /// 下一級的費用，已滿級回傳 null。
  int? upgradeCost(GearType type) {
    final level = gearLevel(type);
    return level >= type.maxLevel ? null : type.costs[level];
  }

  Future<bool> upgradeGear(GearType type) async {
    final cost = upgradeCost(type);
    if (cost == null || coins < cost) return false;
    await _spendCoins(cost, 'gear_${type.name}_${gearLevel(type) + 1}');
    await _prefs.setInt(_gearKey(type), gearLevel(type) + 1);
    return true;
  }

  // ---------- 遊戲紀錄（圖鑑、成就、每日任務的來源） ----------

  int get bestCombo => _prefs.getInt(_bestComboKey) ?? 0;
  int get perfectRuns => _prefs.getInt(_perfectRunsKey) ?? 0;

  /// 已收錄的小吃代號（[Food.id]）。1.0.2 以前存的是中文名稱，讀的時候順便換成代號。
  Set<String> get discoveredFoods =>
      (_prefs.getStringList(_foodsKey) ?? const []).map((s) => _legacyFoodIds[s] ?? s).toSet();

  /// 1.0.2 以前圖鑑存的是小吃的中文名稱，對照到現在的代號。不要刪，舊玩家的存檔還會用到。
  static const _legacyFoodIds = {
    '雞排': 'chicken_cutlet',
    '珍珠奶茶': 'bubble_tea',
    '蚵仔煎': 'oyster_omelette',
    '烤魷魚': 'grilled_squid',
    '小籠包': 'xiaolongbao',
    '牛肉麵': 'beef_noodles',
    '糖葫蘆': 'tanghulu',
    '烤玉米': 'grilled_corn',
    '芒果冰': 'mango_ice',
    '大腸包小腸': 'sausage_bun',
    '地瓜球': 'sweet_potato_balls',
    '茶葉蛋': 'tea_egg',
    '黑輪': 'heilun',
    '炸蝦': 'fried_shrimp',
    '霜淇淋': 'soft_serve',
    '烤肉串': 'meat_skewer',
    '雞蛋糕': 'egg_cake',
    '布丁': 'pudding',
    '木瓜牛奶': 'papaya_milk',
    '飯糰': 'rice_roll',
  };

  static const _foodMilestonesKey = 'stat_food_milestones';

  /// 已經領過的圖鑑里程碑（[FoodMilestone.count]）。
  Set<int> get claimedFoodMilestones =>
      (_prefs.getStringList(_foodMilestonesKey) ?? const []).map(int.parse).toSet();

  /// 收集到了、還沒領的圖鑑里程碑。
  bool foodMilestoneClaimable(FoodMilestone m) =>
      discoveredFoods.length >= m.count && !claimedFoodMilestones.contains(m.count);

  /// 圖鑑有獎勵可以領（首頁「圖鑑」和圖鑑裡的紅點）。
  bool get hasClaimableFoodMilestone => foodMilestones.any(foodMilestoneClaimable);

  /// 領圖鑑里程碑的獎勵；還沒收集到或領過了回傳 false。
  Future<bool> claimFoodMilestone(FoodMilestone m) async {
    if (!foodMilestoneClaimable(m)) return false;
    await _prefs.setStringList(_foodMilestonesKey, [...claimedFoodMilestones.map((c) => '$c'), '${m.count}']);
    await addCoins(m.coins, source: CoinSource.achievement);
    if (m.item != null) await addItem(m.item!);
    return true;
  }

  /// 每配對成功一組就呼叫；走透透沒有連擊，不用傳 [combo]。回傳這次是否收錄了新的小吃。
  Future<bool> recordMatch(Food food, [int combo = 1]) async {
    final found = discoveredFoods;
    final isNew = found.add(food.id);
    if (isNew) await _prefs.setStringList(_foodsKey, found.toList());
    if (combo > bestCombo) await _prefs.setInt(_bestComboKey, combo);
    _bumpDaily('match');
    _bumpDaily('match100');
    if (combo >= 5) _bumpDaily('combo5');
    return isNew;
  }

  /// 過關時呼叫（在 [addClear] 之外，記錄這一局的表現）。
  Future<void> recordWin({required int stars, required int mistakes}) async {
    _bumpDaily('clear');
    if (stars >= 3) _bumpDaily('stars3');
    if (mistakes == 0) {
      await _prefs.setInt(_perfectRunsKey, perfectRuns + 1);
      _bumpDaily('perfect');
    }
  }

  // ---------- 夜市大胃王（無盡模式） ----------

  int get endlessBest => _prefs.getInt(_endlessBestKey) ?? 0;
  int get endlessBestMatches => _prefs.getInt(_endlessBestMatchesKey) ?? 0;
  int get endlessRounds => _prefs.getInt(_endlessRoundsKey) ?? 0;

  /// 時間到時呼叫（續命後再次時間到也要呼叫）。記錄單輪最高分和最多組數，回傳是否刷新最高分。
  Future<bool> recordEndlessScore(int score, {int matches = 0}) async {
    await _recordSeasonScore(score);
    // 喝酸梅湯後會再呼叫一次，所以這個任務只記一次
    if (score >= 10000 && dailyProgress('endless_score') == 0) _bumpDaily('endless_score');
    if (matches > endlessBestMatches) await _prefs.setInt(_endlessBestMatchesKey, matches);
    if (score <= endlessBest) return false;
    await _prefs.setInt(_endlessBestKey, score);
    return true;
  }

  // ---------- 大胃王賽季 ----------

  static const _seasonIntroKey = 'season_intro_seen';
  static String _seasonBestKey(String id) => 'season_best_$id';
  static String _seasonClaimedKey(String id) => 'season_claimed_$id';

  /// 現在是哪一季（台灣時間），這個月沒有賽季是 null。
  ScoreSeason? get season => ScoreSeason.at(_clock());

  /// 最近結束的一季（夜市街的冠軍攤位擺這一季的第 1 名）。
  ScoreSeason? get lastSeason => ScoreSeason.lastEnded(_clock());

  /// [s] 這一季的大胃王單局最高分。
  int seasonBest(ScoreSeason s) => _prefs.getInt(_seasonBestKey(s.id)) ?? 0;

  /// [s] 這一季已經領過的門檻獎勵。
  Set<SeasonTier> seasonClaimed(ScoreSeason s) {
    final names = _prefs.getStringList(_seasonClaimedKey(s.id)) ?? const [];
    return {
      for (final t in SeasonTier.values)
        if (names.contains(t.name)) t
    };
  }

  /// [s] 這一季下一個還沒達到的門檻，全部達到是 null。
  SeasonTier? nextSeasonTier(ScoreSeason s) => s.tiers.where((t) => t.score > seasonBest(s)).firstOrNull;

  /// 記本季最高分，新達到的門檻馬上發獎（先記成領過再發，不會重複發）。
  Future<void> _recordSeasonScore(int score) async {
    final s = season;
    if (s == null) return;
    if (score > seasonBest(s)) await _prefs.setInt(_seasonBestKey(s.id), score);
    final claimed = seasonClaimed(s);
    final reached = [
      for (final t in s.tiers)
        if (seasonBest(s) >= t.score && !claimed.contains(t)) t
    ];
    if (reached.isEmpty) return;
    await _prefs.setStringList(_seasonClaimedKey(s.id), [for (final t in {...claimed, ...reached}) t.name]);
    for (final t in reached) {
      switch (t) {
        case SeasonTier.tickets:
          await _prefs.setInt(_playTicketsKey, boughtPlayTickets + SeasonTier.ticketCount);
        case SeasonTier.items:
          for (final item in SeasonTier.rewardItems) {
            await addItem(item, SeasonTier.itemCount);
          }
        case SeasonTier.decor:
          final owned = ownedDecor;
          if (s.decor case final decor? when !owned.contains(decor)) {
            await _prefs.setStringList(_stallDecorKey, [for (final d in owned) d.name, decor.name]);
          }
        case SeasonTier.skin:
          if (s.skinId case final skinId?) await _grantSkin(skinId);
      }
      Economy.event('season_reward', {'season': s.id, 'tier': t.name, 'score': score});
    }
  }

  /// 這一季的開季公告還沒看過（每季跳一次）。
  bool get seasonIntroPending => season != null && _prefs.getString(_seasonIntroKey) != season!.id;

  Future<void> markSeasonIntroSeen() async {
    final s = season;
    if (s != null) await _prefs.setString(_seasonIntroKey, s.id);
  }

  static const _seasonNamePublicKey = 'season_name_public';
  static const _seasonHiddenKey = 'season_hidden';
  static String _seasonSentKey(String id) => 'season_sent_$id';

  /// 攤位名稱可以出現在賽季排行榜上（設定頁的開關，預設開）。
  bool get seasonNamePublic => _prefs.getBool(_seasonNamePublicKey) ?? true;

  Future<void> setSeasonNamePublic(bool value) => _prefs.setBool(_seasonNamePublicKey, value);

  /// 送到排行榜的名字：沒取名、不公開或名字不能公開時是 null（榜上顯示替代名稱）。
  String? get seasonBoardName {
    final name = stallName;
    return seasonNamePublic && name != null && nameAllowed(name) ? name : null;
  }

  /// 這一季要送到排行榜的內容（最高分和名字），和上次送成功的不一樣才要再送。
  String seasonSendSignature(ScoreSeason s) => '${seasonBest(s)}|${seasonBoardName ?? ''}';

  /// 上次送成功的 [seasonSendSignature]。
  String? seasonSent(ScoreSeason s) => _prefs.getString(_seasonSentKey(s.id));

  Future<void> markSeasonSent(ScoreSeason s, String signature) => _prefs.setString(_seasonSentKey(s.id), signature);

  static const _stallSentKey = 'stall_showcase_sent';

  /// 要不要把攤位外觀送上去：這一季或上一季打過大胃王的人才送（只有可能當上冠軍的人需要）。
  bool get stallShowcaseWanted =>
      stallOpened && [season, lastSeason].any((s) => s != null && seasonBest(s) > 0);

  /// 攤位現在的外觀（等級和三個位置的裝潢），和上次送成功的不一樣才要再送。
  String get stallShowcaseSignature => [
        stallLevel,
        for (final slot in DecorSlot.values) decorOn(slot)?.name ?? '',
      ].join('|');

  /// 上次送成功的 [stallShowcaseSignature]。
  String? get stallShowcaseSent => _prefs.getString(_stallSentKey);

  Future<void> markStallShowcaseSent(String signature) => _prefs.setString(_stallSentKey, signature);

  /// 玩家選了「不要再顯示這個人的名稱」的玩家 ID（只對自己有效）。
  Set<String> get seasonHidden => {...?_prefs.getStringList(_seasonHiddenKey)};

  Future<void> hideSeasonName(String uid) => _prefs.setStringList(_seasonHiddenKey, [...seasonHidden, uid]);

  /// 每一輪只呼叫一次，累積玩了幾輪。
  Future<void> recordEndlessRound() async {
    _bumpDaily('endless_round');
    await _prefs.setInt(_endlessRoundsKey, endlessRounds + 1);
  }

  /// 把桌上全部吃光（大胃王、每日挑戰）。
  void recordAllClear() => _bumpDaily('all_clear');

  /// 進入大胃王時間（大胃王、每日挑戰）。
  void recordFever() => _bumpDaily('fever');

  // ---------- 撈金魚 ----------

  /// 一局最多撈到幾隻。
  int get fishBest => _prefs.getInt('fish_best') ?? 0;
  int get fishRounds => _prefs.getInt('fish_rounds') ?? 0;

  /// 撈完一局，回傳是否破紀錄。
  /// 撈金魚的道具數量。
  int fishItemCount(FishItem item) => _prefs.getInt('fish_item_${item.name}') ?? 0;

  Future<void> addFishItem(FishItem item, [int amount = 1]) =>
      _prefs.setInt('fish_item_${item.name}', fishItemCount(item) + amount);

  Future<bool> buyFishItem(FishItem item) async {
    if (coins < item.price) return false;
    await _spendCoins(item.price, 'fish_item_${item.name}');
    await addFishItem(item);
    return true;
  }

  /// 用掉一個撈金魚道具，並計入每日任務的「使用道具」。
  Future<bool> consumeFishItem(FishItem item) async {
    if (fishItemCount(item) <= 0) return false;
    await addFishItem(item, -1);
    _bumpDaily('item');
    return true;
  }

  // ---------- 撈金魚攤：裝備、網框 ----------

  int fishGearLevel(FishGear gear) => _prefs.getInt('fish_gear_${gear.name}') ?? 0;

  /// 所有撈金魚裝備的等級（給 [GoldfishGame]）。
  Map<FishGear, int> get fishGear => {for (final g in FishGear.values) g: fishGearLevel(g)};

  /// 下一級的費用，已滿級回傳 null。
  int? fishGearCost(FishGear gear) {
    final level = fishGearLevel(gear);
    return level >= gear.maxLevel ? null : gear.costs[level];
  }

  Future<bool> upgradeFishGear(FishGear gear) async {
    final cost = fishGearCost(gear);
    if (cost == null || coins < cost) return false;
    await _spendCoins(cost, 'fish_gear_${gear.name}_${fishGearLevel(gear) + 1}');
    await _prefs.setInt('fish_gear_${gear.name}', fishGearLevel(gear) + 1);
    return true;
  }

  Set<String> get ownedNetSkins => {defaultNetSkinId, ...?_prefs.getStringList('net_skins_owned')};

  String get equippedNetSkin {
    final id = _prefs.getString('net_skin') ?? defaultNetSkinId;
    return ownedNetSkins.contains(id) ? id : defaultNetSkinId;
  }

  /// 買網框，買了直接裝上。
  Future<bool> buyNetSkin(NetSkin skin) async {
    if (ownedNetSkins.contains(skin.id) || coins < skin.price) return false;
    await _spendCoins(skin.price, 'net_skin_${skin.id}');
    await _prefs.setStringList(
        'net_skins_owned', {...ownedNetSkins, skin.id}.where((s) => s != defaultNetSkinId).toList());
    await equipNetSkin(skin.id);
    return true;
  }

  Future<void> equipNetSkin(String id) async {
    if (ownedNetSkins.contains(id)) await _prefs.setString('net_skin', id);
  }

  // ---------- 射氣球攤：道具、裝備、飛鏢造型 ----------

  int balloonItemCount(BalloonItem item) => _prefs.getInt('balloon_item_${item.name}') ?? 0;

  Future<void> addBalloonItem(BalloonItem item, [int amount = 1]) =>
      _prefs.setInt('balloon_item_${item.name}', balloonItemCount(item) + amount);

  Future<bool> buyBalloonItem(BalloonItem item) async {
    if (coins < item.price) return false;
    await _spendCoins(item.price, 'balloon_item_${item.name}');
    await addBalloonItem(item);
    return true;
  }

  /// 用掉一個射氣球道具，並計入每日任務的「使用道具」。
  Future<bool> consumeBalloonItem(BalloonItem item) async {
    if (balloonItemCount(item) <= 0) return false;
    await addBalloonItem(item, -1);
    _bumpDaily('item');
    return true;
  }

  int balloonGearLevel(BalloonGear gear) => _prefs.getInt('balloon_gear_${gear.name}') ?? 0;

  /// 下一級的費用，已滿級回傳 null。
  int? balloonGearCost(BalloonGear gear) {
    final level = balloonGearLevel(gear);
    return level >= gear.maxLevel ? null : gear.costs[level];
  }

  Future<bool> upgradeBalloonGear(BalloonGear gear) async {
    final cost = balloonGearCost(gear);
    if (cost == null || coins < cost) return false;
    await _spendCoins(cost, 'balloon_gear_${gear.name}_${balloonGearLevel(gear) + 1}');
    await _prefs.setInt('balloon_gear_${gear.name}', balloonGearLevel(gear) + 1);
    return true;
  }

  Set<String> get ownedDartSkins => {defaultDartSkinId, ...?_prefs.getStringList('dart_skins_owned')};

  String get equippedDartSkin {
    final id = _prefs.getString('dart_skin') ?? defaultDartSkinId;
    return ownedDartSkins.contains(id) ? id : defaultDartSkinId;
  }

  /// 買飛鏢造型，買了直接裝上。
  Future<bool> buyDartSkin(DartSkin skin) async {
    if (ownedDartSkins.contains(skin.id) || coins < skin.price) return false;
    await _spendCoins(skin.price, 'dart_skin_${skin.id}');
    await _prefs.setStringList(
        'dart_skins_owned', {...ownedDartSkins, skin.id}.where((s) => s != defaultDartSkinId).toList());
    await equipDartSkin(skin.id);
    return true;
  }

  Future<void> equipDartSkin(String id) async {
    if (ownedDartSkins.contains(id)) await _prefs.setString('dart_skin', id);
  }

  // ---------- 套圈圈攤、彈珠台攤：道具、裝備、造型（跟射氣球攤一樣，存檔鍵不同） ----------

  int _boothItem(String key) => _prefs.getInt(key) ?? 0;

  Future<bool> _buyBoothItem(String key, int price) async {
    if (coins < price) return false;
    await _spendCoins(price, key);
    await _prefs.setInt(key, _boothItem(key) + 1);
    return true;
  }

  Future<bool> _consumeBoothItem(String key) async {
    if (_boothItem(key) <= 0) return false;
    await _prefs.setInt(key, _boothItem(key) - 1);
    _bumpDaily('item');
    return true;
  }

  int? _boothGearCost(String key, List<int> costs) {
    final level = _prefs.getInt(key) ?? 0;
    return level >= costs.length ? null : costs[level];
  }

  Future<bool> _upgradeBoothGear(String key, List<int> costs) async {
    final cost = _boothGearCost(key, costs);
    if (cost == null || coins < cost) return false;
    final level = _prefs.getInt(key) ?? 0;
    await _spendCoins(cost, '${key}_${level + 1}');
    await _prefs.setInt(key, level + 1);
    return true;
  }

  Set<String> _ownedBoothSkins(String key, String defaultId) => {defaultId, ...?_prefs.getStringList(key)};

  Future<bool> _buyBoothSkin(String ownedKey, String equipKey, String defaultId, String id, int price) async {
    final owned = _ownedBoothSkins(ownedKey, defaultId);
    if (owned.contains(id) || coins < price) return false;
    await _spendCoins(price, '${equipKey}_$id');
    await _prefs.setStringList(ownedKey, {...owned, id}.where((s) => s != defaultId).toList());
    await _prefs.setString(equipKey, id);
    return true;
  }

  int ringItemCount(RingItem item) => _boothItem('ring_item_${item.name}');
  Future<void> addRingItem(RingItem item, [int amount = 1]) =>
      _prefs.setInt('ring_item_${item.name}', ringItemCount(item) + amount);
  Future<bool> buyRingItem(RingItem item) => _buyBoothItem('ring_item_${item.name}', item.price);

  /// 用掉一個套圈圈道具，並計入每日任務的「使用道具」。
  Future<bool> consumeRingItem(RingItem item) => _consumeBoothItem('ring_item_${item.name}');

  int ringGearLevel(RingGear gear) => _prefs.getInt('ring_gear_${gear.name}') ?? 0;

  /// 下一級的費用，已滿級回傳 null。
  int? ringGearCost(RingGear gear) => _boothGearCost('ring_gear_${gear.name}', gear.costs);
  Future<bool> upgradeRingGear(RingGear gear) => _upgradeBoothGear('ring_gear_${gear.name}', gear.costs);

  Set<String> get ownedRingSkins => _ownedBoothSkins('ring_skins_owned', defaultRingSkinId);

  String get equippedRingSkin {
    final id = _prefs.getString('ring_skin') ?? defaultRingSkinId;
    return ownedRingSkins.contains(id) ? id : defaultRingSkinId;
  }

  /// 買圈圈造型，買了直接裝上。
  Future<bool> buyRingSkin(RingSkin skin) =>
      _buyBoothSkin('ring_skins_owned', 'ring_skin', defaultRingSkinId, skin.id, skin.price);

  Future<void> equipRingSkin(String id) async {
    if (ownedRingSkins.contains(id)) await _prefs.setString('ring_skin', id);
  }

  int pinballItemCount(PinballItem item) => _boothItem('pinball_item_${item.name}');
  Future<void> addPinballItem(PinballItem item, [int amount = 1]) =>
      _prefs.setInt('pinball_item_${item.name}', pinballItemCount(item) + amount);
  Future<bool> buyPinballItem(PinballItem item) => _buyBoothItem('pinball_item_${item.name}', item.price);

  /// 用掉一個彈珠台道具，並計入每日任務的「使用道具」。
  Future<bool> consumePinballItem(PinballItem item) => _consumeBoothItem('pinball_item_${item.name}');

  int pinballGearLevel(PinballGear gear) => _prefs.getInt('pinball_gear_${gear.name}') ?? 0;

  /// 下一級的費用，已滿級回傳 null。
  int? pinballGearCost(PinballGear gear) => _boothGearCost('pinball_gear_${gear.name}', gear.costs);
  Future<bool> upgradePinballGear(PinballGear gear) => _upgradeBoothGear('pinball_gear_${gear.name}', gear.costs);

  Set<String> get ownedMarbleSkins => _ownedBoothSkins('marble_skins_owned', defaultMarbleSkinId);

  String get equippedMarbleSkin {
    final id = _prefs.getString('marble_skin') ?? defaultMarbleSkinId;
    return ownedMarbleSkins.contains(id) ? id : defaultMarbleSkinId;
  }

  /// 買彈珠造型，買了直接裝上。
  Future<bool> buyMarbleSkin(MarbleSkin skin) =>
      _buyBoothSkin('marble_skins_owned', 'marble_skin', defaultMarbleSkinId, skin.id, skin.price);

  Future<void> equipMarbleSkin(String id) async {
    if (ownedMarbleSkins.contains(id)) await _prefs.setString('marble_skin', id);
  }

  /// 圖鑑：這種金魚總共撈到幾隻（從有圖鑑的版本開始算）。
  int fishCaught(FishKind kind) => _prefs.getInt('fish_caught_${kind.name}') ?? 0;

  /// 累計撈到幾隻（各種魚加起來），決定撈金魚攤等級。
  int get fishTotalCaught => FishKind.values.fold(0, (sum, k) => sum + fishCaught(k));

  /// 撈金魚攤等級（[FishStallLevels]）。
  int get fishStallLevel => FishStallLevels.levelFor(fishTotalCaught);

  /// 記下這局撈到的魚（圖鑑用）。
  Future<void> recordFishCatch(Iterable<FishKind> kinds) async {
    for (final k in FishKind.values) {
      final n = kinds.where((f) => f == k).length;
      if (n > 0) await _prefs.setInt('fish_caught_${k.name}', fishCaught(k) + n);
    }
  }

  /// 撈金魚單局最高得分（金幣，不含看廣告加倍、不含用道具的局），送到排行榜用。
  int get fishBestScore => _prefs.getInt('fish_best_score') ?? 0;

  /// 記一局撈金魚：[count] 撈到幾條（破紀錄回傳 true）、[score] 這局得分。
  Future<bool> recordFishRound(int count, {int score = 0}) async {
    await _prefs.setInt('fish_rounds', fishRounds + 1);
    if (score > fishBestScore) await _prefs.setInt('fish_best_score', score);
    if (count <= fishBest) return false;
    await _prefs.setInt('fish_best', count);
    return true;
  }

  // ---------- 遊戲攤開幕（[GameBooth]） ----------

  /// 更新前就玩過的老玩家：不用等開幕（只有撈金魚攤有老玩家，其他攤開幕前玩不到）。
  bool boothVeteran(GameBooth booth) => switch (booth) {
        GameBooth.goldfish => fishRounds > 0 || fishBest > 0 || fishBestScore > 0,
        _ => false,
      };

  /// 開幕條件目前做到哪：走透透過了幾攤、撈金魚攤或我的攤位幾級。
  int boothProgress(GameBooth booth) => switch (booth.goal) {
        BoothGoal.tour => levelsCleared,
        BoothGoal.fishStall => fishStallLevel,
        BoothGoal.myStall => stallLevel,
      };

  bool _boothReached(GameBooth booth) => boothProgress(booth) >= booth.level;

  /// 開幕了沒：達成開幕條件，或本來就玩過。
  bool boothOpen(GameBooth booth) => _boothReached(booth) || boothVeteran(booth);

  /// 還差多少開幕（走透透差幾攤、攤位差幾級）。
  int boothLevelsLeft(GameBooth booth) => max(0, booth.level - boothProgress(booth));

  /// 剛開幕、還沒在夜市街播過開幕動畫。
  bool boothOpeningPending(GameBooth booth) =>
      _boothReached(booth) && !boothVeteran(booth) && !(_prefs.getBool('booth_opened_${booth.name}') ?? false);

  Future<void> markBoothOpened(GameBooth booth) => _prefs.setBool('booth_opened_${booth.name}', true);

  /// 開幕送的「第一次免費」還沒用（也當作攤位上的紅點：玩過第一次就消失）。
  bool boothFreePlay(GameBooth booth) =>
      boothOpen(booth) && !boothVeteran(booth) && !(_prefs.getBool('booth_free_${booth.name}') ?? false);

  Future<void> useBoothFreePlay(GameBooth booth) => _prefs.setBool('booth_free_${booth.name}', true);

  /// 射氣球、套圈圈、彈珠台玩過幾局（撈金魚用 [fishRounds]）。
  int boothRounds(GameBooth booth) => _prefs.getInt('booth_rounds_${booth.name}') ?? 0;

  /// 射氣球、套圈圈、彈珠台單局最多拿到幾枚金幣（不含看廣告加倍）。
  int boothBest(GameBooth booth) => _prefs.getInt('booth_best_${booth.name}') ?? 0;

  /// 排行榜用的單局最高金幣：只算沒用道具的局（登入 Game Center 後補送這個）。
  int boothRankedBest(GameBooth booth) => _prefs.getInt('booth_ranked_best_${booth.name}') ?? 0;

  /// 記一局遊戲攤：[coins] 這局拿到的金幣，破紀錄回傳 true。[ranked] 是這局沒用道具、可以上排行榜。
  Future<bool> recordBoothRound(GameBooth booth, int coins, {bool ranked = true}) async {
    await _prefs.setInt('booth_rounds_${booth.name}', boothRounds(booth) + 1);
    if (ranked && coins > boothRankedBest(booth)) await _prefs.setInt('booth_ranked_best_${booth.name}', coins);
    if (coins <= boothBest(booth)) return false;
    await _prefs.setInt('booth_best_${booth.name}', coins);
    return true;
  }

  // ---------- 成就 ----------

  int metricValue(Metric metric) => switch (metric) {
        Metric.clears => clears,
        Metric.bestCombo => bestCombo,
        Metric.perfectRuns => perfectRuns,
        Metric.totalStars => totalStars,
        Metric.foods => discoveredFoods.length,
        Metric.levelsCleared => levelsCleared,
        Metric.endlessBest => endlessBest,
        Metric.endlessBestMatches => endlessBestMatches,
        Metric.endlessRounds => endlessRounds,
        Metric.dailyBestStreak => dailyBestStreak,
        Metric.fishKinds => FishKind.values.where((k) => fishCaught(k) > 0).length,
      };

  bool isAchieved(Achievement a) => metricValue(a.metric) >= a.target;

  Set<String> get _claimedAchievements => (_prefs.getStringList(_achievementsKey) ?? const []).toSet();
  bool isClaimed(Achievement a) => _claimedAchievements.contains(a.id);

  bool get hasClaimableAchievement => achievements.any((a) => isAchieved(a) && !isClaimed(a));

  /// 領取成就獎勵。還沒達成或已經領過回傳 false。
  Future<bool> claimAchievement(Achievement a) async {
    if (!isAchieved(a) || isClaimed(a)) return false;
    await _prefs.setStringList(_achievementsKey, {..._claimedAchievements, a.id}.toList());
    if (a.coins > 0) await addCoins(a.coins, source: CoinSource.achievement);
    if (a.skinId != null) await _grantSkin(a.skinId!);
    return true;
  }

  // ---------- 每日任務與簽到 ----------

  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String get _today => _dateKey(_clock());

  /// 換日時清掉昨天的任務進度。SharedPreferences 會立刻更新記憶體，所以可以不等寫入。
  void _rollDaily() {
    if (_prefs.getString(_dailyDateKey) == _today) return;
    _prefs.setString(_dailyDateKey, _today);
    _prefs.remove(_dailyClaimedKey);
    for (final task in dailyTaskPool) {
      _prefs.remove(_dailyProgressKey(task.id));
    }
  }

  void _bumpDaily(String id) {
    _rollDaily();
    _prefs.setInt(_dailyProgressKey(id), dailyProgress(id) + 1);
  }

  int dailyProgress(String id) {
    _rollDaily();
    return _prefs.getInt(_dailyProgressKey(id)) ?? 0;
  }

  /// 今天的 [dailyTaskCount] 個任務：依日期固定抽選，同一天重開 App 不會變。
  /// 只能在走透透或只能在大胃王完成的任務各最多 [maxTasksPerMode] 個。
  List<DailyTask> get todayTasks {
    final now = _clock();
    final seed = now.year * 10000 + now.month * 100 + now.day;
    final picked = <DailyTask>[];
    for (final task in dailyTaskPool.toList()..shuffle(Random(seed))) {
      if (picked.length == dailyTaskCount) break;
      if (task.mode != TaskMode.any && picked.where((t) => t.mode == task.mode).length >= maxTasksPerMode) continue;
      picked.add(task);
    }
    return picked;
  }

  Set<String> get _claimedDaily {
    _rollDaily();
    return (_prefs.getStringList(_dailyClaimedKey) ?? const []).toSet();
  }

  bool isDailyDone(DailyTask t) => dailyProgress(t.id) >= t.target;
  bool isDailyClaimed(DailyTask t) => _claimedDaily.contains(t.id);

  /// 領每日任務的金幣；[doubled] 是看廣告領雙倍。
  Future<bool> claimDaily(DailyTask t, {bool doubled = false}) async {
    if (!isDailyDone(t) || isDailyClaimed(t)) return false;
    await _prefs.setStringList(_dailyClaimedKey, {..._claimedDaily, t.id}.toList());
    await addCoins(t.coins * (doubled ? 2 : 1), source: CoinSource.mission, ad: doubled);
    return true;
  }

  bool get canCheckIn => _prefs.getString(_checkInDateKey) != _today;

  /// 連續簽到天數（1～7）。
  int get checkInStreak => _prefs.getInt(_checkInStreakKey) ?? 0;

  /// 下一次簽到是連續第幾天。
  int get nextCheckInDay {
    final now = _clock();
    final yesterday = _dateKey(DateTime(now.year, now.month, now.day - 1));
    final last = _prefs.getString(_checkInDateKey);
    if (last == _today) return checkInStreak; // 今天已簽到
    if (last != yesterday) return 1; // 斷掉了，重新開始
    return checkInStreak % checkInRewards.length + 1;
  }

  /// 簽到並領金幣，回傳領到的金幣；今天簽過回傳 0。
  Future<int> checkIn() async {
    if (!canCheckIn) return 0;
    final day = nextCheckInDay;
    final reward = checkInRewards[day - 1];
    await _prefs.setString(_checkInDateKey, _today);
    await _prefs.setInt(_checkInStreakKey, day);
    await addCoins(reward, source: CoinSource.checkIn);
    return reward;
  }

  /// 今天簽到後，可以看廣告再領一次簽到獎勵（每天一次）。
  bool get canDoubleCheckIn => !canCheckIn && todayCount('checkin') == 0;

  /// 看完廣告：再領一次今天的簽到獎勵，回傳領到的金幣。
  Future<int> doubleCheckIn() async {
    if (!canDoubleCheckIn) return 0;
    await bumpToday('checkin');
    final reward = checkInRewards[checkInStreak - 1];
    await addCoins(reward, source: CoinSource.checkIn, ad: true);
    return reward;
  }

  /// 每日任務頁現在有幾項可以領（簽到、免費轉盤、月卡、免廣告加碼、做完的任務、寶箱）。
  int get dailyClaimableCount => [
        canCheckIn,
        wheelFreeAvailable,
        canClaimMonthCard,
        canClaimAdFreeBonus,
        canOpenDailyChest,
        ...todayTasks.map((t) => isDailyDone(t) && !isDailyClaimed(t)),
      ].where((b) => b).length;

  bool get hasClaimableDaily =>
      canCheckIn ||
      canClaimMonthCard ||
      canClaimAdFreeBonus ||
      wheelFreeAvailable ||
      todayTasks.any((t) => isDailyDone(t) && !isDailyClaimed(t)) ||
      canOpenDailyChest;

  /// 今天的任務領了幾個（寶箱的進度）。
  int get dailyTasksClaimed => todayTasks.where(isDailyClaimed).length;

  /// 寶箱今天開過了（跟任務的領取紀錄存在一起，換日自動清掉）。
  bool get dailyChestOpened => _claimedDaily.contains(_chestId);
  static const _chestId = 'chest';

  /// 今天的任務全部領完、寶箱還沒開。
  bool get canOpenDailyChest => !dailyChestOpened && dailyTasksClaimed == todayTasks.length;

  /// 開寶箱：[dailyChestCoins] 金幣（[doubled] 看廣告 ×2）和一個招財貓。不能開回傳 false。
  Future<bool> openDailyChest({bool doubled = false}) async {
    if (!canOpenDailyChest) return false;
    await _prefs.setStringList(_dailyClaimedKey, {..._claimedDaily, _chestId}.toList());
    await addCoins(dailyChestCoins * (doubled ? 2 : 1), source: CoinSource.dailyChest, ad: doubled);
    await addItem(ItemType.luckyCat);
    return true;
  }

  // ---------- 應用程式內購買 ----------

  static const _deliveredPurchasesKey = 'iap_delivered';

  /// 這筆交易已經發放過了（同一筆交易可能因為 App 中途被關掉而重送，不能重複發）。
  bool isPurchaseDelivered(String transactionId) =>
      (_prefs.getStringList(_deliveredPurchasesKey) ?? const []).contains(transactionId);

  /// 記下已經發放的交易，只保留最近 200 筆。重置遊戲進度不會清掉。
  Future<void> markPurchaseDelivered(String transactionId) async {
    final list = [...?_prefs.getStringList(_deliveredPurchasesKey), transactionId];
    await _prefs.setStringList(_deliveredPurchasesKey, list.length > 200 ? list.sublist(list.length - 200) : list);
  }

  // ---------- 新手禮包 ----------

  /// 買過新手禮包了（每個人只能買一次；重置遊戲進度也不會清掉）。
  bool get starterPackBought => _prefs.getBool(_starterPackKey) ?? false;

  /// 付款成功後呼叫：發金幣、每種道具和限定卡背。
  Future<void> grantStarterPack() async {
    await _prefs.setBool(_starterPackKey, true);
    await addCoins(starterPackCoins, source: CoinSource.starterPack);
    for (final type in ItemType.values) {
      await addItem(type, starterPackItemsEach);
    }
    await _grantSkin(starterPackSkinId);
  }

  /// 換手機後恢復購買：只拿回限定卡背和「買過了」的紀錄。
  Future<void> restoreStarterPack() async {
    await _prefs.setBool(_starterPackKey, true);
    await _grantSkin(starterPackSkinId);
  }

  // ---------- 每日挑戰 ----------

  /// 今天的每日挑戰用的亂數種子：同一天每個人都一樣（例如 20261120）。
  int get dailyChallengeSeed {
    final now = _clock();
    return now.year * 10000 + now.month * 100 + now.day;
  }

  /// 今天每日挑戰的最高分（換日歸零）。
  int get dailyChallengeBest => todayCount('challenge_best');

  /// 今天玩過每日挑戰了沒。每日挑戰一天只能玩一次，開始就算玩過（中途離開、關掉 App 都不能重來）。
  bool get dailyChallengePlayed => todayCount('challenge_played') > 0;

  /// 今天的特殊規則。
  DailyRule get dailyRule => dailyRuleFor(_clock());

  /// 目前連續挑戰幾天（今天或昨天有玩才算連續，斷掉是 0）。
  int get dailyStreak {
    final last = _prefs.getString(_challengeLastKey);
    if (last != _today && last != _yesterday) return 0;
    return _prefs.getInt(_challengeStreakKey) ?? 0;
  }

  /// 最長連續挑戰天數（成就用，斷掉也不會變少）。
  int get dailyBestStreak => _prefs.getInt(_challengeBestStreakKey) ?? 0;

  String get _yesterday {
    final now = _clock();
    return _dateKey(DateTime(now.year, now.month, now.day - 1));
  }

  /// 開始今天的每日挑戰：記下今天玩過，連續天數 +1（昨天沒玩就從 1 開始）。
  Future<void> startDailyChallenge() async {
    if (dailyChallengePlayed) return;
    await bumpToday('challenge_played');
    _bumpDaily('challenge');
    final streak = dailyStreak + 1;
    await _prefs.setString(_challengeLastKey, _today);
    await _prefs.setInt(_challengeStreakKey, streak);
    if (streak > dailyBestStreak) await _prefs.setInt(_challengeBestStreakKey, streak);
  }

  /// 記錄每日挑戰的分數，回傳原本今天的最高分。
  Future<int> recordDailyChallenge(int score) async {
    final before = dailyChallengeBest;
    if (score > before) await _prefs.setString('daily_ad_challenge_best', '$_today|$score');
    return before;
  }

  // ---------- 我的攤位 ----------

  static const _stallLevelKey = 'stall_level';
  static const _stallFlavorsKey = 'stall_flavors';

  /// 改成雞排店以前的招牌菜，只用來換算成口味。
  static const _stallMenuKey = 'stall_menu';
  static const _stallStockKey = 'stall_stock';
  static const _stallLastKey = 'stall_last';
  static const _stallPendingKey = 'stall_pending';
  static const _stallPendingMinutesKey = 'stall_pending_minutes';
  static const _stallCarryKey = 'stall_carry';
  static const _stallNameKey = 'stall_name';
  static const _stallNamePendingKey = 'stall_name_pending';

  /// 花真錢買的，所以不用 stall_ 開頭：重設進度時不會被清掉。
  static const _renameTicketsKey = 'rename_tickets';
  static const _playTicketsKey = 'play_tickets';
  static const _stallDecorKey = 'stall_decor';
  static String _stallDecorOnKey(DecorSlot slot) => 'stall_decor_on_${slot.name}';

  /// 攤位名稱最多幾個字（招牌放得下）。
  static const stallNameMaxLength = 8;

  /// 玩家幫攤位取的名字；沒取過是 null（畫面用預設的「我的攤位」）。
  String? get stallName => _prefs.getString(_stallNameKey);

  /// 取名：去掉前後空白、最多 [stallNameMaxLength] 個字；空的就回到預設。
  Future<void> setStallName(String name) async {
    final trimmed = name.trim().characters.take(stallNameMaxLength).toString();
    if (trimmed.isEmpty) {
      await _prefs.remove(_stallNameKey);
    } else {
      await _prefs.setString(_stallNameKey, trimmed);
      await _prefs.remove(_stallNamePendingKey);
    }
  }

  /// 看完夜市街開場白、還沒幫攤位取名：一定要取好才能繼續（取名途中關掉 App，下次進夜市街再問）。
  bool get mustNameStall => stallName == null && (_prefs.getBool(_stallNamePendingKey) ?? false);

  /// 招牌重置券：第一次取名免費，之後每改一次用掉一張。
  /// 有開放內購的版本用真錢買（見 purchase_service.dart）；沒開放的版本（目前的 Android）暫時用這個金幣價格買。
  static const renameTicketCoins = 10000;

  int get renameTickets => _prefs.getInt(_renameTicketsKey) ?? 0;

  Future<void> addRenameTicket() => _prefs.setInt(_renameTicketsKey, renameTickets + 1);

  Future<bool> buyRenameTicketWithCoins() async {
    if (coins < renameTicketCoins) return false;
    await _spendCoins(renameTicketCoins, 'rename_ticket');
    await addRenameTicket();
    return true;
  }

  /// 遊戲券：玩大胃王、撈金魚一局用一張（每日挑戰不用）。
  /// 每天送 [freePlayTicketsPerDay] 張，先用送的；用完可以花 [playTicketCoins] 金幣買，或看廣告換（每天 [adPlayTicketsPerDay] 次）。
  static const playTicketCoins = 50;
  static const freePlayTicketsPerDay = 3;
  static const adPlayTicketsPerDay = 3;

  /// 今天送的還剩幾張。
  int get freePlayTicketsLeft => max(0, freePlayTicketsPerDay - todayCount('ticket_free'));

  /// 買來、看廣告換來的（不會過期）。
  int get boughtPlayTickets => _prefs.getInt(_playTicketsKey) ?? 0;

  int get playTickets => freePlayTicketsLeft + boughtPlayTickets;

  /// 今天還能看廣告換幾張。
  int get adPlayTicketsLeft => max(0, adPlayTicketsPerDay - todayCount('ticket_ad'));

  /// 開一局用掉一張：先用今天送的；沒有券回傳 false。
  Future<bool> usePlayTicket() async {
    if (freePlayTicketsLeft > 0) {
      _lastTicketFree = true;
      await bumpToday('ticket_free');
      return true;
    }
    if (boughtPlayTickets <= 0) return false;
    _lastTicketFree = false;
    await _prefs.setInt(_playTicketsKey, boughtPlayTickets - 1);
    return true;
  }

  /// 最近用掉的那張是不是今天送的；沒有可以退的是 null。
  bool? _lastTicketFree;

  /// 進了遊戲但還沒開始玩就離開：退回剛才用掉的那張，回傳有沒有退。
  Future<bool> refundPlayTicket() async {
    final free = _lastTicketFree;
    if (free == null) return false;
    _lastTicketFree = null;
    if (!free) {
      await _prefs.setInt(_playTicketsKey, boughtPlayTickets + 1);
      return true;
    }
    final used = todayCount('ticket_free');
    if (used <= 0) return false; // 跨過午夜，今天送的本來就是滿的
    await _prefs.setString('daily_ad_ticket_free', '$_today|${used - 1}');
    return true;
  }

  Future<bool> buyPlayTicket() async {
    if (coins < playTicketCoins) return false;
    await _spendCoins(playTicketCoins, 'play_ticket');
    await _prefs.setInt(_playTicketsKey, boughtPlayTickets + 1);
    return true;
  }

  /// 看完廣告換一張；今天換完了回傳 false。
  Future<bool> addPlayTicketByAd() async {
    if (adPlayTicketsLeft <= 0) return false;
    await bumpToday('ticket_ad');
    await _prefs.setInt(_playTicketsKey, boughtPlayTickets + 1);
    return true;
  }

  /// 玩家取名或改名：第一次免費，之後用掉一張招牌重置券。
  /// 空白、跟原本一樣、或沒有券都不改，回傳 false（也不扣券）。
  Future<bool> renameStall(String name) async {
    final trimmed = name.trim().characters.take(stallNameMaxLength).toString().trim();
    if (trimmed.isEmpty || trimmed == stallName) return false;
    if (stallName != null) {
      if (renameTickets <= 0) return false;
      await _prefs.setInt(_renameTicketsKey, renameTickets - 1);
    }
    await setStallName(trimmed);
    return true;
  }

  /// 攤位開張了沒（第一次進「我的攤位」才開始營業）。
  bool get stallOpened => _prefs.containsKey(_stallLastKey);
  int get stallLevel => _prefs.getInt(_stallLevelKey) ?? 1;

  /// 上架的雞排口味；還沒開張是空的。
  /// 改成雞排店以前開張的攤位，原本有幾道招牌菜就換成前幾種口味（原味開始）。
  List<CutletFlavor> get stallFlavors {
    final saved = _prefs.getStringList(_stallFlavorsKey);
    if (saved != null) return saved.map(CutletFlavor.byName).nonNulls.toList();
    if (!stallOpened) return const [];
    final dishes = _prefs.getStringList(_stallMenuKey)?.length ?? 1;
    return CutletFlavor.values.take(dishes.clamp(1, CutletFlavor.values.length)).toList();
  }

  /// 剩幾份食材；還沒存過就是滿的。
  int get stallStock => _prefs.getInt(_stallStockKey) ?? StallStats(level: stallLevel, dishes: 0, stock: 0).maxStock;

  /// 上次領完到現在累積、還沒領的金幣（結算到上次 [settleStall]）。
  int get stallPending => _prefs.getInt(_stallPendingKey) ?? 0;

  /// 累積了幾分鐘（最多 [StallStats.maxHours] 小時）。
  double get stallPendingMinutes => _prefs.getDouble(_stallPendingMinutesKey) ?? 0;

  StallStats get stallStats =>
      StallStats(
          level: stallLevel,
          dishes: stallFlavors.length,
          stock: stallStock,
          heat: _heatAt(_clock()),
          decorBonus: stallDecorBonus);

  static const _stallHeatKey = 'stall_heat';
  static const _stallHeatAtKey = 'stall_heat_at';
  static const _stallMissedKey = 'stall_missed';
  static const _stallStreakKey = 'stall_order_streak';

  /// [at] 那時的人氣：從上次記下的值每小時掉 [StallStats.popularityDecayPerHour]，最低到上限的一半。
  /// 還沒記過（舊存檔、剛開張）就從舊的算法起算。
  double _heatAt(DateTime at) {
    final shape = StallStats(level: stallLevel, dishes: stallFlavors.length, stock: 1, decorBonus: stallDecorBonus);
    final saved = _prefs.getDouble(_stallHeatKey) ?? StallStats.startPopularity(stallLevel, stallFlavors.length);
    final since = _time(_stallHeatAtKey);
    final hours = since == null ? 0.0 : max(0.0, at.difference(since).inSeconds / 3600);
    final decayed = max(saved - StallStats.popularityDecayPerHour * hours, min(saved, shape.popularityFloor.toDouble()));
    return decayed.clamp(0.0, shape.popularityCap.toDouble());
  }

  /// 人氣加減 [delta]（從現在的值算起，不超過上限、不低於 0）。
  Future<void> _addHeat(double delta) async {
    final now = _clock();
    final cap =
        StallStats(level: stallLevel, dishes: stallFlavors.length, stock: 1, decorBonus: stallDecorBonus).popularityCap;
    await _prefs.setDouble(_stallHeatKey, (_heatAt(now) + delta).clamp(0.0, cap.toDouble()));
    await _prefs.setString(_stallHeatAtKey, now.toIso8601String());
  }

  /// 還沒上架的口味。
  List<CutletFlavor> get stallFlavorCandidates {
    final owned = stallFlavors;
    return [
      for (final f in CutletFlavor.values)
        if (!owned.contains(f)) f
    ];
  }

  /// 從上次結算到 [at]（預設現在）的生意，只估算、不寫入。
  StallSales _salesSinceLast([DateTime? at]) {
    final now = at ?? _clock();
    final last = DateTime.tryParse(_prefs.getString(_stallLastKey) ?? '') ?? now;
    final pauseEnd = _time(_stallPauseUntilKey);
    final boostEnd = _time(_stallBoostUntilKey);
    // 這段時間人氣一直在掉，用頭尾的平均算客人
    final heat = (_heatAt(last) + _heatAt(now)) / 2;
    return settleSales(
      stats: StallStats(
          level: stallLevel, dishes: stallFlavors.length, stock: stallStock, heat: heat, decorBonus: stallDecorBonus),
      elapsedMinutes: now.difference(last).inSeconds / 60,
      pendingMinutes: stallPendingMinutes,
      carry: _prefs.getDouble(_stallCarryKey) ?? 0,
      pausedMinutes: overlapMinutes(last, now, _time(_stallPauseFromKey) ?? pauseEnd?.subtract(StallEventRules.legacyPause), pauseEnd),
      boostedMinutes: overlapMinutes(last, now, boostEnd?.subtract(StallEventRules.boost), boostEnd),
    );
  }

  DateTime? _time(String key) => DateTime.tryParse(_prefs.getString(key) ?? '');

  // ---------- 突發事件 ----------

  static const _stallOpenedAtKey = 'stall_opened_at';
  static const _stallEventDayKey = 'stall_event_day';
  static const _stallEventAtKey = 'stall_event_at';

  /// [at] 屬於哪個事件時段（例如 2026-12-22|pm）。存在 stall_event_day，舊版存的是日期，換新版後當天會再發生一次。
  static String stallEventSlot(DateTime at) =>
      '${_dateKey(at)}|${at.hour < StallEventRules.splitHour ? 'am' : 'pm'}';
  static const _stallPauseUntilKey = 'stall_pause_until';
  static const _stallPauseFromKey = 'stall_pause_from';
  static const _stallBoostUntilKey = 'stall_boost_until';

  /// 暫停營業（被警察抓到）到什麼時候；沒有暫停是 null。
  DateTime? get stallPausedUntil {
    final t = _time(_stallPauseUntilKey);
    return t != null && t.isAfter(_clock()) ? t : null;
  }

  /// 網紅加持到什麼時候；沒有是 null。
  DateTime? get stallBoostUntil {
    final t = _time(_stallBoostUntilKey);
    return t != null && t.isAfter(_clock()) ? t : null;
  }

  /// 抽今天的突發事件（每天只抽一次；攤車升到 [StallFeature.events] 那一級才開放）。
  /// 網紅加持或暫停營業還沒結束時不抽、也不算今天抽過，等結束後再抽，同一時間最多一個事件。
  /// 網紅、觀光團馬上生效；警察要等收攤小遊戲的結果（[policeCaught]／[policeEscaped]）。
  /// 回傳事件和觀光團多賺的金幣；沒發生回傳 null。
  ///
  /// [force] 只給 debug 測試用：跳過機率，直接發生指定的事件（開張天數、每天一次照樣檢查）。
  /// [everyTime] 只給試玩版用：連這些限制也跳過，每次進夜市街都發生。
  Future<({StallEvent event, int coins})?> rollDailyStallEvent(Random random,
      {StallEvent? force, bool everyTime = false}) async {
    if (!stallOpened) return null;
    final now = _clock();
    if (!everyTime) {
      if (!stallFeatureOpen(StallFeature.events)) return null;
      // 上一個事件還在生效（例如晚上的網紅加持跨過午夜）：先不抽
      if (stallBoostUntil != null || stallPausedUntil != null) return null;
      if (_prefs.getString(_stallEventDayKey) == stallEventSlot(now)) return null;
      // 上一次事件才剛過：等隔夠久再發生（不算這個時段發生過）
      final last = _time(_stallEventAtKey);
      if (last != null && now.difference(last) < StallEventRules.minGap) return null;
    }
    await _prefs.setString(_stallEventDayKey, stallEventSlot(now));
    await settleStall();
    final event = force ?? rollStallEvent(random, pending: stallPending);
    if (event != null) {
      Economy.event('stall_event', {'event': event.name, 'stall_level': stallLevel});
      await _prefs.setString(_stallEventAtKey, now.toIso8601String());
    }
    switch (event) {
      case null:
        return null;
      case StallEvent.police:
        return (event: event, coins: 0);
      case StallEvent.influencer:
        await _prefs.setString(_stallBoostUntilKey, now.add(StallEventRules.boost).toIso8601String());
        return (event: event, coins: 0);
      case StallEvent.tourGroup:
        final portions = min(StallEventRules.tourPortions, stallStock);
        final coins = portions * stallStats.price;
        await _prefs.setInt(_stallStockKey, stallStock - portions);
        await _prefs.setInt(_stallPendingKey, stallPending + coins);
        return (event: event, coins: coins);
    }
  }

  /// 收攤失敗：沒收還沒領收入的 [StallEventRules.confiscateRate]、暫停營業 [StallEventRules.pause]。回傳沒收多少。
  Future<int> policeCaught() async {
    await settleStall();
    final taken = confiscation(stallPending);
    await _prefs.setInt(_stallPendingKey, stallPending - taken);
    final now = _clock();
    await _prefs.setString(_stallPauseFromKey, now.toIso8601String());
    await _prefs.setString(_stallPauseUntilKey, now.add(StallEventRules.pause).toIso8601String());
    Economy.event('stall_police', {'escaped': 0, 'taken': taken});
    return taken;
  }

  /// 看完廣告馬上復業：先把暫停到現在的帳結清（暫停的這段不算營業），再拿掉暫停。沒在暫停回傳 false。
  Future<bool> reopenStall() async {
    final until = stallPausedUntil;
    if (until == null) return false;
    await settleStall();
    final left = until.difference(_clock()).inMinutes;
    await _prefs.remove(_stallPauseUntilKey);
    await _prefs.remove(_stallPauseFromKey);
    Economy.event('stall_reopen_ad', {'minutes_left': left});
    return true;
  }

  /// 躲過警察：拿機靈獎。
  Future<void> policeEscaped() {
    Economy.event('stall_police', {'escaped': 1, 'taken': 0});
    return addCoins(StallEventRules.escapeReward, source: CoinSource.stallEvent);
  }

  // ---------- 客人點餐 ----------

  static const _stallOrderFoodKey = 'stall_order_food';
  static const _stallOrderFlavorsKey = 'stall_order_flavors';
  static const _stallOrderGradesKey = 'stall_order_grades';
  static const _stallOrderUntilKey = 'stall_order_until';
  static const _stallQueueKey = 'stall_order_queue';
  static const _stallCustomerKey = 'stall_order_customer';
  static const _stallOrderNextKey = 'stall_order_next';
  static const _stallOrdersToday = 'stall_orders';

  /// 客人沒等到菜走掉的單在這裡清掉、扣人氣；在結算生意之前做，走掉之後的時間才會照扣過的人氣算。
  Future<void> _expireStallOrder() async {
    final expired = _time(_stallOrderUntilKey);
    if (expired == null || expired.isAfter(_clock())) return;
    // 走掉的時候食材已經賣光了：想做也做不了，不扣人氣
    final soldOut = _stockAt(expired) <= 0;
    await _clearStallOrder(expired);
    Economy.event('stall_order_missed', {'sold_out': soldOut ? 1 : 0, 'stall_level': stallLevel});
    if (soldOut) return;
    await _prefs.setInt(_stallStreakKey, 0);
    // 沒顧攤時一直有客人走掉也只扣一次，做好下一張單才會再算
    if (_prefs.getBool(_stallMissedKey) ?? false) return;
    await _prefs.setBool(_stallMissedKey, true);
    await _addHeat(-StallOrderRules.missPenalty.toDouble());
  }

  /// 現在等著的點餐單；沒有或已經過期是 null。
  StallOrder? get stallOrder {
    final food = _prefs.getString(_stallOrderFoodKey);
    final until = _time(_stallOrderUntilKey);
    if (food == null || until == null || !until.isAfter(_clock()) || cookDishFor(food) == null) return null;
    return StallOrder(
      foodId: food,
      until: until,
      flavors: food == stallShopFood ? _orderFlavors : const [],
    );
  }

  /// 這張單每一份的口味（訂單過期了、還沒收掉也讀得到，做到一半才算得出來）。
  List<CutletFlavor> get _orderFlavors {
    final saved = (_prefs.getStringList(_stallOrderFlavorsKey) ?? const []).map(CutletFlavor.byName).nonNulls.toList();
    return saved.isEmpty ? const [CutletFlavor.original] : saved;
  }

  int get _orderCount => _orderFlavors.length;

  /// 這張單已經做好的幾份的評分；中途離開會留著，回來接著做。
  List<CookGrade> get stallOrderGrades =>
      [for (final name in _prefs.getStringList(_stallOrderGradesKey) ?? const <String>[]) CookGrade.values.byName(name)];

  /// 做好一份。
  Future<void> addStallOrderGrade(CookGrade grade) =>
      _prefs.setStringList(_stallOrderGradesKey, [for (final g in stallOrderGrades) g.name, grade.name]);

  /// 這一批還有幾位客人（含正在等菜的那位），每位都會點一張單；沒人在排是 0。
  int get stallQueue {
    if (stallOrder != null) return max(1, _prefs.getInt(_stallQueueKey) ?? 1);
    // 今天的單滿了：不會再點，就不用站在那裡等
    return stallOrdersLeftToday <= 0 ? 0 : _prefs.getInt(_stallQueueKey) ?? 0;
  }

  /// 到 [at] 那時還剩幾份食材（扣掉還沒結算的生意）。
  int _stockAt(DateTime at) => max(0, stallStock - _salesSinceLast(at).portions);

  /// 現在還剩幾份食材（算上次結算到現在賣掉的）。
  int get stallStockNow => _stockAt(_clock());

  /// 食材現在賣光了：沒東西可以做，不會有新的點單。
  bool get stallSoldOut => stallOpened && _stockAt(_clock()) <= 0;

  /// 食材賣光時站在攤位前等補貨的客人有幾位：人氣越高越多，冷清就沒人等。
  /// 他們就是接下來那一批的人（號碼一樣），補到貨以後由他們先點。
  int get stallWaiting {
    if (!stallSoldOut || stallOrder != null || stallPausedUntil != null || stallOrdersLeftToday <= 0) return 0;
    final stats = stallStats;
    if (stats.quiet) return 0;
    if (stallQueue > 0) return stallQueue;
    return stats.busy ? 3 : 2;
  }

  /// 攤位前站著幾位：排隊點餐的，或賣光時等補貨的。
  int get stallLine => max(stallQueue, stallWaiting);

  /// 排第一位的是第幾號客人：每走一位加一，畫面照號碼決定長相，往前補位時才不會換人。
  int get stallCustomer => _prefs.getInt(_stallCustomerKey) ?? 0;

  /// 下一批客人什麼時候來；正有客人、食材賣光了、或今天不會再來了是 null。
  DateTime? get stallNextCustomerAt {
    if (!stallOpened || stallOrder != null || stallOrdersLeftToday <= 0 || stallSoldOut) return null;
    final next = _time(_stallOrderNextKey);
    return next != null && next.isAfter(_clock()) ? next : null;
  }

  /// 今天還能來幾張點餐單。
  int get stallOrdersLeftToday => max(0, StallOrderRules.perDay - todayCount(_stallOrdersToday));

  /// 該來新客人點餐就開一張單，回傳新的單；不該來回傳 null。
  /// 條件：開張了、沒暫停營業、還有食材、沒有正在等的單、離上一張夠久、今天還沒滿。點的是上架的其中一種口味，份數不超過現在的食材和金幣做得出來的。
  /// 過期的單在這裡清掉、扣人氣（[StallOrderRules.missPenalty]），下一張從過期的時間起算。
  /// 暫停營業時不開新單，但過期的單照樣清。
  Future<StallOrder?> maybeNewStallOrder(Random random) async {
    if (!stallOpened) return null;
    final now = _clock();
    await _expireStallOrder();
    if (stallPausedUntil != null) return null;
    if (stallOrder != null) return null;
    final next = _time(_stallOrderNextKey);
    if (next != null && next.isAfter(now)) return null;
    if (stallOrdersLeftToday <= 0) return null;
    final flavors = stallFlavors;
    if (flavors.isEmpty) return null;
    final stock = _stockAt(now);
    if (stock <= 0) return null;
    final affordable = coins ~/ StallOrderRules.cost(stallStats.price);
    final popularity = stallStats.popularity;
    final most = min(StallOrderRules.maxCountFor(popularity), min(stock, affordable));
    final count = StallOrderRules.rollCount(random, most.clamp(1, StallOrderRules.maxCount));
    // 每一份各挑一種口味，同口味的排在一起
    final picked = [for (var i = 0; i < count; i++) flavors[random.nextInt(flavors.length)]]
      ..sort((a, b) => a.index.compareTo(b.index));
    final order = StallOrder(foodId: stallShopFood, until: now.add(StallOrderRules.lifetime), flavors: picked);
    if (stallQueue <= 0) await _prefs.setInt(_stallQueueKey, StallOrderRules.groupSize(popularity, random));
    await _prefs.setStringList(_stallOrderFlavorsKey, [for (final f in picked) f.name]);
    await _prefs.setString(_stallOrderFoodKey, order.foodId);
    await _prefs.setString(_stallOrderUntilKey, order.until.toIso8601String());
    await bumpToday(_stallOrdersToday);
    return order;
  }

  /// 收掉訂單，這位客人走了：後面還有人就接著點，沒有的話 [from] 起算 [StallOrderRules.gap]（看人氣）後再來下一批。
  Future<void> _clearStallOrder(DateTime from) async {
    await _prefs.remove(_stallOrderFoodKey);
    final left = max(0, (_prefs.getInt(_stallQueueKey) ?? 1) - 1);
    await _prefs.remove(_stallOrderFlavorsKey);
    await _prefs.remove(_stallOrderGradesKey);
    await _prefs.remove(_stallOrderUntilKey);
    await _prefs.setInt(_stallQueueKey, left);
    await _prefs.setInt(_stallCustomerKey, stallCustomer + 1);
    await _prefs.setString(
        _stallOrderNextKey, (left > 0 ? from : from.add(StallOrderRules.gap(stallStats.popularity))).toIso8601String());
  }

  /// 這一批已經連續幾張全部完美（新的一批從 0 算）。
  int get stallOrderStreak => _prefs.getInt(_stallStreakKey) ?? 0;

  /// 這張單照 [grades] 做完，連續完美會變成幾張。
  int stallStreakAfter(List<CookGrade> grades) => orderGrade(grades) == CookGrade.perfect ? stallOrderStreak + 1 : 0;

  /// 這張單每一份的評分是 [grades] 時能拿多少小費（每份都照攤位售價的倍數算，同一批連續完美再加成）。
  int stallOrderTip(List<CookGrade> grades) {
    final base = grades.fold(0, (sum, g) => sum + StallOrderRules.tip(g, stallStats.price));
    return base + base * StallOrderRules.streakBonusPercent(stallStreakAfter(grades)) ~/ 100;
  }

  /// 每一份都完美的小費。
  int get stallOrderBestTip =>
      List.filled(_orderCount, CookGrade.perfect).fold(0, (sum, g) => sum + StallOrderRules.tip(g, stallStats.price));

  /// 這張單的金幣成本（另外用掉食材 [stallOrderStock] 份）。
  int get stallOrderCost => StallOrderRules.cost(stallStats.price, _orderCount);
  int get stallOrderStock => StallOrderRules.stockCost * _orderCount;

  /// 現在做得了菜嗎：金幣夠不夠付成本、食材夠不夠。
  bool get stallOrderCoinsShort => coins < stallOrderCost;
  bool get stallOrderStockShort => stallStock < stallOrderStock;

  /// 做好端給客人：收掉訂單、付成本（金幣和食材）、拿小費（[doubled] 是看廣告，只有小費加倍）。
  /// 回傳小費（含卡背加成）和成本；訂單已經不在了回傳 null（什麼都不扣）。
  /// 做菜途中訂單剛好過期也照樣算（客人看到菜端出來了）：先收掉訂單再結算，結算才不會把它當成過期。
  /// 做好的每一份和整張單都會加人氣；同一批連續完美的張數記下來（這批走完就歸零），[streak] 是做完這張後的張數。
  Future<({int tip, int cost, int streak})?> serveStallOrder(String foodId, List<CookGrade> grades,
      {bool doubled = false}) async {
    if (_prefs.getString(_stallOrderFoodKey) != foodId) return null;
    final cost = stallOrderCost;
    final portions = stallOrderStock;
    final tip = stallOrderTip(grades) * (doubled ? 2 : 1);
    final streak = stallStreakAfter(grades);
    final lastOfBatch = stallQueue <= 1;
    // 先收掉訂單（做菜途中剛好過期也不算客人走掉），再結算之前的生意（照加人氣以前的人氣算），最後加人氣
    await _clearStallOrder(_clock());
    await settleStall();
    await _addHeat(
        grades.fold(0, (sum, g) => sum + StallOrderRules.popularityGain(g)) + StallOrderRules.orderPopularity.toDouble());
    await _prefs.setBool(_stallMissedKey, false);
    await _prefs.setInt(_stallStreakKey, lastOfBatch ? 0 : streak);
    await _prefs.setInt(_stallStockKey, max(0, stallStock - portions));
    final bonus = await addCoins(tip, source: CoinSource.stallOrder, ad: doubled);
    await _spendCoins(min(cost, coins), 'stall_order_cost');
    Economy.event('stall_order_served', {
      'tip': tip,
      'streak': streak,
      'perfect': grades.where((g) => g == CookGrade.perfect).length,
      'steps': grades.length,
      'ad': doubled ? 1 : 0,
    });
    return (tip: tip + bonus, cost: cost, streak: streak);
  }

  /// 不寫入存檔，估算現在可以領多少（首頁、夜市街提醒用）。
  int get stallPendingPreview => stallPendingAt(_clock());

  /// 都沒回來的話，到 [at] 那時可以領多少（每日提醒用）。
  int stallPendingAt(DateTime at) => stallOpened ? stallPending + _salesSinceLast(at).coins : 0;

  /// 到 [at] 那時收入是不是存滿 [StallStats.maxHours] 小時、不會再增加了（每日提醒用）。
  bool stallFullAt(DateTime at) =>
      stallPendingAt(at) > 0 &&
      stallPendingMinutes + _salesSinceLast(at).minutes >= StallStats.maxHours * 60 - 0.01;

  /// 到 [at] 那時食材是不是賣光了、有收入還沒領（通常比存滿更早發生，每日提醒用）。
  bool stallSoldOutAt(DateTime at) => stallPendingAt(at) > 0 && _stockAt(at) <= 0;

  // ---------- 新手導覽 ----------

  /// 新手導覽走完或跳過了。
  bool get tutorialDone => _prefs.getBool(_tutorialDoneKey) ?? false;

  /// 開 App 時決定要不要看新手導覽，記下來：已經玩過的人（有金幣、過過關、吃過小吃或開了攤位）當作看過。
  /// 要先記，不然新玩家在導覽途中簽到拿了金幣，就會被當成老玩家。
  Future<void> _initTutorial() async {
    if (_prefs.containsKey(_tutorialDoneKey)) return;
    final played = coins > 0 || clears > 0 || unlocked > 1 || stallOpened || discoveredFoods.isNotEmpty;
    await _prefs.setBool(_tutorialDoneKey, played);
  }

  /// 第一次看到導覽時記一筆「教學開始」（統計用，只記一次）。
  Future<void> beginTutorial() async {
    if (tutorialDone || _prefs.getBool(_tutorialBegunKey) == true) return;
    await _prefs.setBool(_tutorialBegunKey, true);
    Economy.tutorial('begin');
  }

  /// 走完（[skipped] 是按了跳過）。走完的人回到首頁時再看一段首頁導覽。
  Future<void> finishTutorial({bool skipped = false}) async {
    if (tutorialDone) return;
    await _prefs.setBool(_tutorialDoneKey, true);
    if (!skipped) await _prefs.setInt(_homeTourKey, 0);
    Economy.tutorial(skipped ? 'skip' : 'complete', step: tutorialSteps.lastOrNull);
  }

  static const _tutorialStepsKey = 'tutorial_steps';

  /// 新手導覽走過的步驟（統計玩家在哪一步離開）。
  List<String> get tutorialSteps => _prefs.getStringList(_tutorialStepsKey) ?? const [];

  /// 新手導覽走到 [step]：每一步只記一次，走完導覽後不再記。
  Future<void> noteTutorialStep(String step) async {
    if (tutorialDone) return;
    final steps = tutorialSteps;
    if (steps.contains(step)) return;
    await _prefs.setStringList(_tutorialStepsKey, [...steps, step]);
    Economy.event('tutorial_step', {'step': step, 'index': steps.length + 1});
  }

  /// 首頁導覽有幾步（星星、金幣、上排三格、下排三格）。
  static const homeTourSteps = 4;

  /// 首頁導覽現在第幾步（0 開始）；不用看（老玩家、跳過教學、已經看完）是 null。
  int? get homeTourStep {
    final step = _prefs.getInt(_homeTourKey);
    return step == null || step < 0 || step >= homeTourSteps ? null : step;
  }

  /// 首頁導覽下一步；最後一步按了就結束。
  Future<void> nextHomeTourStep() async {
    final step = homeTourStep;
    if (step == null) return;
    await _prefs.setInt(_homeTourKey, step + 1 >= homeTourSteps ? -1 : step + 1);
  }

  /// 跳過首頁導覽。
  Future<void> skipHomeTour() => _prefs.setInt(_homeTourKey, -1);

  /// 看過夜市街的進場開場白了（只播一次）。
  bool get streetIntroSeen => _prefs.getBool(_streetIntroKey) ?? false;
  Future<void> markStreetIntroSeen() async {
    await _prefs.setBool(_streetIntroKey, true);
    await noteTutorialStep('street_intro');
    if (stallName == null) await _prefs.setBool(_stallNamePendingKey, true);
  }

  /// 還沒開張、金幣也存夠開張費了（夜市街、選擇夜市提醒去開張）。
  bool get canOpenStall => !stallOpened && coins >= StallStats.openCost;

  /// 付開張費開攤位：從現在開始營業，先免費上架原味雞排。
  /// 已經開張回傳 true；金幣不夠回傳 false。
  Future<bool> openStall() async {
    if (stallOpened) return true;
    if (coins < StallStats.openCost) return false;
    await Future.wait([
      _spendCoins(StallStats.openCost, 'stall_open'),
      _prefs.setString(_stallLastKey, _clock().toIso8601String()),
      _prefs.setString(_stallOpenedAtKey, _clock().toIso8601String()),
    ]);
    await _prefs.setStringList(_stallFlavorsKey, [CutletFlavor.original.name]);
    await syncRival();
    Economy.event('stall_open');
    return true;
  }

  /// 把上次結算到現在的生意算進去：扣食材、累積金幣和時間。
  Future<void> settleStall() async {
    if (!stallOpened) return;
    await _expireStallOrder();
    final sales = _salesSinceLast();
    final pending = stallPending + sales.coins;
    // 這次結算把食材賣光：記一次（之後賣光期間再結算 portions 是 0，不會重複記）
    if (sales.portions > 0 && stallStock - sales.portions <= 0) {
      Economy.event('stall_stock_out', {'stall_level': stallLevel, 'stock_max': stallStats.maxStock});
    }
    // 還沒有收入就不必累積時間：舊版食材賣光時會把時間累積滿、收入卻是 0，領不了也不會再賣，在這裡解開
    final minutes = pending > 0 ? stallPendingMinutes + sales.minutes : 0.0;
    // 先全部算好、一起寫：翻牌補貨和過關結算可能同時進來，中間不能停，不然同一段生意會算兩次
    await Future.wait([
      _prefs.setInt(_stallStockKey, stallStock - sales.portions),
      _prefs.setInt(_stallPendingKey, pending),
      _prefs.setDouble(_stallPendingMinutesKey, minutes),
      _prefs.setDouble(_stallCarryKey, sales.carry),
      _prefs.setString(_stallLastKey, _clock().toIso8601String()),
    ]);
  }

  /// 攤位累計領到的收入（不含看廣告加倍的部分），收入王排行榜用。1.0.12 起才開始記。
  int get stallIncomeTotal => _prefs.getInt('stall_income_total') ?? 0;

  /// 領走累積的收入（看廣告領雙倍），回傳領到的金幣（含卡背加成）。
  Future<int> collectStall({bool doubled = false}) async {
    // 先換週：上週的成績結算完，這次領的才算進新的一週
    await syncRival();
    await settleStall();
    final pending = stallPending;
    final got = pending * (doubled ? 2 : 1);
    final bonus = skinBonus(CoinSource.stall, got);
    if (pending > 0) {
      final minutes = stallPendingMinutes.round();
      Economy.event('stall_collect', {
        'amount': pending,
        'minutes': minutes,
        'capped': minutes >= StallStats.maxHours * 60 ? 1 : 0,
        'ad': doubled ? 1 : 0,
        'stock_left': stallStock,
        'stall_level': stallLevel,
      });
    }
    // 發金幣和歸零一起做，中間不能停，不然連點兩次會領到兩份
    await Future.wait([
      if (pending > 0) _prefs.setInt('stall_income_total', stallIncomeTotal + pending),
      _prefs.setInt(_stallPendingKey, 0),
      _prefs.setDouble(_stallPendingMinutesKey, 0),
      if (got > 0) addCoins(got, source: CoinSource.stall, ad: doubled),
    ]);
    return got + bonus;
  }

  // ---------- 隔壁攤每週擂台 ----------

  static const _rivalWeekKey = 'stall_rival_week';
  static const _rivalStartKey = 'stall_rival_start';
  static const _rivalBaseKey = 'stall_rival_base';
  static const _rivalPriceKey = 'stall_rival_price';
  static const _rivalDoneWeekKey = 'stall_rival_done_week';
  static const _rivalDoneStartKey = 'stall_rival_done_start';
  static const _rivalDonePriceKey = 'stall_rival_done_price';
  static const _rivalDoneEarnedKey = 'stall_rival_done_earned';
  static const _rivalChampionKey = 'stall_rival_champion';

  /// 這週的擂台；還沒開張、或還沒開始算（先呼叫 [syncRival]）是 null。
  RivalWeek? get rivalWeek {
    if (!stallOpened) return null;
    final week = DateTime.tryParse(_prefs.getString(_rivalWeekKey) ?? '');
    final start = DateTime.tryParse(_prefs.getString(_rivalStartKey) ?? '');
    if (week == null || start == null) return null;
    final weekStart = DateTime(week.year, week.month, week.day);
    if (weekStart != RivalWeek.mondayOf(_clock())) return null;
    return RivalWeek(
      weekStart: weekStart,
      start: start,
      price: _prefs.getInt(_rivalPriceKey) ?? stallStats.price,
      earned: max(0, stallIncomeTotal - (_prefs.getInt(_rivalBaseKey) ?? stallIncomeTotal)),
    );
  }

  /// 上週還沒領的擂台結果；沒有是 null。
  RivalWeek? get rivalResult {
    final week = DateTime.tryParse(_prefs.getString(_rivalDoneWeekKey) ?? '');
    final start = DateTime.tryParse(_prefs.getString(_rivalDoneStartKey) ?? '');
    if (week == null || start == null) return null;
    return RivalWeek(
      weekStart: DateTime(week.year, week.month, week.day),
      start: start,
      price: _prefs.getInt(_rivalDonePriceKey) ?? 1,
      earned: _prefs.getInt(_rivalDoneEarnedKey) ?? 0,
    );
  }

  /// 上週拿到大勝，這週掛「夜市新霸主」稱號。
  bool get rivalChampion => _prefs.getString(_rivalChampionKey) == _dateKey(RivalWeek.mondayOf(_clock()));

  /// 換週：把上一次比的那週結算成「待領的結果」，再從現在開始算新的一週。
  /// 隔了好幾週才回來，只結算最後比的那一週；還有沒領的結果就先留著，不蓋掉。
  Future<void> syncRival() async {
    if (!stallOpened || !stallFeatureOpen(StallFeature.rival)) return;
    final monday = RivalWeek.mondayOf(_clock());
    final key = _dateKey(monday);
    final stored = _prefs.getString(_rivalWeekKey);
    if (stored == key) return;
    if (stored != null && !_prefs.containsKey(_rivalDoneWeekKey)) {
      final earned = max(0, stallIncomeTotal - (_prefs.getInt(_rivalBaseKey) ?? stallIncomeTotal));
      final start = _prefs.getString(_rivalStartKey);
      // 整週都沒做生意就不跳結算
      if (earned > 0 && start != null) {
        await _prefs.setString(_rivalDoneWeekKey, stored);
        await _prefs.setString(_rivalDoneStartKey, start);
        await _prefs.setInt(_rivalDonePriceKey, _prefs.getInt(_rivalPriceKey) ?? stallStats.price);
        await _prefs.setInt(_rivalDoneEarnedKey, earned);
      }
    }
    await _prefs.setString(_rivalWeekKey, key);
    await _prefs.setString(_rivalStartKey, _clock().toIso8601String());
    await _prefs.setInt(_rivalBaseKey, stallIncomeTotal);
    await _prefs.setInt(_rivalPriceKey, stallStats.price);
  }

  /// 領上週的擂台獎勵，回傳領到的金幣（沒有結果或沒達標是 0）。大勝的話這週掛稱號。
  Future<int> claimRival() async {
    final result = rivalResult;
    if (result == null) return 0;
    final reward = result.reward;
    if (reward > 0) await addCoins(reward, source: CoinSource.rival);
    if (result.tier == RivalTier.gold && result.weekEnd == RivalWeek.mondayOf(_clock())) {
      await _prefs.setString(_rivalChampionKey, _dateKey(result.weekEnd));
    }
    for (final k in [_rivalDoneWeekKey, _rivalDoneStartKey, _rivalDonePriceKey, _rivalDoneEarnedKey]) {
      await _prefs.remove(k);
    }
    return reward;
  }

  /// 花金幣升級攤車；金幣不夠或已經滿級回傳 false。
  Future<bool> upgradeStall() async {
    await settleStall();
    // 結算完才看價格和金幣，扣錢和升級一起做：連點兩次也不會用舊的價格、把金幣扣成負的
    final cost = stallStats.upgradeCost;
    if (cost == null || coins < cost) return false;
    final next = stallLevel + 1;
    final wasOpen = {for (final f in StallFeature.values) if (stallFeatureOpen(f)) f};
    await Future.wait([_spendCoins(cost, 'stall_level_$next'), _prefs.setInt(_stallLevelKey, next)]);
    Economy.event('stall_level_up', {'stall_level': next});
    if (StallFeature.unlockedAt(next) case final f? when !wasOpen.contains(f)) {
      Economy.event('feature_unlock', {'feature': f.name, 'stall_level': next});
    }
    return true;
  }

  /// 花金幣上架一種新口味；已經上架、滿了、還沒開張或金幣不夠回傳 false。
  Future<bool> addStallFlavor(CutletFlavor flavor) async {
    await settleStall();
    final cost = stallStats.dishCost;
    final flavors = stallFlavors;
    if (!stallOpened || cost == null || coins < cost || flavors.contains(flavor)) return false;
    await Future.wait([
      // 統計的名稱沿用改成雞排店以前的，才接得起來
      _spendCoins(cost, 'stall_dish_${flavors.length + 1}'),
      _prefs.setStringList(_stallFlavorsKey, [for (final f in flavors) f.name, flavor.name]),
    ]);
    return true;
  }

  /// 買過的攤位裝潢。
  Set<StallDecor> get ownedDecor {
    final names = _prefs.getStringList(_stallDecorKey) ?? const [];
    return {
      for (final d in StallDecor.values)
        if (names.contains(d.name)) d
    };
  }

  /// 這個位置正在擺的裝潢，沒擺回傳 null。
  StallDecor? decorOn(DecorSlot slot) {
    final name = _prefs.getString(_stallDecorOnKey(slot));
    return ownedDecor.where((d) => d.slot == slot && d.name == name).firstOrNull;
  }

  /// 花金幣買裝潢；已經買過或金幣不夠回傳 false。
  Future<bool> buyDecor(StallDecor decor) async {
    final owned = ownedDecor;
    if (owned.contains(decor) || coins < decor.price) return false;
    await _spendCoins(decor.price, 'decor_${decor.name}');
    await _prefs.setStringList(_stallDecorKey, [for (final d in owned) d.name, decor.name]);
    return true;
  }

  /// 換上買過的裝潢（同一個位置原本的那件會收起來）。
  Future<void> useDecor(StallDecor decor) async {
    if (ownedDecor.contains(decor)) await _prefs.setString(_stallDecorOnKey(decor.slot), decor.name);
  }

  static const _stallUnlockCheckedKey = 'stall_unlock_checked';
  static const _stallUnlockLegacyKey = 'stall_unlock_legacy';
  static const _stallFeatureSeenKey = 'stall_feature_seen';

  /// 第一次載入有分階段解鎖的版本：更新前就開過攤位的老玩家，功能全部直接開放（也不跳 NEW）。只做一次。
  Future<void> _initStallUnlocks() async {
    if (_prefs.containsKey(_stallUnlockCheckedKey)) return;
    if (stallOpened) {
      await _prefs.setBool(_stallUnlockLegacyKey, true);
      await _prefs.setStringList(_stallFeatureSeenKey, [for (final f in StallFeature.values) f.name]);
    }
    await _prefs.setBool(_stallUnlockCheckedKey, true);
  }

  /// 這個功能開放了沒：老玩家全部開放，其他照攤車等級。
  bool stallFeatureOpen(StallFeature feature) =>
      (_prefs.getBool(_stallUnlockLegacyKey) ?? false) || (stallOpened && stallLevel >= feature.level);

  /// 解鎖後點進去看過了（分頁上的 NEW 收掉）。
  bool stallFeatureSeen(StallFeature feature) =>
      (_prefs.getStringList(_stallFeatureSeenKey) ?? const []).contains(feature.name);

  Future<void> markStallFeatureSeen(StallFeature feature) async {
    final seen = _prefs.getStringList(_stallFeatureSeenKey) ?? const [];
    if (seen.contains(feature.name)) return;
    Economy.event('feature_first_open', {'feature': feature.name, 'stall_level': stallLevel});
    await _prefs.setStringList(_stallFeatureSeenKey, [...seen, feature.name]);
  }

  /// 正在擺出來的裝潢。
  Set<StallDecor> get shownDecor => {
        for (final slot in DecorSlot.values)
          if (decorOn(slot) case final d?) d
      };

  /// 裝潢加的人氣上限（每個位置買過最好的那件，加上擺出來的搭配）。
  int get stallDecorBonus => decorPopularityBonus(ownedDecor, shownDecor);

  /// 這一套現在擺出幾件。
  int decorSetShown(DecorSet set) => set.pieces.where(shownDecor.contains).length;

  // ---------- 分頁紅點 ----------

  static const _decorDotSeenKey = 'decor_dot_seen';
  static const _rivalDotSeenKey = 'rival_dot_seen';

  /// 裝潢分頁現在可以做的事：買得起、還沒買的裝潢；擺出來的搭配再一件就能揭曉或湊齊（那件已經有或買得起）。
  /// 每一件事看過裝潢分頁一次就不再亮紅點，之後有新的才會再亮。
  Set<String> get _decorActions {
    if (!stallFeatureOpen(StallFeature.decor)) return const {};
    final owned = ownedDecor, shown = shownDecor, coins = this.coins;
    bool canUse(StallDecor d) => owned.contains(d) || d.price <= coins;
    return {
      for (final d in StallDecor.values)
        if (d.buyable && !owned.contains(d) && d.price <= coins) 'buy_${d.name}',
      for (final s in DecorSet.values)
        if (decorSetShown(s) case final n when n > 0 && n < s.pieces.length)
          if (s.pieces.any((p) => !shown.contains(p) && canUse(p))) 'set_${s.name}_$n',
    };
  }

  /// 裝潢分頁要不要亮紅點。
  bool get decorDot {
    final seen = (_prefs.getStringList(_decorDotSeenKey) ?? const []).toSet();
    return _decorActions.difference(seen).isNotEmpty;
  }

  /// 看過裝潢分頁：現在能做的事都算看過了。
  Future<void> markDecorDotSeen() async {
    final actions = _decorActions;
    if (actions.isEmpty) return;
    final seen = (_prefs.getStringList(_decorDotSeenKey) ?? const []).toSet();
    if (seen.containsAll(actions)) return;
    await _prefs.setStringList(_decorDotSeenKey, [...seen, ...actions]);
  }

  /// 擂台分頁要不要亮紅點：現在領收入就能拿下一面獎牌；或這週剩不到一天還沒拿到銅牌（看過擂台就不再亮）。
  bool get rivalDot {
    if (!stallFeatureOpen(StallFeature.rival)) return false;
    final week = rivalWeek;
    final next = week?.nextTier;
    if (week == null || next == null) return false;
    final pending = stallPendingPreview;
    if (pending > 0 && week.earned + pending >= week.goal(next)) return true;
    final lastDay = week.weekEnd.difference(_clock()) <= const Duration(days: 1);
    return lastDay && week.tier == RivalTier.none && _prefs.getString(_rivalDotSeenKey) != _dateKey(week.weekStart);
  }

  /// 看過擂台分頁：這週最後一天的提醒不再亮。
  Future<void> markRivalDotSeen() async {
    final week = rivalWeek;
    if (week != null) await _prefs.setString(_rivalDotSeenKey, _dateKey(week.weekStart));
  }

  static const _decorSetsFoundKey = 'decor_sets_found';
  static const _decorSetsDoneKey = 'decor_sets_done';

  /// 發現過的搭配（擺出過兩件）。
  Set<DecorSet> get foundDecorSets => _setsIn(_decorSetsFoundKey);

  /// 湊齊過的搭配。
  Set<DecorSet> get doneDecorSets => _setsIn(_decorSetsDoneKey);

  Set<DecorSet> _setsIn(String key) {
    final names = _prefs.getStringList(key) ?? const [];
    return {
      for (final s in DecorSet.values)
        if (names.contains(s.name)) s
    };
  }

  /// 照現在擺的裝潢記下發現、湊齊的搭配，回傳這次才第一次發現的和第一次湊齊的。
  Future<({Set<DecorSet> found, Set<DecorSet> done})> noteDecorSets() async {
    final found = foundDecorSets, done = doneDecorSets;
    final newFound = {
      for (final s in DecorSet.values)
        if (decorSetShown(s) >= 2 && !found.contains(s)) s
    };
    final newDone = {
      for (final s in DecorSet.values)
        if (decorSetShown(s) >= s.pieces.length && !done.contains(s)) s
    };
    for (final s in newFound) {
      Economy.event('decor_set', {'set': s.name, 'stage': 'found'});
    }
    for (final s in newDone) {
      Economy.event('decor_set', {'set': s.name, 'stage': 'done'});
    }
    if (newFound.isNotEmpty) await _prefs.setStringList(_decorSetsFoundKey, [for (final s in {...found, ...newFound}) s.name]);
    if (newDone.isNotEmpty) await _prefs.setStringList(_decorSetsDoneKey, [for (final s in {...done, ...newDone}) s.name]);
    return (found: newFound, done: newDone);
  }

  static const _popularityOverflowSeenKey = 'popularity_overflow_seen';

  /// 人氣第一次衝破 100%：還沒慶祝過就回傳 true，並記下來（只慶祝一次）。
  Future<bool> notePopularityOverflow() async {
    if (!stallOpened || !stallStats.overflowing || (_prefs.getBool(_popularityOverflowSeenKey) ?? false)) return false;
    await _prefs.setBool(_popularityOverflowSeenKey, true);
    Economy.event('popularity_overflow', {'cap': stallStats.popularityCap, 'stall_level': stallLevel});
    return true;
  }

  /// 把這個位置的裝潢收起來，恢復原樣。
  Future<void> removeDecor(DecorSlot slot) => _prefs.remove(_stallDecorOnKey(slot));

  /// 翻牌配對到 [food]：是雞排就補食材，回傳實際補了幾份（沒開張、不是雞排或已經滿了是 0）。
  Future<int> restockFromMatch(Food food) async =>
      food.id == stallShopFood ? _restock(StallStats.restockPerMatch) : 0;

  Future<int> _restock(int portions) async {
    if (!stallOpened) return 0;
    await settleStall();
    final stats = stallStats;
    final added = min(portions, max(0, stats.maxStock - stats.stock));
    await _prefs.setInt(_stallStockKey, stats.stock + added);
    // 賣光後補到貨：等著的客人馬上就來點，不用再等下一批
    if (stats.soldOut && added > 0 && stallNextCustomerAt != null) {
      await _prefs.setString(_stallOrderNextKey, _clock().toIso8601String());
    }
    return added;
  }

  // ---------- 每天看廣告的次數 ----------

  /// 今天做了幾次（名稱前面加 daily_ad_，重置進度會清掉）。存成「日期|次數」，換日自動歸零。
  int todayCount(String name) {
    final saved = _prefs.getString('daily_ad_$name');
    if (saved == null) return 0;
    final parts = saved.split('|');
    return parts[0] == _today ? int.parse(parts[1]) : 0;
  }

  Future<void> bumpToday(String name) => _prefs.setString('daily_ad_$name', '$_today|${todayCount(name) + 1}');

  /// 夜市轉盤：今天的免費轉還沒用。
  bool get wheelFreeAvailable => todayCount('wheel_free') == 0;

  /// 夜市轉盤：今天還能看廣告轉幾次。
  int get wheelAdSpinsLeft => max(0, wheelAdSpinsPerDay - todayCount('wheel_ad'));

  /// 轉盤停下來後發獎（[byAd] 是看廣告轉的）。
  Future<void> claimWheel(int index, {required bool byAd}) async {
    await bumpToday(byAd ? 'wheel_ad' : 'wheel_free');
    _bumpDaily('wheel');
    final prize = wheelPrizes[index];
    if (prize.coins > 0) await addCoins(prize.coins, source: CoinSource.wheel, ad: byAd);
    if (prize.item != null) await addItem(prize.item!);
  }

  /// 商店：今天還能看廣告領幾次金幣。
  int get shopAdCoinsLeft => max(0, shopAdCoinsPerDay - todayCount('shop_coins'));

  /// 商店看完廣告：領金幣，回傳領到的數量；今天次數用完回傳 0。
  Future<int> claimShopAdCoins() async {
    if (shopAdCoinsLeft == 0) return 0;
    await bumpToday('shop_coins');
    await addCoins(shopAdCoins, source: CoinSource.shopAd, ad: true);
    return shopAdCoins;
  }

  // ---------- 夜市月卡 ----------

  static DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  /// 月卡最後一天（含）；沒買過是 null。
  DateTime? get _monthCardEnd {
    final s = _prefs.getString(_monthCardEndKey);
    return s == null ? null : DateTime.parse('${s}T00:00:00Z');
  }

  /// 月卡還剩幾天（含今天）；沒有月卡或過期是 0。
  int get monthCardDaysLeft {
    final end = _monthCardEnd;
    if (end == null) return 0;
    return max(0, end.difference(_day(_clock())).inDays + 1);
  }

  bool get monthCardActive => monthCardDaysLeft > 0;

  /// 剩不到 [monthCardDays] 天才能再買，最多預先囤兩期，也避免不小心連買好幾張。
  bool get canBuyMonthCard => monthCardDaysLeft <= monthCardDays;

  bool get canClaimMonthCard => monthCardActive && _prefs.getString(_monthCardClaimedKey) != _today;

  /// 付款成功後呼叫：天數接在目前的月卡後面（過期就從今天算），並給立即金幣。
  Future<void> activateMonthCard() async {
    final today = _day(_clock());
    final start = monthCardActive ? _monthCardEnd!.add(const Duration(days: 1)) : today;
    final end = start.add(const Duration(days: monthCardDays - 1));
    await _prefs.setString(_monthCardEndKey, _dateKey(end));
    await addCoins(monthCardInstantCoins, source: CoinSource.monthCard);
  }

  /// 領今天的月卡金幣，回傳領到的數量；今天領過或沒有月卡回傳 0。
  Future<int> claimMonthCard() async {
    if (!canClaimMonthCard) return 0;
    await _prefs.setString(_monthCardClaimedKey, _today);
    await addCoins(monthCardDailyCoins, source: CoinSource.monthCard);
    return monthCardDailyCoins;
  }

  // ---------- 移除廣告的每日金幣 ----------

  /// 買了移除廣告、今天還沒領。
  bool get canClaimAdFreeBonus => adsRemoved && _prefs.getString(_adFreeClaimedKey) != _today;

  /// 領今天的移除廣告金幣，回傳領到的數量；今天領過或沒買回傳 0。
  Future<int> claimAdFreeBonus() async {
    if (!canClaimAdFreeBonus) return 0;
    await _prefs.setString(_adFreeClaimedKey, _today);
    await addCoins(removeAdsDailyCoins, source: CoinSource.adFreeBonus);
    return removeAdsDailyCoins;
  }

  // ---------- 新手禮包推薦 ----------

  /// 已經跳過新手禮包的推薦視窗（只跳一次）。
  bool get starterOfferShown => _prefs.getBool(_starterOfferShownKey) ?? false;
  Future<void> setStarterOfferShown() => _prefs.setBool(_starterOfferShownKey, true);

  // ---------- 重置 ----------

  /// 重置遊戲進度。保留音樂／音效設定，以及用真錢買的「移除廣告」、月卡和新手禮包的卡背。
  Future<void> resetProgress() async {
    final prefixed = _prefs.getKeys().where((k) => _resetPrefixes.any(k.startsWith)).toList();
    for (final k in [
      _coinsKey,
      _unlockedKey,
      _clearsKey,
      _ownedSkinsKey,
      _equippedSkinKey,
      _foodsKey,
      _achievementsKey,
      _endlessBestKey,
      ...prefixed,
    ]) {
      await _prefs.remove(k);
    }
    // 新手禮包是真錢買的，限定卡背保留
    if (starterPackBought) await _grantSkin(starterPackSkinId);
  }
}
