import 'package:flutter/material.dart';

import '../game/collections.dart';
import '../game/goldfish_game.dart';
import '../game/night_market_data.dart';
import '../services/progress_store.dart';
import '../theme.dart';
import '../widgets/coin.dart';
import '../widgets/food_icon.dart';
import '../widgets/goldfish_art.dart';
import '../widgets/night_scaffold.dart';
import '../l10n/l10n.dart';
import 'goldfish_screen.dart' show fishName;

/// 圖鑑：三個分頁。小吃（配對過的會收錄）、金魚（撈到過的會收錄）、金幣（累計賺過的金幣到門檻就收錄）。
/// 收錄的點開看介紹。
class FoodGuideScreen extends StatefulWidget {
  const FoodGuideScreen({super.key, required this.store});

  final ProgressStore store;

  @override
  State<FoodGuideScreen> createState() => _FoodGuideScreenState();
}

class _FoodGuideScreenState extends State<FoodGuideScreen> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this)..addListener(_onTab);

  ProgressStore get store => widget.store;

  void _onTab() {
    if (!_tabs.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  String get _title {
    switch (_tabs.index) {
      case 1:
        return l10n.guide04(FishKind.values.where((k) => store.fishCaught(k) > 0).length, FishKind.values.length);
      case 2:
        return l10n.guide05(coinTreasures.where((t) => store.coinsEarned >= t.target).length, coinTreasures.length);
      default:
        return l10n.foodGuide02(store.discoveredFoods.length, allFoods.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NightScaffold(
      title: _title,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Container(
              decoration: BoxDecoration(
                color: NightColors.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: NightColors.cardBorder, width: 2),
              ),
              child: TabBar(
                controller: _tabs,
                indicator: BoxDecoration(color: NightColors.glow, borderRadius: BorderRadius.circular(11)),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: NightColors.ink,
                unselectedLabelColor: NightColors.mist,
                labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                tabs: [
                  Tab(key: const ValueKey('guide_tab_food'), height: 38, text: l10n.guide01),
                  Tab(key: const ValueKey('guide_tab_fish'), height: 38, text: l10n.guide02),
                  Tab(key: const ValueKey('guide_tab_coins'), height: 38, text: l10n.guide03),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _FoodTab(store: store, onChanged: () => setState(() {})),
                _FishTab(store: store),
                _CoinTab(store: store)
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 介紹視窗：大圖（點了全螢幕、可以兩指放大）、名稱、介紹、（可選）一行數字。
/// [art] 給尺寸畫出圖案（小吃圖、金魚、金幣）。
void _showEntry(BuildContext context,
    {required Widget Function(double size) art, required String name, required String body, String? note}) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: NightColors.paper,
      title: Text(name,
          textAlign: TextAlign.center, style: const TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: GestureDetector(
              key: const ValueKey('entry_art'),
              onTap: () => _showArtFull(context, art),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox.square(dimension: 170, child: Center(child: art(170))),
                  // 右下角放大鏡：提示可以點開看大圖
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: NightColors.ink.withValues(alpha: 0.75),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.zoom_in_rounded, size: 18, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(body, style: const TextStyle(color: NightColors.ink, height: 1.6)),
          if (note != null) ...[
            const SizedBox(height: 10),
            CoinText(note, style: const TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.foodGuide01, style: TextStyle(color: NightColors.ink)),
        ),
      ],
    ),
  );
}

/// 全螢幕看大圖：深色底，兩指可以放大到 4 倍，點一下關閉。
void _showArtFull(BuildContext context, Widget Function(double size) art) {
  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.88),
    builder: (context) {
      final side = MediaQuery.sizeOf(context).shortestSide * 0.9;
      return GestureDetector(
        key: const ValueKey('entry_art_full'),
        onTap: () => Navigator.of(context).pop(),
        child: InteractiveViewer(
          maxScale: 4,
          child: Center(child: SizedBox.square(dimension: side, child: Center(child: art(side)))),
        ),
      );
    },
  );
}

/// 一格：收錄了是紙色底＋圖示＋名稱，沒收錄是暗色底＋問號＋[lockedText]。
Widget _tile({
  required Key key,
  required bool found,
  required Widget icon,
  required String name,
  required String lockedText,
  String? sub,
  VoidCallback? onTap,
  double iconSize = 30,
  String? tag,
}) {
  final tile = Material(
    color: found ? NightColors.paper : NightColors.card,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16), side: const BorderSide(color: NightColors.cardBorder, width: 2)),
    child: InkWell(
      key: key,
      borderRadius: BorderRadius.circular(10),
      onTap: found ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (found) icon else Text('❓', style: TextStyle(fontSize: iconSize)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: CoinText(
                found ? name : lockedText,
                style: TextStyle(
                  color: found ? NightColors.ink : NightColors.mist,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (found && sub != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(sub,
                    style: const TextStyle(color: NightColors.ink, fontSize: 11, fontWeight: FontWeight.w600)),
              ),
          ],
        ),
      ),
    ),
  );
  if (tag == null) return tile;
  // 右上角小標籤：稀有、季節限定
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(child: tile),
      Positioned(
        top: -5,
        right: -3,
        child: IgnorePointer(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: NightColors.lantern, borderRadius: BorderRadius.circular(8)),
            child: Text(tag, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
          ),
        ),
      ),
    ],
  );
}

String _date(int month, int day) => '$month/$day';

class _FoodTab extends StatelessWidget {
  const _FoodTab({required this.store, required this.onChanged});
  final ProgressStore store;

  /// 領了里程碑獎勵：標題和紅點要跟著更新。
  final VoidCallback onChanged;

  String? _note(Food food) {
    final markets = marketsWithSignature(food);
    if (markets.isNotEmpty) return l10n.signatureGuideNote(markets.map((l) => '${l.name}（${l.city}）').join('、'));
    final s = food.season;
    if (s != null) return l10n.foodGuideSeasonNote(_date(s.fromMonth, s.fromDay), _date(s.toMonth, s.toDay));
    return food.isRare ? l10n.foodGuideRareNote(l10n.rareEffect(food.id)) : null;
  }

  String _locked(Food food) {
    final s = food.season;
    if (s != null) return l10n.foodGuideLockedSeason(_date(s.fromMonth, s.fromDay), _date(s.toMonth, s.toDay));
    return food.isRare ? l10n.foodGuideLockedRare : l10n.foodGuide03;
  }

  Future<void> _claim(BuildContext context, FoodMilestone m) async {
    if (!await store.claimFoodMilestone(m) || !context.mounted) return;
    onChanged();
    final item = m.item == null ? '' : '＋${m.item!.emoji}${m.item!.label}';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: CoinText(l10n.foodMilestoneClaimed(m.coins, item)), duration: const Duration(seconds: 2)));
  }

  Widget _milestones(BuildContext context, int found) {
    final claimed = store.claimedFoodMilestones;
    return Container(
      key: const ValueKey('food_milestones'),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: NightColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: NightColors.cardBorder, width: 2),
      ),
      child: Column(
        children: [
          Text(l10n.foodMilestoneTitle(found, allFoods.length),
              style: const TextStyle(color: NightColors.paper, fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: found / allFoods.length,
              minHeight: 8,
              backgroundColor: NightColors.night,
              color: NightColors.glow,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final m in foodMilestones)
                Expanded(child: _milestone(context, m, found >= m.count, claimed.contains(m.count))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _milestone(BuildContext context, FoodMilestone m, bool reached, bool claimed) {
    final ready = reached && !claimed;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: ready ? NightColors.glow : (claimed ? NightColors.night : NightColors.paper.withValues(alpha: 0.15)),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              key: ValueKey('food_milestone_${m.count}'),
              borderRadius: BorderRadius.circular(10),
              onTap: ready ? () => _claim(context, m) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Column(
                  children: [
                    Text(claimed ? '✅' : (m.item?.emoji ?? '🪙'), style: const TextStyle(fontSize: 18)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('${m.count}',
                          style: TextStyle(
                              color: ready ? NightColors.ink : NightColors.mist,
                              fontSize: 12,
                              fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (ready)
            Positioned(
              key: ValueKey('food_milestone_dot_${m.count}'),
              top: -3,
              right: -2,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                    color: Colors.red, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final found = store.discoveredFoods;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverToBoxAdapter(
              child: _milestones(context, found.where((id) => allFoods.any((f) => f.id == id)).length)),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemCount: allFoods.length,
            itemBuilder: (context, i) {
              final food = allFoods[i];
              return _tile(
                key: ValueKey('food_$i'),
                found: found.contains(food.id),
                icon: FoodIcon(food: food, size: 30),
                name: food.name,
                lockedText: _locked(food),
                tag: food.isRare ? l10n.foodGuideRare : (food.isSeasonal ? l10n.foodGuideSeasonal : null),
                onTap: () => _showEntry(context,
                    art: (d) => FoodIcon(food: food, size: d / 1.75),
                    name: food.name,
                    body: food.description,
                    note: _note(food)),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FishTab extends StatelessWidget {
  const _FishTab({required this.store});
  final ProgressStore store;

  static String _about(FishKind kind) => switch (kind) {
        FishKind.red => l10n.guide08,
        FishKind.calico => l10n.guide09,
        FishKind.black => l10n.guide10,
        FishKind.gold => l10n.guide11,
        _ => l10n.fishKindAbout(kind.name),
      };

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.9,
      ),
      itemCount: FishKind.values.length,
      itemBuilder: (context, i) {
        final kind = FishKind.values[i];
        final count = store.fishCaught(kind);
        return _tile(
          key: ValueKey('guide_fish_${kind.name}'),
          found: count > 0,
          icon: FishSticker(kind, size: 72, turns: -0.25),
          iconSize: 44,
          name: fishName(kind),
          sub: l10n.guide07(count),
          lockedText: store.fishStallLevel < kind.level ? l10n.fishGuideLocked(kind.level) : l10n.guide06,
          onTap: () => _showEntry(context,
              art: (d) => FishSticker(kind, size: d, turns: -0.25),
              name: fishName(kind),
              body: _about(kind),
              note: l10n.guide12(count, kind.coins)),
        );
      },
    );
  }
}

class _CoinTab extends StatelessWidget {
  const _CoinTab({required this.store});
  final ProgressStore store;

  static String _name(CoinTreasure t) => switch (t.id) {
        'coin_scatter' => l10n.guide13,
        'coin_silver' => l10n.guide14,
        'coin_stack' => l10n.guide15,
        'coin_bag' => l10n.guide16,
        'coin_bars' => l10n.guide17,
        _ => l10n.guide18,
      };

  static String _about(CoinTreasure t) => switch (t.id) {
        'coin_scatter' => l10n.guide19,
        'coin_silver' => l10n.guide20,
        'coin_stack' => l10n.guide21,
        'coin_bag' => l10n.guide22,
        'coin_bars' => l10n.guide23,
        _ => l10n.guide24,
      };

  Widget _image(CoinTreasure t, double size) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.18),
        child: Image.asset(t.image, width: size, height: size, fit: BoxFit.cover, excludeFromSemantics: true),
      );

  @override
  Widget build(BuildContext context) {
    final earned = store.coinsEarned;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          sliver: SliverToBoxAdapter(
            child: Center(
              child: CoinText(l10n.guide26(withCommas(earned)),
                  key: const ValueKey('guide_coins_earned'),
                  style: const TextStyle(color: NightColors.mist, fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.8,
            ),
            itemCount: coinTreasures.length,
            itemBuilder: (context, i) {
              final t = coinTreasures[i];
              return _tile(
                key: ValueKey('guide_${t.id}'),
                found: earned >= t.target,
                icon: _image(t, 64),
                iconSize: 40,
                name: _name(t),
                lockedText: l10n.guide25(withCommas(t.target)),
                onTap: () => _showEntry(context,
                    art: (d) => _image(t, d * 0.8),
                    name: _name(t),
                    body: _about(t),
                    note: l10n.guide27(withCommas(t.target))),
              );
            },
          ),
        ),
      ],
    );
  }
}
