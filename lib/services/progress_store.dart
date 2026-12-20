import 'dart:math';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:shared_preferences/shared_preferences.dart';

import 'economy.dart';

import '../game/achievements.dart';
import '../game/card_skins.dart';
import '../game/cooking.dart';
import '../game/daily_challenge.dart';
import '../game/goldfish_game.dart';
import '../game/items.dart';
import '../game/night_market_data.dart';
import '../game/rival.dart';
import '../game/stall.dart';
import '../game/stall_decor.dart';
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
  static String _bestScoreKey(int level) => 'best_score_$level';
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
  Future<void> addCoins(int amount, {CoinSource? source, bool ad = false}) async {
    await _keepEarnedBaseline();
    await _prefs.setInt(_coinsKey, coins + amount);
    if (source != null) Economy.earn(source, amount, ad: ad);
    if (source != null && amount > 0 && !_boughtSources.contains(source)) {
      await _prefs.setInt(_coinsEarnedKey, coinsEarned + amount);
    }
  }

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
    await _keepEarnedBaseline();
    await _prefs.setInt(_coinsKey, coins - amount);
    Economy.spend(item, amount);
  }

  /// 開遊戲時記下目前的經濟狀況。
  void logEconomySnapshot() => Economy.snapshot(
        coins: coins,
        stallOpened: stallOpened,
        stallLevel: stallLevel,
        stallDishes: stallMenu.length,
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
    await restockStall();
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

  /// 這一攤的最高分（走透透重玩時只有破紀錄才發金幣）。
  int bestScore(int level) => _prefs.getInt(_bestScoreKey(level)) ?? 0;

  /// 記錄這一攤的分數，回傳原本的最高分。
  Future<int> recordScore(int level, int score) async {
    final before = bestScore(level);
    if (score > before) await _prefs.setInt(_bestScoreKey(level), score);
    return before;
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

  /// 用金幣買卡背。金幣不夠、已經擁有或只能靠成就、禮包取得就回傳 false。
  Future<bool> buySkin(CardSkin skin) async {
    if (!skin.buyable || ownedSkins.contains(skin.id) || coins < skin.price) return false;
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

  /// 每配對成功一組就呼叫。回傳這次是否收錄了新的小吃。
  Future<bool> recordMatch(Food food, int combo) async {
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
    // 喝酸梅湯後會再呼叫一次，所以這個任務只記一次
    if (score >= 10000 && dailyProgress('endless_score') == 0) _bumpDaily('endless_score');
    if (matches > endlessBestMatches) await _prefs.setInt(_endlessBestMatchesKey, matches);
    if (score <= endlessBest) return false;
    await _prefs.setInt(_endlessBestKey, score);
    return true;
  }

  /// 每一輪只呼叫一次，累積玩了幾輪。
  Future<void> recordEndlessRound() async {
    _bumpDaily('endless_round');
    await _prefs.setInt(_endlessRoundsKey, endlessRounds + 1);
    await restockStall();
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

  /// 圖鑑：這種金魚總共撈到幾隻（從有圖鑑的版本開始算）。
  int fishCaught(FishKind kind) => _prefs.getInt('fish_caught_${kind.name}') ?? 0;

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

  /// 上架的招牌菜（[Food.id]）。
  List<String> get stallMenu => _prefs.getStringList(_stallMenuKey) ?? const [];

  /// 剩幾份食材；還沒存過就是滿的。
  int get stallStock => _prefs.getInt(_stallStockKey) ?? StallStats(level: stallLevel, dishes: 0, stock: 0).maxStock;

  /// 上次領完到現在累積、還沒領的金幣（結算到上次 [settleStall]）。
  int get stallPending => _prefs.getInt(_stallPendingKey) ?? 0;

  /// 累積了幾分鐘（最多 [StallStats.maxHours] 小時）。
  double get stallPendingMinutes => _prefs.getDouble(_stallPendingMinutesKey) ?? 0;

  StallStats get stallStats =>
      StallStats(level: stallLevel, dishes: stallMenu.length, stock: stallStock, popularityPenalty: stallFrown?.points ?? 0);

  /// 吃過、還沒上架的小吃（照圖鑑順序）。
  List<Food> get stallDishCandidates {
    final found = discoveredFoods;
    final menu = stallMenu.toSet();
    return [
      for (final f in foods)
        if (found.contains(f.id) && !menu.contains(f.id)) f
    ];
  }

  StallSales _salesSinceLast() {
    final now = _clock();
    final last = DateTime.tryParse(_prefs.getString(_stallLastKey) ?? '') ?? now;
    final pauseEnd = _time(_stallPauseUntilKey);
    final boostEnd = _time(_stallBoostUntilKey);
    return settleSales(
      stats: StallStats(level: stallLevel, dishes: stallMenu.length, stock: stallStock, popularityPenalty: _frownPoints),
      elapsedMinutes: now.difference(last).inSeconds / 60,
      pendingMinutes: stallPendingMinutes,
      carry: _prefs.getDouble(_stallCarryKey) ?? 0,
      pausedMinutes: overlapMinutes(last, now, pauseEnd?.subtract(StallEventRules.pause), pauseEnd),
      boostedMinutes: overlapMinutes(last, now, boostEnd?.subtract(StallEventRules.boost), boostEnd),
      penalizedMinutes: _frownOverlap(last, now),
    );
  }

  DateTime? _time(String key) => DateTime.tryParse(_prefs.getString(key) ?? '');

  // ---------- 突發事件 ----------

  static const _stallOpenedAtKey = 'stall_opened_at';
  static const _stallEventDayKey = 'stall_event_day';
  static const _stallPauseUntilKey = 'stall_pause_until';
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

  /// 抽今天的突發事件（每天只抽一次；開張未滿 [StallEventRules.graceDays] 天不抽）。
  /// 網紅加持或暫停營業還沒結束時不抽、也不算今天抽過，等結束後再抽，同一時間最多一個事件。
  /// 網紅、觀光團馬上生效；警察要等收攤小遊戲的結果（[policeCaught]／[policeEscaped]）。
  /// 回傳事件和觀光團多賺的金幣；沒發生回傳 null。
  ///
  /// [force] 只給 debug 測試用：跳過機率，直接發生指定的事件（開張天數、每天一次照樣檢查）。
  Future<({StallEvent event, int coins})?> rollDailyStallEvent(Random random, {StallEvent? force}) async {
    if (!stallOpened) return null;
    final now = _clock();
    final openedAt = _time(_stallOpenedAtKey);
    if (openedAt == null) {
      // 更新前就開張的攤位沒記開張時間：從現在算起，一樣先給幾天緩衝
      await _prefs.setString(_stallOpenedAtKey, now.toIso8601String());
      return null;
    }
    if (now.difference(openedAt) < const Duration(days: StallEventRules.graceDays)) return null;
    // 上一個事件還在生效（例如晚上的網紅加持跨過午夜）：先不抽
    if (stallBoostUntil != null || stallPausedUntil != null) return null;
    if (_prefs.getString(_stallEventDayKey) == _today) return null;
    await _prefs.setString(_stallEventDayKey, _today);
    await settleStall();
    final event = force ?? rollStallEvent(random, pending: stallPending);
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
    await _prefs.setString(_stallPauseUntilKey, _clock().add(StallEventRules.pause).toIso8601String());
    return taken;
  }

  /// 躲過警察：拿機靈獎。
  Future<void> policeEscaped() => addCoins(StallEventRules.escapeReward, source: CoinSource.stallEvent);

  // ---------- 客人點餐 ----------

  static const _stallOrderFoodKey = 'stall_order_food';
  static const _stallOrderUntilKey = 'stall_order_until';
  static const _stallOrderNextKey = 'stall_order_next';
  static const _stallOrdersToday = 'stall_orders';
  static const _stallFrownKey = 'stall_order_frown';

  /// 客人沒等到菜走掉、人氣被扣的狀態：扣幾分、到什麼時候；沒有或已經結束是 null。
  ({int points, DateTime until})? get stallFrown {
    final parts = (_prefs.getString(_stallFrownKey) ?? '').split('|');
    if (parts.length != 2) return null;
    final until = DateTime.tryParse(parts[0]);
    final points = int.tryParse(parts[1]);
    if (until == null || points == null || !until.isAfter(_clock())) return null;
    return (points: points, until: until);
  }

  /// 這段時間裡人氣被扣了幾分鐘（結算用；扣分期間以最後一次重新計時的兩小時估算）。
  double _frownOverlap(DateTime from, DateTime to) {
    final until = DateTime.tryParse((_prefs.getString(_stallFrownKey) ?? '').split('|').first);
    return overlapMinutes(from, to, until?.subtract(StallOrderRules.missDuration), until);
  }

  /// 客人沒等到菜走掉的單在這裡清掉、扣人氣；在結算生意之前做，走掉之後的時間才會照扣過的人氣算。
  Future<void> _expireStallOrder() async {
    final expired = _time(_stallOrderUntilKey);
    if (expired == null || expired.isAfter(_clock())) return;
    await _clearStallOrder(expired);
    await _frown(expired);
  }

  /// 這次結算要用的扣分（扣分期間已經結束也照算，那段時間的生意還沒結算）。
  int get _frownPoints => int.tryParse((_prefs.getString(_stallFrownKey) ?? '').split('|').last) ?? 0;

  /// 客人在 [at] 沒等到菜走掉：扣人氣，從 [at] 起算。
  Future<void> _frown(DateTime at) async {
    final points = min(StallOrderRules.missPenaltyMax, (stallFrown?.points ?? 0) + StallOrderRules.missPenalty);
    await _prefs.setString(_stallFrownKey, '${at.add(StallOrderRules.missDuration).toIso8601String()}|$points');
  }

  /// 現在等著的點餐單；沒有或已經過期是 null。
  StallOrder? get stallOrder {
    final food = _prefs.getString(_stallOrderFoodKey);
    final until = _time(_stallOrderUntilKey);
    if (food == null || until == null || !until.isAfter(_clock()) || cookDishFor(food) == null) return null;
    return StallOrder(foodId: food, until: until);
  }

  /// 今天還能來幾張點餐單。
  int get stallOrdersLeftToday => max(0, StallOrderRules.perDay - todayCount(_stallOrdersToday));

  /// 菜單上能親手做的招牌菜。
  List<String> get stallCookableMenu => [
        for (final id in stallMenu)
          if (cookDishFor(id) != null) id
      ];

  /// 該來新客人點餐就開一張單，回傳新的單；不該來回傳 null。
  /// 條件：開張了、沒暫停營業、沒有正在等的單、離上一張夠久、今天還沒滿、菜單上有能做的菜。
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
    final menu = stallCookableMenu;
    if (menu.isEmpty) return null;
    final order = StallOrder(foodId: menu[random.nextInt(menu.length)], until: now.add(StallOrderRules.lifetime));
    await _prefs.setString(_stallOrderFoodKey, order.foodId);
    await _prefs.setString(_stallOrderUntilKey, order.until.toIso8601String());
    await bumpToday(_stallOrdersToday);
    return order;
  }

  /// 收掉訂單，下一位客人從 [from] 算起 [StallOrderRules.gap] 後才來。
  Future<void> _clearStallOrder(DateTime from) async {
    await _prefs.remove(_stallOrderFoodKey);
    await _prefs.remove(_stallOrderUntilKey);
    await _prefs.setString(_stallOrderNextKey, from.add(StallOrderRules.gap).toIso8601String());
  }

  /// 這道菜做好了能拿多少小費（攤位每份售價的倍數）。
  int stallOrderTip(CookGrade grade) => StallOrderRules.tip(grade, stallStats.price);

  /// 做一道菜的金幣成本（另外用掉食材 [StallOrderRules.stockCost] 份）。
  int get stallOrderCost => StallOrderRules.cost(stallStats.price);

  /// 現在做得了菜嗎：金幣夠不夠付成本、食材夠不夠。
  bool get stallOrderCoinsShort => coins < stallOrderCost;
  bool get stallOrderStockShort => stallStock < StallOrderRules.stockCost;

  /// 做好端給客人：收掉訂單、付成本（金幣和食材）、拿小費（[doubled] 是看廣告，只有小費加倍）。
  /// 回傳小費和成本；訂單已經不在了回傳 null（什麼都不扣）。
  /// 做菜途中訂單剛好過期也照樣算（客人看到菜端出來了）：先收掉訂單再結算，結算才不會把它當成過期。
  Future<({int tip, int cost})?> serveStallOrder(String foodId, CookGrade grade, {bool doubled = false}) async {
    if (_prefs.getString(_stallOrderFoodKey) != foodId) return null;
    final cost = stallOrderCost;
    final tip = stallOrderTip(grade) * (doubled ? 2 : 1);
    await _clearStallOrder(_clock());
    await settleStall();
    await _prefs.setInt(_stallStockKey, max(0, stallStock - StallOrderRules.stockCost));
    await addCoins(tip, source: CoinSource.stallOrder, ad: doubled);
    await _spendCoins(min(cost, coins), 'stall_order_cost');
    return (tip: tip, cost: cost);
  }

  /// 不寫入存檔，估算現在可以領多少（首頁、夜市街提醒用）。
  int get stallPendingPreview => stallOpened ? stallPending + _salesSinceLast().coins : 0;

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
    Economy.tutorial(skipped ? 'skip' : 'complete');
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
    if (stallName == null) await _prefs.setBool(_stallNamePendingKey, true);
  }

  /// 還沒開張、金幣也存夠開張費了（夜市街、選擇夜市提醒去開張）。
  bool get canOpenStall => !stallOpened && coins >= StallStats.openCost;

  /// 付開張費開攤位：從現在開始營業，先免費上架一道招牌菜（吃過的第一道，沒吃過就雞排）。
  /// 已經開張回傳 true；金幣不夠回傳 false。
  Future<bool> openStall() async {
    if (stallOpened) return true;
    if (coins < StallStats.openCost) return false;
    await _spendCoins(StallStats.openCost, 'stall_open');
    await _prefs.setString(_stallLastKey, _clock().toIso8601String());
    await _prefs.setString(_stallOpenedAtKey, _clock().toIso8601String());
    if (stallMenu.isEmpty) {
      final found = discoveredFoods;
      final first = foods.firstWhere((f) => found.contains(f.id), orElse: () => foods.first);
      await _prefs.setStringList(_stallMenuKey, [first.id]);
    }
    await syncRival();
    return true;
  }

  /// 把上次結算到現在的生意算進去：扣食材、累積金幣和時間。
  Future<void> settleStall() async {
    if (!stallOpened) return;
    await _expireStallOrder();
    final sales = _salesSinceLast();
    await _prefs.setInt(_stallStockKey, stallStock - sales.portions);
    await _prefs.setInt(_stallPendingKey, stallPending + sales.coins);
    await _prefs.setDouble(_stallPendingMinutesKey, stallPendingMinutes + sales.minutes);
    await _prefs.setDouble(_stallCarryKey, sales.carry);
    await _prefs.setString(_stallLastKey, _clock().toIso8601String());
  }

  /// 攤位累計領到的收入（不含看廣告加倍的部分），收入王排行榜用。1.0.12 起才開始記。
  int get stallIncomeTotal => _prefs.getInt('stall_income_total') ?? 0;

  /// 領走累積的收入（看廣告領雙倍），回傳領到的金幣。
  Future<int> collectStall({bool doubled = false}) async {
    // 先換週：上週的成績結算完，這次領的才算進新的一週
    await syncRival();
    await settleStall();
    if (stallPending > 0) await _prefs.setInt('stall_income_total', stallIncomeTotal + stallPending);
    final got = stallPending * (doubled ? 2 : 1);
    if (got > 0) await addCoins(got, source: CoinSource.stall, ad: doubled);
    await _prefs.setInt(_stallPendingKey, 0);
    await _prefs.setDouble(_stallPendingMinutesKey, 0);
    return got;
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
    if (!stallOpened) return;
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
    final cost = stallStats.upgradeCost;
    if (cost == null || coins < cost) return false;
    await settleStall();
    await _spendCoins(cost, 'stall_level_${stallLevel + 1}');
    await _prefs.setInt(_stallLevelKey, stallLevel + 1);
    return true;
  }

  /// 花金幣把吃過的小吃上架；已經上架、沒吃過、滿了或金幣不夠回傳 false。
  Future<bool> addStallDish(String foodId) async {
    final cost = stallStats.dishCost;
    final menu = stallMenu;
    if (cost == null || coins < cost || menu.contains(foodId) || !discoveredFoods.contains(foodId)) return false;
    await settleStall();
    await _spendCoins(cost, 'stall_dish_${menu.length + 1}');
    await _prefs.setStringList(_stallMenuKey, [...menu, foodId]);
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

  /// 把這個位置的裝潢收起來，恢復原樣。
  Future<void> removeDecor(DecorSlot slot) => _prefs.remove(_stallDecorOnKey(slot));

  /// 玩完一局翻牌補食材（攤位還沒開張就不用補，開張時本來就是滿的）。
  Future<void> restockStall() async {
    if (!stallOpened) return;
    await settleStall();
    final stats = stallStats;
    await _prefs.setInt(_stallStockKey, min(stats.maxStock, stats.stock + StallStats.restockPerGame));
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
