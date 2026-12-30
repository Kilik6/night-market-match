import 'dart:math';

import 'package:flutter/widgets.dart';

import '../game/night_market_data.dart';
import '../services/ad_service.dart';
import '../services/leaderboard_service.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/review_service.dart';
import '../services/season_board_service.dart';
import '../services/sound_service.dart';
import 'card_modes_screen.dart';
import 'endless_screen.dart';
import 'game_screen.dart';
import '../widgets/game_widgets.dart' show previewMemorizeSeconds;
import 'balloon_screen.dart';
import 'goldfish_screen.dart';
import 'pinball_screen.dart';
import 'ring_toss_screen.dart';
import 'level_select_screen.dart';

/// 開各種遊戲畫面要用的服務，首頁和夜市街共用。
class GameLauncher {
  const GameLauncher({
    required this.store,
    required this.ads,
    required this.sounds,
    required this.purchases,
    required this.leaderboards,
    this.seasonBoard = const NoSeasonBoardService(),
    this.random,
    this.previewSeconds = previewMemorizeSeconds,
    this.reviews,
  });

  final ProgressStore store;
  final AdService ads;
  final SoundService sounds;
  final PurchaseService purchases;
  final LeaderboardService leaderboards;
  final SeasonBoardService seasonBoard;
  final Random? random;
  final int previewSeconds;
  final ReviewPrompter? reviews;

  /// 最新解鎖的那一攤。
  int get latestLevel => store.unlocked.clamp(1, levels.length) - 1;

  GameScreen game(int level) => GameScreen(
        levelIndex: level,
        store: store,
        ads: ads,
        sounds: sounds,
        random: random,
        previewSeconds: previewSeconds,
        purchases: purchases,
        reviews: reviews,
      );

  Widget endless({bool daily = false}) => EndlessScreen(
        store: store,
        ads: ads,
        sounds: sounds,
        // 每日挑戰用當天的種子，不吃外面給的亂數
        random: daily ? null : random,
        previewSeconds: previewSeconds,
        purchases: purchases,
        dailyChallenge: daily,
        leaderboards: leaderboards,
        seasonBoard: seasonBoard,
        reviews: reviews,
      );

  /// 記憶翻牌攤的選玩法頁面。
  Widget cardModes() => CardModesScreen(launcher: this);

  Widget goldfish() => GoldfishScreen(launcher: this);

  Widget balloons() => BalloonScreen(launcher: this);

  Widget rings() => RingTossScreen(launcher: this);

  Widget pinball() => PinballScreen(launcher: this);

  /// 夜市走透透：先到選擇夜市的列表，選好一攤才開始。
  Widget levelSelect() => LevelSelectScreen(store: store, sounds: sounds, gameBuilder: game);
}
