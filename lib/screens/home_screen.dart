import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../game/achievements.dart';
import '../game/card_skins.dart';
import '../game/night_market_data.dart';
import '../services/ad_service.dart';
import '../services/leaderboard_service.dart';
import '../widgets/reminder_prompt.dart';
import '../services/reminder_service.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/sound_service.dart';
import '../services/review_service.dart';
import '../theme.dart';
import '../widgets/card_widget.dart';
import '../widgets/coin.dart';
import '../widgets/game_widgets.dart';
import '../widgets/home_buttons.dart';
import '../widgets/howto_pics.dart';
import '../widgets/lanterns.dart';
import '../widgets/market_dialog.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/q_home_art.dart';
import '../widgets/season_info.dart';
import '../widgets/tutorial.dart';
import 'achievements_screen.dart';
import 'daily_screen.dart';
import 'food_guide_screen.dart';
import 'game_launcher.dart';
import 'how_to_play_screen.dart';
import 'settings_screen.dart';
import '../services/season_board_service.dart';
import 'season_board_screen.dart';
import 'shop_screen.dart';
import 'street_screen.dart';
import '../l10n/l10n.dart';

/// 首頁：「開始遊戲」大招牌（進夜市街，三種翻牌玩法在記憶翻牌攤裡選），下面卡背商店、每日任務、成就、圖鑑、玩法說明、設定。
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.ads,
    required this.sounds,
    this.random,
    this.previewSeconds = previewMemorizeSeconds,
    this.purchases,
    this.leaderboards = const NoLeaderboardService(),
    this.seasonBoard = const NoSeasonBoardService(),
    this.reminders,
    this.reviews,
  });

  /// 評分提示（傳給遊戲畫面和每日任務）。
  final ReviewPrompter? reviews;

  /// 每日提醒（設定頁開關、第一次簽到後詢問）。
  final ReminderService? reminders;

  /// 排行榜（iPhone 是 Game Center，Android 之後接 Google Play 遊戲服務）。
  final LeaderboardService leaderboards;

  /// 大胃王賽季排行榜。
  final SeasonBoardService seasonBoard;

  final ProgressStore store;
  final AdService ads;
  final SoundService sounds;
  final Random? random;

  /// 開局翻開全部牌的秒數，傳給兩種模式的遊戲畫面。
  final int previewSeconds;

  /// 商店付款。沒給就用開發測試用的假商店（只有 debug 版會成功）。
  final PurchaseService? purchases;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ProgressStore get _store => widget.store;
  late final PurchaseService _purchases = widget.purchases ?? DevPurchaseService();

  @override
  void initState() {
    super.initState();
    // 新手第一次看到導覽：記一筆「教學開始」
    if (!_store.tutorialDone) _store.beginTutorial();
    // 老玩家更新後回到首頁：跳一次卡背加成的公告
    // 每季第一次回到首頁：跳一次開季公告（同一次開 App 先跳卡背公告，下次才跳這個）
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // 開發用：指定了 DEV_OPEN_STALL 就跳過首頁的公告，直接進夜市街
      if (StreetScreen.devStall != null) return _openStreet();
      if (await _maybeSkinIntro()) return;
      await _maybeSeasonIntro();
    });
  }

  /// 開季公告：玩過、教學和首頁導覽都走完了才跳，每季一次。
  Future<void> _maybeSeasonIntro() async {
    if (!mounted || !_store.seasonIntroPending || !_store.tutorialDone || _store.homeTourStep != null) return;
    if (_store.gamesPlayed == 0) return;
    await _store.markSeasonIntroSeen();
    if (!mounted) return;
    await showSeasonInfo(context, _store,
        intro: true,
        onBoard: widget.seasonBoard.available
            ? () => openSeasonBoard(context, store: _store, board: widget.seasonBoard, leaderboards: widget.leaderboards)
            : null);
  }

  /// 卡背加成的公告：玩過、教學和首頁導覽都走完了才跳，每個人只跳一次。按「去看卡背」打開卡背商店。
  /// 回傳有沒有跳。
  Future<bool> _maybeSkinIntro() async {
    if (!mounted || _store.skinIntroShown || !_store.tutorialDone || _store.homeTourStep != null) return false;
    if (_store.gamesPlayed == 0) return false;
    await _store.markSkinIntroShown();
    if (!mounted) return true;
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('skin_intro'),
        backgroundColor: NightColors.paper,
        title: Text(l10n.skinIntroTitle, style: const TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
        content: Row(
          children: [
            SizedBox(width: 44, height: 58, child: CardBack(skin: skinById('fortune'), width: 44)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(l10n.skinIntroBody(SkinBonusRules.collectionCap),
                  style: const TextStyle(color: NightColors.ink, height: 1.45)),
            ),
          ],
        ),
        actions: [
          TextButton(
            key: const ValueKey('skin_intro_later'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.skinIntroLater, style: const TextStyle(color: NightColors.ink)),
          ),
          FilledButton(
            key: const ValueKey('skin_intro_go'),
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: NightColors.lantern, foregroundColor: NightColors.paper),
            child: Text(l10n.skinIntroGo, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return true;
    await _open(ShopScreen(
      store: _store,
      sounds: widget.sounds,
      purchases: _purchases,
      ads: widget.ads,
      stall: ShopStall.cards,
      initialTab: ShopScreen.skinsTab,
    ));
    return true;
  }

  /// 首頁導覽第 [step] 步要不要顯示。
  bool _tour(int step) => _store.tutorialDone && _store.homeTourStep == step;

  Future<void> _nextTourStep() async {
    await _store.nextHomeTourStep();
    if (mounted) setState(() {});
  }

  Future<void> _skipTour() async {
    await _store.skipHomeTour();
    if (mounted) setState(() {});
  }

  /// 首頁導覽：第一局玩完回到首頁時，依序介紹星星、金幣、上排三格、下排三格。
  Widget _tourTarget(int step, String text, Widget child,
      {bool above = true, bool alignRight = false, bool alignLeft = false}) {
    final last = step == ProgressStore.homeTourSteps - 1;
    return TutorialTarget(
      active: _tour(step),
      text: text,
      above: above,
      alignRight: alignRight,
      alignLeft: alignLeft,
      onNext: _nextTourStep,
      nextLabel: last ? l10n.tutorial12 : '${l10n.tutorial11}（${step + 1}/${ProgressStore.homeTourSteps}）',
      onSkip: last ? null : _skipTour,
      child: child,
    );
  }

  Future<void> _skipTutorial() async {
    await _store.finishTutorial(skipped: true);
    if (mounted) setState(() {});
  }

  /// 先把小吃圖片載入記憶體，第一次翻到牌時才不會閃一下。
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final food in foods) {
      if (food.image != null) precacheImage(AssetImage(food.image!), context);
    }
    for (final art in HomeArt.all) {
      precacheImage(AssetImage(art), context);
    }
  }

  /// 打開下一頁，回來時重新整理（金幣、星數、卡背可能變了）。
  Future<void> _open(Widget page) async {
    widget.sounds.play(Sfx.flip);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (!mounted) return;
    setState(() {});
    // 玩過第一局回到首頁：還沒開提醒的（多半是 Android 13 以上要先問權限）問一次
    if (_store.gamesPlayed > 0) await askReminder(context, _store, widget.reminders);
    // 新玩家：教學和首頁導覽走完、回到首頁時才介紹卡背加成
    await _maybeSkinIntro();
  }

  late final _launcher = GameLauncher(
    store: _store,
    ads: widget.ads,
    sounds: widget.sounds,
    purchases: _purchases,
    leaderboards: widget.leaderboards,
    seasonBoard: widget.seasonBoard,
    random: widget.random,
    previewSeconds: widget.previewSeconds,
    reviews: widget.reviews,
  );

  Future<void> _openShopTopUp() => _open(ShopScreen(
        store: _store,
        sounds: widget.sounds,
        purchases: _purchases,
        initialTab: ShopScreen.topUpTab,
        ads: widget.ads,
      ));

  /// 開始遊戲：進夜市街，站在記憶翻牌攤前面。
  void _openStreet() {
    _store.noteTutorialStep('home_play');
    _open(StreetScreen(launcher: _launcher, onTopUp: _openShopTopUp));
  }

  @override
  Widget build(BuildContext context) {
    // 矮的螢幕上燈籠縮小，把高度留給中間的招牌
    final scale = Lanterns.scaleFor(context);
    return NightScaffold(
      background: QColors.sky,
      // 首頁整頁用粉圓體，跟招牌一樣圓圓的
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Huninn'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Lanterns(scale: scale),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _tourTarget(0, l10n.tutorial06, _starsChip(), above: false, alignLeft: true),
                  const SizedBox(width: 8),
                  // 金幣很多、小螢幕放不下時整組等比縮小，不會跑版
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 排行榜在金幣左邊（跟我的攤位、撈金魚一樣）：iPhone 才有（Game Center），Android 還沒接所以不顯示
                          if (hasAnyBoard(_store, widget.seasonBoard, widget.leaderboards)) ...[
                            IconButton(
                              key: const ValueKey('home_leaderboard'),
                              tooltip: l10n.home18,
                              onPressed: () async {
                                await openSeasonBoard(context,
                                    store: _store, board: widget.seasonBoard, leaderboards: widget.leaderboards);
                                if (mounted) setState(() {});
                              },
                              color: NightColors.glow,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.leaderboard_rounded),
                            ),
                            const SizedBox(width: 4),
                          ],
                          // 金幣旁的「＋」直接打開商店的儲值分頁
                          _tourTarget(
                            1,
                            l10n.tutorial07,
                            CoinBadge(
                              coins: _store.coins,
                              topUpLabel: _purchases.open ? l10n.home01 : l10n.home02,
                              onTopUp: _openShopTopUp,
                            ),
                            above: false,
                            alignRight: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const Expanded(child: _Hero()),
              // 有賽季時：招牌和按鈕區中間一條金色橫幅，顯示自己的名次、點了看排行榜
              if (_store.season != null && widget.seasonBoard.available)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: SeasonBanner(
                    store: _store,
                    board: widget.seasonBoard,
                    onTap: () async {
                      await openSeasonBoard(context,
                          store: _store, board: widget.seasonBoard, leaderboards: widget.leaderboards);
                      if (mounted) setState(() {});
                    },
                  ),
                )
              else
                // 上半部招牌和小吃卡片、下半部按鈕區，各佔一半高度
                const SizedBox(height: 8),
              Expanded(child: LayoutBuilder(builder: (context, c) => _buttons(c.maxHeight))),
            ],
          ),
        ),
      ),
    );
  }

  /// 下半部按鈕區：「開始遊戲」大招牌，下面兩排六格木板。依分到的高度等比調整每個按鈕的高度（寬度維持滿版）。
  Widget _buttons(double height) {
    // 按設計稿的高度（招牌 120、木板 84 和間距）等比縮放
    const design = 120 + 18 + 84 + 12 + 84;
    final k = (height / design).clamp(0.4, 1.25);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TutorialTarget(
          // 新手導覽第 1 步：開始遊戲
          active: !_store.tutorialDone,
          text: l10n.tutorial01,
          onSkip: _skipTutorial,
          child: EndlessSign(
            buttonKey: 'play',
            image: HomeArt.stall,
            title: l10n.home21,
            subtitle: l10n.home22,
            go: l10n.home23,
            goImage: HomeArt.goButton,
            goMaxHeight: 54,
            titleGap: 9,
            // 今天還沒玩每日挑戰、攤位有收入可以領、存夠開張費時亮紅點
            dot: !_store.dailyChallengePlayed || _store.stallPendingPreview > 0 || _store.canOpenStall,
            onTap: _openStreet,
            height: 120 * k,
          ),
        ),
        SizedBox(height: 18 * k),
        _tourTarget(
          2,
          hasAnyBoard(_store, widget.seasonBoard, widget.leaderboards) ? l10n.tutorial08 : l10n.tutorial09,
          Row(
            children: [
              _tile(
                  k,
                  'shop',
                  HomeArt.shopBag,
                  l10n.home08,
                  () =>
                      _open(ShopScreen(store: _store, sounds: widget.sounds, purchases: _purchases, ads: widget.ads))),
              const SizedBox(width: 10),
              _tile(
                  k,
                  'daily',
                  HomeArt.mission,
                  l10n.home09,
                  () => _open(DailyScreen(
                      store: _store,
                      sounds: widget.sounds,
                      ads: widget.ads,
                      reminders: widget.reminders,
                      reviews: widget.reviews)),
                  dot: _store.hasClaimableDaily),
              const SizedBox(width: 10),
              // 有排行榜（iPhone）時這格叫「排行榜」，點進去先看排行榜、分頁裡才是成就；Android 維持「成就」
              _tile(
                  k,
                  'achievements',
                  HomeArt.trophy,
                  hasAnyBoard(_store, widget.seasonBoard, widget.leaderboards) ? l10n.home18 : l10n.home10,
                  () => _open(AchievementsScreen(
                      store: _store,
                      sounds: widget.sounds,
                      leaderboards: widget.leaderboards,
                      seasonBoard: widget.seasonBoard)),
                  dot: _store.hasClaimableAchievement),
            ],
          ),
        ),
        SizedBox(height: 12 * k),
        _tourTarget(
          3,
          l10n.tutorial10,
          Row(
            children: [
              _tile(k, 'guide', HomeArt.book, l10n.home11, () => _open(FoodGuideScreen(store: _store)),
                  dot: _store.hasClaimableFoodMilestone),
              const SizedBox(width: 10),
              _tile(k, 'howto', HomeArt.bulb, l10n.home12, () => _open(const HowToPlayScreen())),
              const SizedBox(width: 10),
              _tile(
                  k,
                  'settings',
                  HomeArt.gear,
                  l10n.home13,
                  () => _open(SettingsScreen(
                        store: _store,
                        sounds: widget.sounds,
                        purchases: _purchases,
                        reminders: widget.reminders,
                        adPrivacy: widget.ads is AdPrivacy ? widget.ads as AdPrivacy : null,
                      ))),
            ],
          ),
        ),
      ],
    );
  }

  /// 點星星：說明星星怎麼拿、集滿有什麼獎勵。
  Future<void> _showStarsInfo() async {
    final max = levels.length * 3;
    final threeStars = [for (var i = 0; i < levels.length; i++) _store.bestStars(i)].where((s) => s >= 3).length;
    await showMarketDialog(
      context,
      key: const ValueKey('stars_info'),
      // 內容寬度 = 框寬 - 兩邊木框和留白
      width: _starsInfoWidth + 52,
      buttonKey: const ValueKey('stars_info_ok'),
      buttonText: l10n.starsInfoOk,
      title: Text(l10n.starsInfoTitle(_store.totalStars, max)),
      content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 怎麼拿：時間條分三段
                const StarTimeBar(),
                const SizedBox(height: 6),
                Text(l10n.starsInfoHow,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: NightColors.ink, fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 20),
                // 收集進度：10 顆送金幣，全部送卡背
                _starsProgress(max),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const StarRow(3, size: 16),
                    const SizedBox(width: 6),
                    Text('$threeStars / ${levels.length}',
                        key: const ValueKey('stars_info_three'),
                        style: const TextStyle(color: NightColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ),
    );
  }

  /// 星星收集進度條：兩個獎勵節點嵌在條上（10 顆的金幣、全部的卡背），拿到的變綠色打勾。
  static const _starsInfoWidth = 250.0;

  Widget _starsProgress(int max) {
    final stars = _store.totalStars;
    final ten = achievements.firstWhere((a) => a.id == 'stars10');
    final all = achievements.firstWhere((a) => a.id == 'god');
    const w = _starsInfoWidth;
    const node = 42.0;
    Widget milestone(Key key, int target, Widget icon) {
      final done = stars >= target;
      return Positioned(
        left: (w * target / max - node / 2).clamp(0.0, w - node),
        top: 0,
        child: Column(
          children: [
            Container(
              key: key,
              width: node,
              height: node,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? NightColors.jade : Colors.white,
                border: Border.all(color: done ? NightColors.jade : const Color(0xFFFFC21A), width: 3),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2))],
              ),
              alignment: Alignment.center,
              child: done ? const Icon(Icons.check_rounded, color: Colors.white, size: 26) : icon,
            ),
            const SizedBox(height: 3),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const QIcon(QSvg.star, size: 12),
                Text(' $target',
                    style: const TextStyle(color: NightColors.ink, fontSize: 12, fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: w,
      height: 64,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: node / 2 - 6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: stars / max,
                minHeight: 12,
                backgroundColor: const Color(0xFFE8DCCB),
                color: const Color(0xFFFFC21A),
              ),
            ),
          ),
          milestone(
              const ValueKey('stars_reward_10'), ten.target, CoinText('🪙', style: const TextStyle(fontSize: 20))),
          milestone(const ValueKey('stars_reward_all'), all.target,
              SizedBox(height: 28, child: CardBack(skin: skinById(all.skinId!), width: 21))),
        ],
      ),
    );
  }

  /// 左上角的總星數膠囊，點了看說明。
  Widget _starsChip() => GestureDetector(
      key: const ValueKey('stars_chip'),
      onTap: _showStarsInfo,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 5, 14, 5),
        decoration: const ShapeDecoration(
          color: QColors.chip,
          shape: StadiumBorder(side: BorderSide(color: QColors.chipBorder, width: 2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const QIcon(QSvg.star, size: 20),
            const SizedBox(width: 6),
            Text(
              '${_store.totalStars} / ${levels.length * 3}',
              key: const ValueKey('total_stars'),
              style: const TextStyle(color: QColors.text, fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ));

  /// 首頁的木板方塊按鈕；dot 表示有獎勵可以領。
  Widget _tile(double k, String key, String image, String label, VoidCallback onTap, {bool dot = false}) => Expanded(
        child: HomeTile(
            buttonKey: key, image: image, label: label, onTap: onTap, dot: dot, seed: key.hashCode, height: 84 * k),
      );
}

/// 首頁中間的主視覺：圓章招牌、副標題，下面一團小吃貼紙圍著珍珠奶茶卡片，背後是模糊的夜市街景。
class _Hero extends StatelessWidget {
  const _Hero();

  static String _image(String id) => foods.firstWhere((f) => f.id == id).image!;

  /// 小吃圖，可以加一張閉眼微笑的小臉。
  static Widget _food(String id, double size, {Offset? face, double faceWidth = 0}) {
    final image = Image.asset(_image(id), width: size, height: size, excludeFromSemantics: true);
    if (face == null) return image;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        image,
        Positioned(left: face.dx, top: face.dy, child: QIcon(QSvg.face, size: faceWidth, height: faceWidth / 2)),
      ],
    );
  }

  static Widget _sparkle(double left, double top, double size) =>
      Positioned(left: left, top: top, child: Sparkle(size: size));

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(child: _Street()),
        // 招牌和貼紙撐滿中間（最多是設計稿的 0.98 倍，跟下面的按鈕各佔一半）；小螢幕時整塊等比縮小
        LayoutBuilder(
          builder: (context, c) => OverflowBox(
            maxWidth: min(c.maxWidth + 36, 354 * 0.98),
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: 354,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _sparkle(4, 16, 14),
                    _sparkle(336, 2, 18),
                    _sparkle(22, 90, 10),
                    _sparkle(342, 80, 12),
                    _sparkle(72, 4, 10),
                    _sparkle(318, 112, 9),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 18),
                        SignboardTitle(key: const ValueKey('home_title'), text: l10n.home15),
                        const SizedBox(height: 14),
                        Text(
                          l10n.home16,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: QColors.subtitle, fontSize: 15, letterSpacing: 1),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(width: 354, height: 212, child: _stickers()),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stickers() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 8,
          top: 20,
          child: FoodSticker(size: 100, child: _food('chicken_cutlet', 72, face: const Offset(18, 36), faceWidth: 36)),
        ),
        Positioned(left: 34, top: 126, child: FoodSticker(size: 82, child: _food('xiaolongbao', 58))),
        Positioned(right: 6, top: 14, child: FoodSticker(size: 100, child: _food('grilled_squid', 72))),
        Positioned(right: 34, top: 124, child: FoodSticker(size: 80, child: _food('tanghulu', 54))),
        // 中間的珍珠奶茶卡片，微微歪一邊
        Positioned(
          left: 118,
          top: 4,
          child: Transform.rotate(
            angle: -4 * pi / 180,
            child: Container(
              width: 118,
              height: 172,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFFF8EA), Color(0xFFF4E6CB)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Color(0x8C000000), blurRadius: 22, offset: Offset(0, 10)),
                  BoxShadow(color: Color(0x33FFAA50), blurRadius: 24),
                ],
              ),
              child: CustomPaint(
                painter: DashedBorderPainter(radius: 11),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _food('bubble_tea', 88, face: const Offset(29, 42), faceWidth: 30),
                    const SizedBox(height: 6),
                    Text(
                      l10n.home17,
                      style: const TextStyle(color: Color(0xFF3A2418), fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // 貼住卡片上緣的紅色紙膠帶
        const Positioned(
          left: 154,
          top: -4,
          child: WashiTape(width: 46, height: 16, angle: 3, color: Color(0xD9E26056)),
        ),
        _sparkle(150, 188, 14),
        _sparkle(290, 0, 12),
        _sparkle(52, 8, 10),
      ],
    );
  }
}

/// 招牌後面模糊的夜市街景：兩側攤位、暖色窗光和幾顆散景燈。
class _Street extends StatelessWidget {
  const _Street();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: LayoutBuilder(builder: (context, c) {
          final top = c.maxHeight * 0.42;
          final h = c.maxHeight - top;
          Widget box(double? left, double? right, double t, double w, double hh, Color color, double r) => Positioned(
                left: left,
                right: right,
                top: t,
                width: w,
                height: hh,
                child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(r))),
              );
          return ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // 中間的暖光
                Positioned(
                  left: c.maxWidth * 0.12,
                  right: c.maxWidth * 0.12,
                  top: top - h * 0.1,
                  height: h,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0, 0.4),
                        colors: [Color(0x47FFAA64), Color(0x00FFAA64)],
                      ),
                    ),
                  ),
                ),
                box(-28, null, top, 90, h, const Color(0xFF3A2840), 6),
                box(-18, null, top + h * 0.35, 70, 40, const Color(0x59FFAA5A), 4),
                box(null, -28, top, 90, h, const Color(0xFF3A2840), 6),
                box(null, -18, top + h * 0.35, 70, 40, const Color(0x59FFAA5A), 4),
                // 散景燈
                box(-4, null, top - 12, 22, 28, const Color(0xBFFF6E3C), 14),
                box(40, null, top + 10, 16, 20, const Color(0x99FF6E3C), 10),
                box(null, -4, top - 12, 22, 28, const Color(0xBFFF6E3C), 14),
                box(null, 40, top + 10, 16, 20, const Color(0x99FF6E3C), 10),
              ],
            ),
          );
        }),
      ),
    );
  }
}
