import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';
import 'items.dart';
import 'stall_decor.dart';

/// 大胃王賽季：每月一季，一律用台灣時間（UTC+8）算，改手機時區或時間不會跨季。
/// 分數規則跟大胃王最高分一樣（道具、喝酸梅湯都算），只是每月從 0 開始。
/// 這個月的單局最高分到了門檻（[SeasonTier]）就馬上發獎。
class ScoreSeason {
  const ScoreSeason({required this.id, this.decor, this.skinId});

  /// 「2027-01」這種格式，也是存檔的 key，上架後不要改。
  final String id;

  /// 本季限定燈串（10 萬分）；暖身賽沒有，就沒有這個門檻。
  final StallDecor? decor;

  /// 本季限定卡背（20 萬分）；暖身賽沒有，就沒有這個門檻。
  final String? skinId;

  /// 這一季有哪些門檻（暖身賽只有遊戲券和道具）。
  List<SeasonTier> get tiers => [
        for (final t in SeasonTier.values)
          if ((t != SeasonTier.decor || decor != null) && (t != SeasonTier.skin || skinId != null)) t
      ];

  int get year => int.parse(id.substring(0, 4));
  int get month => int.parse(id.substring(5));

  /// 「1 月新春賽季」。
  String get title => l10n.seasonTitle(month, l10n.seasonTheme('y${id.replaceAll('-', 'm')}'));

  /// 賽季結束的時間點（下個月 1 日 00:00 台灣時間）。
  DateTime get endsAt => DateTime.utc(year, month + 1).subtract(seasonUtcOffset);

  /// 已經定好內容的賽季；沒有列在這裡的月份就沒有賽季（門檻、公告都不顯示）。
  static const _defaults = [
    // 12 月暖身賽：只送遊戲券和道具，1 月整個月冠軍攤位擺這一季的第 1 名
    ScoreSeason(id: '2026-12'),
    ScoreSeason(id: '2027-01', decor: StallDecor.lightsNewYear, skinId: 'season_2027_01'),
    ScoreSeason(id: '2027-02', decor: StallDecor.lightsLanternFestival, skinId: 'season_2027_02'),
  ];

  /// 測試可以換掉。
  @visibleForTesting
  static List<ScoreSeason>? debugSeasons;

  static List<ScoreSeason> get all => debugSeasons ?? _defaults;

  /// [now] 這一刻是哪一季，沒有就是 null。
  static ScoreSeason? at(DateTime now) {
    final id = seasonIdAt(now);
    return all.where((s) => s.id == id).firstOrNull;
  }

  /// [now] 之前最近結束的一季（冠軍攤位擺的是這一季的第 1 名），還沒有結束的賽季是 null。
  static ScoreSeason? lastEnded(DateTime now) {
    final ended = [for (final s in all) if (!s.endsAt.isAfter(now)) s]..sort((a, b) => a.id.compareTo(b.id));
    return ended.lastOrNull;
  }

  /// 這款卡背是哪一季的限定，不是限定就是 null。
  static ScoreSeason? ofSkin(String skinId) => all.where((s) => s.skinId == skinId).firstOrNull;

  /// 這件裝潢是哪一季的限定，不是限定就是 null。
  static ScoreSeason? ofDecor(StallDecor decor) => all.where((s) => s.decor == decor).firstOrNull;
}

const seasonUtcOffset = Duration(hours: 8);

/// [now] 在台灣是幾年幾月：「2027-01」。
String seasonIdAt(DateTime now) {
  final tw = now.toUtc().add(seasonUtcOffset);
  return '${tw.year}-${tw.month.toString().padLeft(2, '0')}';
}

/// 賽季門檻：本季單局最高分達到 [score] 就發獎。
enum SeasonTier {
  tickets(10000),
  items(50000),
  decor(100000),
  skin(200000);

  const SeasonTier(this.score);

  final int score;

  static const ticketCount = 2;
  static const itemCount = 2;

  /// 1 萬分的遊戲券、5 萬分的道具各送什麼。
  static const rewardItems = [ItemType.magnifier, ItemType.charm];

  /// 「遊戲券 ×2」這樣的獎勵說明。
  String reward(ScoreSeason season) => switch (this) {
        SeasonTier.tickets => l10n.seasonRewardTickets(ticketCount),
        SeasonTier.items => l10n.seasonRewardItems(itemCount),
        SeasonTier.decor => l10n.seasonRewardDecor(season.decor?.label ?? ''),
        SeasonTier.skin => l10n.seasonRewardSkin,
      };
}
