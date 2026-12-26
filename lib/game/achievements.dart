import '../l10n/l10n.dart';

/// 成就用來判斷進度的數值。
enum Metric {
  clears,
  bestCombo,
  perfectRuns,
  totalStars,
  foods,
  levelsCleared,

  /// 夜市大胃王：單輪最高分、單輪最多配對組數、累積玩了幾輪。
  endlessBest,
  endlessBestMatches,
  endlessRounds,

  /// 每日挑戰最長連續天數。
  dailyBestStreak,

  /// 圖鑑收集了幾種魚。
  fishKinds,
}

/// 成就：達成後到成就頁領獎。id 會寫進存檔，上架後不要改。
class Achievement {
  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.metric,
    required this.target,
    this.coins = 0,
    this.skinId,
  });

  final String id;
  final String name;
  final String description;
  final Metric metric;
  final int target;
  final int coins;

  /// 獎勵卡背（只能靠這個成就取得）。
  final String? skinId;
}

final achievements = <Achievement>[
  Achievement(id: 'first_clear', name: l10n.achievement01, description: l10n.achievement02, metric: Metric.clears, target: 1, coins: 50),
  Achievement(id: 'combo5', name: l10n.achievement03, description: l10n.achievement04, metric: Metric.bestCombo, target: 5, coins: 100),
  Achievement(id: 'perfect', name: l10n.achievement05, description: l10n.achievement06, metric: Metric.perfectRuns, target: 1, coins: 200),
  Achievement(id: 'perfect10', name: l10n.achievement07, description: l10n.achievement08, metric: Metric.perfectRuns, target: 10, skinId: 'eagle_eye'),
  Achievement(id: 'stars10', name: l10n.achievement09, description: l10n.achievement10, metric: Metric.totalStars, target: 10, coins: 150),
  Achievement(id: 'foods10', name: l10n.achievement11, description: l10n.achievement12, metric: Metric.foods, target: 10, coins: 100),
  Achievement(id: 'foods20', name: l10n.achievement13, description: l10n.achievement14, metric: Metric.foods, target: 20, skinId: 'foodking'),
  Achievement(id: 'foods30', name: l10n.achievementFoods30, description: l10n.achievementFoods30Desc, metric: Metric.foods, target: 30, skinId: 'food_critic'),
  Achievement(id: 'fish7', name: l10n.achievementFish7, description: l10n.achievementFish7Desc, metric: Metric.fishKinds, target: 7, coins: 300),
  Achievement(id: 'fish_all', name: l10n.achievementFishAll, description: l10n.achievementFishAllDesc, metric: Metric.fishKinds, target: 11, skinId: 'fish_master'),
  Achievement(id: 'clears50', name: l10n.achievement15, description: l10n.achievement16, metric: Metric.clears, target: 50, coins: 300),
  Achievement(id: 'tour', name: l10n.achievement17, description: l10n.achievement18, metric: Metric.levelsCleared, target: 18, skinId: 'tour'),
  Achievement(id: 'god', name: l10n.achievement19, description: l10n.achievement20, metric: Metric.totalStars, target: 54, skinId: 'god'),
  // 夜市大胃王（老闆一直上菜，20 格塞滿就結束，翻錯 3 次加一組）。目標依模擬估算：只記得 4 張牌的玩家單輪中位數約 75000 分、107 組；
  // 記 6 張約 110000 分、135 組；記 8 張以上約 155000 分、144 組。200000 分要靠裝備、道具和喝酸梅湯
  Achievement(id: 'endless_first', name: l10n.achievement21, description: l10n.achievement22, metric: Metric.endlessRounds, target: 1, coins: 50),
  Achievement(id: 'endless_50000', name: l10n.achievement23, description: l10n.achievement24, metric: Metric.endlessBest, target: 50000, coins: 100),
  Achievement(id: 'endless_100000', name: l10n.achievement25, description: l10n.achievement26, metric: Metric.endlessBest, target: 100000, coins: 300),
  Achievement(id: 'endless_pairs200', name: l10n.achievement27, description: l10n.achievement28, metric: Metric.endlessBestMatches, target: 200, coins: 300),
  Achievement(id: 'endless_rounds20', name: l10n.achievement29, description: l10n.achievement30, metric: Metric.endlessRounds, target: 20, coins: 200),
  Achievement(id: 'endless_200000', name: l10n.achievement31, description: l10n.achievement32, metric: Metric.endlessBest, target: 200000, skinId: 'gourmet'),
  // 每日挑戰連續天數（一天只能玩一次，斷一天就從頭算；成就看的是最長紀錄）
  Achievement(id: 'daily_streak3', name: l10n.achievement33, description: l10n.achievement34, metric: Metric.dailyBestStreak, target: 3, coins: 200),
  Achievement(id: 'daily_streak7', name: l10n.achievement35, description: l10n.achievement36, metric: Metric.dailyBestStreak, target: 7, coins: 500),
  Achievement(id: 'daily_streak14', name: l10n.achievement37, description: l10n.achievement38, metric: Metric.dailyBestStreak, target: 14, coins: 1000),
  Achievement(id: 'daily_streak30', name: l10n.achievement39, description: l10n.achievement40, metric: Metric.dailyBestStreak, target: 30, skinId: 'moonlight'),
];

/// 每日任務只能在哪個模式完成（每天最多抽 [maxTasksPerMode] 個同一模式的，只玩一種模式的人也有得做）。
enum TaskMode { any, tour, endless }

/// 每日任務。id 會寫進存檔，上架後不要改。
class DailyTask {
  const DailyTask({
    required this.id,
    required this.description,
    required this.target,
    required this.coins,
    this.mode = TaskMode.any,
  });

  final String id;
  final String description;
  final int target;
  final int coins;
  final TaskMode mode;
}

/// 每天抽幾個任務。
const dailyTaskCount = 5;

/// 每天最多幾個只能在走透透（或只能在大胃王）完成的任務。
const maxTasksPerMode = 2;

/// 今天的任務全部領完可以開的寶箱：金幣和一個招財貓（金幣可以看廣告 ×2）。
const dailyChestCoins = 200;

/// 任務池，每天依日期抽 [dailyTaskCount] 個。
final dailyTaskPool = <DailyTask>[
  // 哪個模式都可以
  DailyTask(id: 'match', description: l10n.achievement41, target: 30, coins: 40),
  DailyTask(id: 'match100', description: l10n.achievement42, target: 100, coins: 80),
  DailyTask(id: 'combo5', description: l10n.achievement43, target: 1, coins: 50),
  DailyTask(id: 'item', description: l10n.achievement44, target: 2, coins: 40),
  DailyTask(id: 'wheel', description: l10n.achievement45, target: 2, coins: 40),
  DailyTask(id: 'challenge', description: l10n.achievement46, target: 1, coins: 60),
  DailyTask(id: 'all_clear', description: l10n.achievement47, target: 3, coins: 60),
  DailyTask(id: 'fever', description: l10n.achievement48, target: 2, coins: 60),
  // 夜市走透透
  DailyTask(id: 'clear', description: l10n.achievement49, target: 3, coins: 60, mode: TaskMode.tour),
  DailyTask(id: 'stars3', description: l10n.achievement50, target: 1, coins: 50, mode: TaskMode.tour),
  DailyTask(id: 'perfect', description: l10n.achievement51, target: 1, coins: 80, mode: TaskMode.tour),
  // 夜市大胃王
  DailyTask(id: 'endless_round', description: l10n.achievement52, target: 2, coins: 50, mode: TaskMode.endless),
  DailyTask(id: 'endless_score', description: l10n.achievement53, target: 1, coins: 80, mode: TaskMode.endless),
];

/// 連續簽到第 1～7 天的金幣，滿 7 天後重新開始。
const checkInRewards = <int>[20, 30, 40, 50, 60, 80, 150];
