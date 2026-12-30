/// 遊戲攤要達成什麼才開幕。
enum BoothGoal {
  /// 夜市走透透過到第幾攤。
  tour,

  /// 撈金魚攤升到幾級。
  fishStall,

  /// 我的攤位升到幾級。
  myStall,
}

/// 夜市街上要「開幕」才能玩的遊戲攤：達成 [goal] 的第 [level] 級，攤位拉起鐵門開幕。
///
/// - 開幕前攤位蓋著鐵門，掛開幕進度；點了會說明怎麼開幕。
/// - 剛好達成，回到夜市街播一次開幕動畫，第一次免費玩。
/// - 撈金魚攤：更新前就玩過的老玩家直接算開幕，不播動畫也不送免費。
///
/// name 寫進存檔（booth_opened_、booth_free_、booth_rounds_…），上架後不要改。
enum GameBooth {
  goldfish(BoothGoal.tour, 4),
  balloons(BoothGoal.tour, 6),
  rings(BoothGoal.fishStall, 3),
  pinball(BoothGoal.myStall, 3);

  const GameBooth(this.goal, this.level);

  final BoothGoal goal;

  /// 要達到的數字：走透透第幾攤（從 1 算）、或攤位等級。
  final int level;
}
