import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../game/night_market_data.dart';
import '../services/ad_service.dart';
import '../services/leaderboard_service.dart';
import '../services/reminder_service.dart';
import '../services/progress_store.dart';
import '../services/purchase_service.dart';
import '../services/sound_service.dart';
import '../services/review_service.dart';
import '../theme.dart';
import '../widgets/game_widgets.dart';
import '../widgets/home_buttons.dart';
import '../widgets/lanterns.dart';
import '../widgets/night_scaffold.dart';
import '../widgets/q_home_art.dart';
import 'achievements_screen.dart';
import 'daily_screen.dart';
import 'endless_screen.dart';
import 'food_guide_screen.dart';
import 'game_screen.dart';
import 'how_to_play_screen.dart';
import 'level_select_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import '../l10n/l10n.dart';

/// 首頁：夜市大胃王（大按鈕）、每日挑戰和夜市走透透（並排半寬，走透透先進選擇夜市再開始闖關）、卡背商店、每日任務、成就、圖鑑、玩法說明、設定。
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
    this.reminders,
    this.reviews,
  });

  /// 評分提示（傳給遊戲畫面和每日任務）。
  final ReviewPrompter? reviews;

  /// 每日提醒（設定頁開關、第一次簽到後詢問）。
  final ReminderService? reminders;

  /// 排行榜（iPhone 是 Game Center，Android 之後接 Google Play 遊戲服務）。
  final LeaderboardService leaderboards;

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

  /// 最新解鎖的那一攤。
  int get _latestLevel => _store.unlocked.clamp(1, levels.length) - 1;

  /// 打開下一頁，回來時重新整理（金幣、星數、卡背可能變了）。
  Future<void> _open(Widget page) async {
    widget.sounds.play(Sfx.flip);
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) setState(() {});
  }

  GameScreen _game(int level) => GameScreen(
        levelIndex: level,
        store: _store,
        ads: widget.ads,
        sounds: widget.sounds,
        random: widget.random,
        previewSeconds: widget.previewSeconds,
        purchases: _purchases,
        reviews: widget.reviews,
      );

  Future<void> _openEndless({bool daily = false}) => _open(EndlessScreen(
        store: _store,
        ads: widget.ads,
        sounds: widget.sounds,
        // 每日挑戰用當天的種子，不吃外面給的亂數
        random: daily ? null : widget.random,
        previewSeconds: widget.previewSeconds,
        purchases: _purchases,
        dailyChallenge: daily,
        leaderboards: widget.leaderboards,
        reviews: widget.reviews,
      ));

  @override
  Widget build(BuildContext context) {
    final latest = levels[_latestLevel];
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
                  _starsChip(),
                  const SizedBox(width: 8),
                  // 金幣很多、小螢幕放不下時整組等比縮小，不會跑版
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 金幣旁的「＋」直接打開商店的儲值分頁
                          CoinBadge(
                            coins: _store.coins,
                            topUpLabel: _purchases.open ? l10n.home01 : l10n.home02,
                            onTopUp: () => _open(ShopScreen(
                              store: _store,
                              sounds: widget.sounds,
                              purchases: _purchases,
                              initialTab: ShopScreen.topUpTab,
                              ads: widget.ads,
                            )),
                          ),
                          // 排行榜：iPhone 才有（Game Center），Android 還沒接所以不顯示
                          if (widget.leaderboards.available) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              key: const ValueKey('home_leaderboard'),
                              tooltip: l10n.home18,
                              onPressed: widget.leaderboards.showAll,
                              color: NightColors.glow,
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.leaderboard_rounded),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const Expanded(child: _Hero()),
              // 上半部招牌和小吃卡片、下半部按鈕區，各佔一半高度
              const SizedBox(height: 8),
              Expanded(child: LayoutBuilder(builder: (context, c) => _buttons(c.maxHeight, latest.name))),
            ],
          ),
        ),
      ),
    );
  }

  /// 下半部按鈕區：依分到的高度等比調整每個按鈕的高度（寬度維持滿版），內容一起縮放。
  Widget _buttons(double height, String latestName) {
    // 連續天數小木牌要的高度不縮放，其餘按設計稿的高度（招牌 96、橫幅 72、木板 84 和間距）等比縮放
    final tagGap = _store.dailyStreak > 0 ? 42.0 : 16.0;
    const design = 96 + 72 + 14 + 84 + 12 + 84;
    final k = ((height - tagGap) / design).clamp(0.4, 1.25);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EndlessSign(
          title: EndlessScreen.title,
          subtitle: _store.endlessBest > 0 ? l10n.home03(_store.endlessBest) : l10n.home04,
          go: l10n.home19,
          onTap: _openEndless,
          height: 96 * k,
        ),
        // 每日挑戰的連續天數：小木牌掛在大胃王招牌下面
        SizedBox(
          height: tagGap,
          child: _store.dailyStreak > 0
              ? Align(
                  alignment: Alignment.topCenter,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child:
                        HangingTag(key: const ValueKey('daily_challenge_badge'), text: l10n.home20(_store.dailyStreak)),
                  ),
                )
              : null,
        ),
        // 每日挑戰和走透透並排半寬的票券橫幅
        Row(
          children: [
            // 一天只能玩一次：玩過就變暗，點了提示明天再來
            Expanded(
              child: ModeBanner(
                buttonKey: 'daily_challenge',
                titleSpacing: 12,
                image: HomeArt.dart,
                title: EndlessScreen.dailyTitle,
                subtitle: _store.dailyChallengePlayed ? l10n.home05(_store.dailyChallengeBest) : _store.dailyRule.title,
                onTap: _store.dailyChallengePlayed ? _dailyDone : () => _openEndless(daily: true),
                colors: BannerColors.red,
                dot: !_store.dailyChallengePlayed,
                dim: _store.dailyChallengePlayed,
                height: 72 * k,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ModeBanner(
                buttonKey: 'start',
                image: HomeArt.map,
                title: l10n.home06,
                subtitle: l10n.home07(_latestLevel + 1, latestName),
                // 先到選擇夜市的列表，選好一攤才開始
                onTap: () => _open(LevelSelectScreen(store: _store, sounds: widget.sounds, gameBuilder: _game)),
                colors: BannerColors.green,
                height: 72 * k,
              ),
            ),
          ],
        ),
        SizedBox(height: 14 * k),
        Row(
          children: [
            _tile(k, 'shop', HomeArt.stall, l10n.home08,
                () => _open(ShopScreen(store: _store, sounds: widget.sounds, purchases: _purchases, ads: widget.ads))),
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
            _tile(k, 'achievements', HomeArt.trophy, l10n.home10,
                () => _open(AchievementsScreen(store: _store, sounds: widget.sounds)),
                dot: _store.hasClaimableAchievement),
          ],
        ),
        SizedBox(height: 12 * k),
        Row(
          children: [
            _tile(k, 'guide', HomeArt.book, l10n.home11, () => _open(FoodGuideScreen(store: _store))),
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
      ],
    );
  }

  /// 左上角的總星數膠囊。
  Widget _starsChip() => Container(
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
      );

  /// 今天的每日挑戰已經玩過了。
  void _dailyDone() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.home14),
        duration: Duration(seconds: 2),
      ));
  }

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
