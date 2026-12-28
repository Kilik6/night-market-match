import 'dart:math';

import 'package:flutter/material.dart';

import '../game/card_skins.dart';
import '../game/season.dart';
import '../l10n/l10n.dart';
import '../services/progress_store.dart';
import '../theme.dart';
import 'card_widget.dart';
import 'coin.dart';
import 'market_dialog.dart';

/// 賽季說明：倒數、本季最高分、本季的門檻（拿到的打勾）、離下一個還差多少。
/// [intro] 是每季第一次開遊戲時的開季公告（標題換成「1 月新春賽季開始！」）。
/// 有給 [onBoard] 時多一個「看排行榜」，按了關掉視窗再呼叫。
Future<void> showSeasonInfo(BuildContext context, ProgressStore store, {bool intro = false, VoidCallback? onBoard}) {
  final season = store.season;
  if (season == null) return Future.value();
  final best = store.seasonBest(season);
  final next = store.nextSeasonTier(season);
  final left = season.endsAt.difference(store.now);
  final days = max(0, left.inDays), hours = max(0, left.inHours - left.inDays * 24);
  const ink = TextStyle(color: NightColors.ink, fontSize: 13, fontWeight: FontWeight.w800);
  return showMarketDialog(
    context,
    key: ValueKey(intro ? 'season_intro' : 'season_info'),
    width: 312,
    buttonKey: const ValueKey('season_info_ok'),
    buttonText: l10n.seasonOk,
    title: Text(intro ? l10n.seasonIntroTitle(season.title) : season.title, textAlign: TextAlign.center),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            key: const ValueKey('season_info_ends'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(color: NightColors.lantern, borderRadius: BorderRadius.circular(10)),
            child: Text(days > 0 ? l10n.seasonEndsIn(days, hours) : l10n.seasonEndsInHours(max(1, hours)),
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
          ),
        ),
        const SizedBox(height: 6),
        Text(l10n.seasonBest(best),
            key: const ValueKey('season_info_best'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: NightColors.ink, fontSize: 17, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        SeasonProgress(season: season, store: store),
        const SizedBox(height: 8),
        CoinText(
          next == null ? l10n.seasonAllDone : l10n.seasonNext(next.score - best, next.reward(season)),
          key: const ValueKey('season_info_next'),
          textAlign: TextAlign.center,
          style: ink,
        ),
        const SizedBox(height: 2),
        Text(l10n.seasonHow,
            textAlign: TextAlign.center,
            style: const TextStyle(color: NightColors.ink, fontSize: 12, fontWeight: FontWeight.w600)),
        if (onBoard != null)
          Builder(
            builder: (dialog) => TextButton(
              key: const ValueKey('season_info_board'),
              onPressed: () {
                Navigator.of(dialog).pop();
                onBoard();
              },
              child: Text('${l10n.seasonBoardOpen} ›',
                  style: const TextStyle(color: NightColors.lantern, fontSize: 15, fontWeight: FontWeight.w900)),
            ),
          ),
      ],
    ),
  );
}

/// 本季的門檻（一般四個，暖身賽兩個）排成一條進度條：每一格是獎勵圖示，下面寫分數，拿到的打勾。
class SeasonProgress extends StatelessWidget {
  const SeasonProgress({super.key, required this.season, required this.store});

  final ScoreSeason season;
  final ProgressStore store;

  static const width = 268.0;
  static const node = 46.0;

  /// 門檻之間等距排，最高分換算成進度條長度（第一格前面也算一段）。
  double _fraction(int best) {
    final tiers = season.tiers;
    var prev = 0;
    for (var i = 0; i < tiers.length; i++) {
      final t = tiers[i].score;
      if (best < t) return (i + (best - prev) / (t - prev)) / tiers.length;
      prev = t;
    }
    return 1;
  }

  Widget _icon(SeasonTier t) => switch (t) {
        SeasonTier.tickets => const Text('🎟️', style: TextStyle(fontSize: 20)),
        SeasonTier.items => const Text('🔍', style: TextStyle(fontSize: 20)),
        // 燈串很扁，只截中間兩三顆燈籠放大
        SeasonTier.decor => SizedBox.square(
            dimension: node - 10,
            child: Image.asset(season.decor!.image, fit: BoxFit.cover, excludeFromSemantics: true),
          ),
        SeasonTier.skin => SizedBox(width: 21, height: 28, child: CardBack(skin: skinById(season.skinId!), width: 21)),
      };

  @override
  Widget build(BuildContext context) {
    final best = store.seasonBest(season);
    final claimed = store.seasonClaimed(season);
    final tiers = season.tiers;
    return Center(
      child: SizedBox(
        width: width,
        height: 70,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 軌道：深褐描邊的米色槽，拿到的部分是金色
            Positioned(
              left: 0,
              right: 0,
              top: node / 2 - 8,
              child: Container(
                height: 16,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8DCCB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF8A5A2B), width: 2),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 2, offset: Offset(0, 1))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: _fraction(best),
                      heightFactor: 1,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFFFE68A), Color(0xFFFFC21A), Color(0xFFE09A10)],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            for (final (i, t) in tiers.indexed)
              Positioned(
                left: width * (i + 1) / tiers.length - node,
                top: 0,
                width: node,
                child: Column(
                  children: [
                    // 金框圓章：外圈金色漸層、裡面米白底放獎勵圖示
                    Container(
                      key: ValueKey('season_tier_${t.name}'),
                      width: node,
                      height: node,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFFE9A0), Color(0xFFF0B429), Color(0xFFB87A12)],
                        ),
                        border: Border.all(
                            color: claimed.contains(t) ? NightColors.jade : const Color(0xFF7A4A12), width: 2),
                        boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 4, offset: Offset(0, 2))],
                      ),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(colors: [Color(0xFFFFFBEF), Color(0xFFF6E6C4)]),
                          border: Border.all(color: const Color(0xFFB87A12), width: 1.2),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            ClipOval(child: _icon(t)),
                            if (claimed.contains(t))
                              const Positioned(
                                right: -11,
                                bottom: -11,
                                child: Icon(Icons.check_circle_rounded, color: NightColors.jade, size: 20),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l10n.seasonTierScore(t.score ~/ 10000),
                          style: const TextStyle(color: NightColors.ink, fontSize: 13, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
