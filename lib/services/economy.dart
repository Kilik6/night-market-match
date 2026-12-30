import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// 金幣從哪裡來（Firebase 報表裡的 source）。
enum CoinSource {
  tour,
  endless,
  dailyChallenge,
  mission,
  dailyChest,
  checkIn,
  achievement,
  wheel,
  shopAd,
  stall,
  goldfish,
  balloons,
  rings,
  pinball,
  starterPack,
  monthCard,
  adFreeBonus,
  coinPack,
  rival,
  stallEvent,
  stallOrder,
}

/// 遊戲經濟統計：金幣怎麼賺、怎麼花，以及玩家目前的狀況，送到 Firebase Analytics。
///
/// 只有呼叫過 [init] 才會送（正式版的 main 會呼叫）；測試和 debug 版什麼都不做。
/// 測試可以用 [debugSink] 接住事件。不收集廣告識別碼（iOS 用不含 IDFA 的版本，Android 關掉 AD_ID 收集）。
class Economy {
  Economy._();

  static const currency = 'coins';

  static FirebaseAnalytics? _analytics;

  /// 測試用：設定後事件會交給它（名稱、參數），不送 Firebase。
  @visibleForTesting
  static void Function(String name, Map<String, Object> params)? debugSink;

  static bool get enabled => _analytics != null || debugSink != null;

  /// 開始送統計（Firebase 還沒初始化會先初始化）。
  static Future<void> init() async {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    final analytics = FirebaseAnalytics.instance;
    await analytics.setAnalyticsCollectionEnabled(true);
    _analytics = analytics;
  }

  /// 賺到金幣；[ad] 是看廣告多拿的（雙倍）。
  static void earn(CoinSource source, int amount, {bool ad = false}) {
    if (amount <= 0 || !enabled) return;
    final params = <String, Object>{'source': _name(source), 'ad': ad ? 1 : 0};
    _send('earn_virtual_currency', {'virtual_currency_name': currency, 'value': amount, ...params},
        (a) => a.logEarnVirtualCurrency(virtualCurrencyName: currency, value: amount, parameters: params));
  }

  /// 花掉金幣買了 [item]（例如 item_hourglass、gear_abacus_2、stall_level_3）。
  static void spend(String item, int amount) {
    if (amount <= 0 || !enabled) return;
    _send('spend_virtual_currency', {'virtual_currency_name': currency, 'value': amount, 'item_name': item},
        (a) => a.logSpendVirtualCurrency(itemName: item, virtualCurrencyName: currency, value: amount));
  }

  /// 新手導覽：begin（第一次看到）、complete（走完）、skip（跳過），用 Google 建議的教學事件。
  ///
  /// [step] 是走到哪一步（[ProgressStore.noteTutorialStep] 記的最後一步），看玩家在哪裡跳過或結束。
  static void tutorial(String stage, {String? step}) {
    if (!enabled) return;
    final name =
        switch (stage) { 'begin' => 'tutorial_begin', 'complete' => 'tutorial_complete', _ => 'tutorial_skip' };
    final params = <String, Object>{if (step != null) 'step': step};
    _send(
        name,
        params,
        (a) => switch (stage) {
              'begin' => a.logTutorialBegin(parameters: params.isEmpty ? null : params),
              'complete' => a.logTutorialComplete(parameters: params.isEmpty ? null : params),
              _ => a.logEvent(name: 'tutorial_skip', parameters: params.isEmpty ? null : params),
            });
  }

  /// 開遊戲時記一次目前狀況：金幣存量、攤位（含食材剩幾份）、走透透過了幾攤、裝備、卡背，
  /// 也設成使用者屬性方便分群。
  static void snapshot({
    required int coins,
    required bool stallOpened,
    required int stallLevel,
    required int stallDishes,
    required int stallStock,
    required int stallStockMax,
    required int tourCleared,
    required int gearLevels,
    required int skins,
  }) {
    if (!enabled) return;
    final params = <String, Object>{
      'coins': coins,
      'stall_level': stallOpened ? stallLevel : 0,
      'stall_dishes': stallOpened ? stallDishes : 0,
      // 還沒開張沒有食材，不送（免得被當成「賣光」）
      if (stallOpened) 'stall_stock': stallStock,
      if (stallOpened) 'stall_stock_max': stallStockMax,
      'tour_cleared': tourCleared,
      'gear_levels': gearLevels,
      'skins': skins,
    };
    _send('economy_snapshot', params, (a) async {
      await a.logEvent(name: 'economy_snapshot', parameters: params);
      await a.setUserProperty(name: 'coins_range', value: coinsRange(coins));
      await a.setUserProperty(name: 'stall_level', value: '${stallOpened ? stallLevel : 0}');
      await a.setUserProperty(name: 'tour_cleared', value: '$tourCleared');
      await a.setUserProperty(name: 'stall_stock', value: stallOpened ? stockRange(stallStock, stallStockMax) : 'closed');
    });
  }

  /// 食材剩多少，分成幾段給使用者屬性（數字太散不好分群）：賣光、1/4 以下、一半以下、一半以上、滿的。
  static String stockRange(int stock, int max) {
    if (stock <= 0) return 'empty';
    if (stock >= max) return 'full';
    if (stock * 4 <= max) return 'low';
    if (stock * 2 <= max) return 'half';
    return 'most';
  }

  /// 一般事件（參數只能是數字或字串）。不記玩家名字、攤位名稱這類個人資料。
  static void event(String name, [Map<String, Object> params = const {}]) {
    if (!enabled) return;
    _send(name, params, (a) => a.logEvent(name: name, parameters: params.isEmpty ? null : params));
  }

  /// 開始一局：[mode] 是 tour／endless／daily／goldfish，走透透再帶第幾攤 [level]（從 1 開始）。
  static void levelStart(String mode, {int? level}) {
    if (!enabled) return;
    final name = level == null ? mode : '${mode}_$level';
    final params = <String, Object>{'level_name': name, 'mode': mode, if (level != null) 'level': level};
    _send('level_start', params, (a) => a.logLevelStart(levelName: name, parameters: params));
  }

  /// 一局結束：[success] 過關（走透透）或正常玩完（其他玩法）；[revived] 有沒有看廣告續命。
  static void levelEnd(String mode,
      {required bool success, int? level, int? stars, int? score, bool revived = false, bool quit = false}) {
    if (!enabled) return;
    final name = level == null ? mode : '${mode}_$level';
    final params = <String, Object>{
      'level_name': name,
      'mode': mode,
      'success': success ? 1 : 0,
      if (level != null) 'level': level,
      if (stars != null) 'stars': stars,
      if (score != null) 'score': score,
      'revived': revived ? 1 : 0,
      'quit': quit ? 1 : 0,
    };
    _send('level_end', params, (a) => a.logLevelEnd(levelName: name, success: success ? 1 : 0, parameters: params));
  }

  /// 打開哪一頁（Firebase 報表的「畫面」）。
  static void screen(String name) {
    if (!enabled) return;
    _send('screen_view', {'screen_name': name}, (a) => a.logScreenView(screenName: name, screenClass: name));
  }

  /// 金幣存量分組（使用者屬性只能是字串）。
  static String coinsRange(int coins) => switch (coins) {
        < 1000 => '0-999',
        < 5000 => '1k-5k',
        < 20000 => '5k-20k',
        < 50000 => '20k-50k',
        _ => '50k+',
      };

  static String _name(CoinSource s) => switch (s) {
        CoinSource.dailyChallenge => 'daily_challenge',
        CoinSource.dailyChest => 'daily_chest',
        CoinSource.checkIn => 'check_in',
        CoinSource.shopAd => 'shop_ad',
        CoinSource.starterPack => 'starter_pack',
        CoinSource.monthCard => 'month_card',
        CoinSource.adFreeBonus => 'ad_free_bonus',
        CoinSource.coinPack => 'coin_pack',
        CoinSource.stallEvent => 'stall_event',
        CoinSource.stallOrder => 'stall_order',
        _ => s.name,
      };

  static void _send(String name, Map<String, Object> params, Future<void> Function(FirebaseAnalytics) log) {
    final sink = debugSink;
    if (sink != null) return sink(name, params);
    final a = _analytics;
    if (a == null) return;
    // 統計失敗不影響遊戲
    log(a).catchError((Object _) {});
  }
}
