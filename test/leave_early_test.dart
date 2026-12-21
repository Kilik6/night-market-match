// 1.0.14：過關／收攤瞬間離開、切到背景、連點、遊戲券退回、每日提醒、儲值重新載入。
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:night_market_match/game/cutlet_flavor.dart';
import 'package:night_market_match/screens/endless_screen.dart';
import 'package:night_market_match/screens/game_launcher.dart';
import 'package:night_market_match/screens/game_screen.dart';
import 'package:night_market_match/screens/goldfish_screen.dart';
import 'package:night_market_match/screens/settings_screen.dart';
import 'package:night_market_match/screens/stall_screen.dart';
import 'package:night_market_match/services/leaderboard_service.dart';
import 'package:night_market_match/services/progress_store.dart';
import 'package:night_market_match/services/purchase_service.dart';
import 'package:night_market_match/services/reminder_service.dart';
import 'package:night_market_match/services/store_purchase_service.dart';
import 'package:night_market_match/widgets/card_widget.dart';
import 'package:night_market_match/widgets/game_widgets.dart';
import 'package:night_market_match/widgets/play_ticket.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store_purchase_test.dart' show FakeIap, purchase;
import 'widget_test.dart' as w;

Future<ProgressStore> load([Map<String, Object> saved = const {}, DateTime Function()? clock]) async {
  SharedPreferences.setMockInitialValues({'tutorial_done': true, ...saved});
  return ProgressStore.load(clock: clock);
}

/// 一格一格推進，跟真機一樣：離開動畫播完畫面就關掉。
Future<void> run(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 16; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

Future<void> open(WidgetTester t, Widget page) async {
  t.view.physicalSize = const Size(1200, 2600);
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    home: Builder(
      builder: (c) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => page)),
          child: const Text('OPEN'),
        ),
      ),
    ),
  ));
  await t.tap(find.text('OPEN'));
  await run(t, 600);
}

Future<void> tapKey(WidgetTester t, String key) async {
  await t.tap(find.byKey(ValueKey(key)));
  await t.pump();
}

/// 把第一關全部配完（不等結算視窗）。
Future<void> solve(WidgetTester t) async {
  final m = {for (var i = 0; i < 12; i++) i: t.widget<CardWidget>(find.byKey(ValueKey('card_$i'))).food.id};
  for (final id in m.values.toSet()) {
    for (final k in m.keys.where((k) => m[k] == id)) {
      await tapKey(t, 'card_$k');
    }
  }
}

void main() {
  late w.FakeAdService ads;
  setUp(() => ads = w.FakeAdService());

  GameScreen game(ProgressStore s, {int preview = 0}) => GameScreen(
      levelIndex: 0,
      store: s,
      ads: ads,
      sounds: w.FakeSoundService(),
      random: Random(1),
      previewSeconds: preview,
      levelList: w.testLevels);
  EndlessScreen endless(ProgressStore s, {bool daily = false}) => EndlessScreen(
      store: s,
      ads: ads,
      sounds: w.FakeSoundService(),
      random: Random(3),
      previewSeconds: 0,
      dailyChallenge: daily);
  GameLauncher launcher(ProgressStore s) => GameLauncher(
      store: s,
      ads: ads,
      sounds: w.FakeSoundService(),
      purchases: const ClosedPurchaseService(),
      leaderboards: const NoLeaderboardService(),
      random: Random(1));

  group('走透透', () {
    testWidgets('過關後結算視窗還沒跳出來就按返回：成績都存好，也不會在列表上跳出視窗', (t) async {
      final s = await load();
      await open(t, game(s));
      await solve(t);
      await t.pump(const Duration(milliseconds: 300));
      await tapKey(t, 'back');
      await run(t, 3000);
      expect((s.bestStars(0), s.unlocked, s.clears, s.coins), (3, 2, 1, 240));
      expect(find.byType(ResultDialog), findsNothing);
      expect(find.text('OPEN'), findsOneWidget);
    });

    testWidgets('視窗快跳出來的那一刻離開，也不會跳在列表上', (t) async {
      final s = await load();
      await open(t, game(s));
      await solve(t);
      await run(t, 1350);
      await tapKey(t, 'back');
      await run(t, 2000);
      expect(find.byType(ResultDialog), findsNothing);
      expect(s.coins, 240);
    });

    testWidgets('過關後馬上按重新開始沒有作用，照常結算一次', (t) async {
      final s = await load();
      await open(t, game(s));
      await solve(t);
      await tapKey(t, 'restart');
      await run(t, 2500);
      expect(find.byKey(const ValueKey('confirm_restart')), findsNothing);
      expect(find.byType(ResultDialog), findsOneWidget);
      expect((s.bestStars(0), s.clears, s.perfectRuns, s.coins), (3, 1, 1, 240));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('結算視窗跳出來時金幣已經發了；看完廣告只補一份', (t) async {
      final s = await load();
      await open(t, game(s));
      await solve(t);
      await run(t, 2500);
      expect(s.coins, 240);
      await tapKey(t, 'dialog_ad');
      await run(t, 600);
      expect(s.coins, 480);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('切到背景時倒數和開局記牌都停住，回來才繼續', (t) async {
      final s = await load();
      int time() => int.parse(t.widget<Text>(find.byKey(const ValueKey('time'))).data!);
      void to(List<AppLifecycleState> states) => states.forEach(t.binding.handleAppLifecycleStateChanged);
      const out = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
      const back = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

      await open(t, game(s));
      final before = time();
      to(out);
      await t.pump(const Duration(seconds: 10));
      to(back);
      await t.pump();
      expect(time(), before);
      await t.pump(const Duration(seconds: 2));
      expect(time(), before - 2);
      await t.pumpWidget(const SizedBox());

      await open(t, game(s, preview: 3));
      to(out);
      await t.pump(const Duration(seconds: 10));
      to(back);
      await t.pump();
      expect(find.byType(PreviewHint), findsOneWidget, reason: '記牌時間沒有被用掉');
      await t.pumpWidget(const SizedBox());
    });
  });

  group('大胃王', () {
    for (final daily in [false, true]) {
      testWidgets('桌子塞滿、結算還沒跳出來就按返回：分數和金幣都存好（${daily ? '每日挑戰' : '大胃王'}）', (t) async {
        final s = await load();
        await open(t, endless(s, daily: daily));
        await w.eatEndlessPair(t);
        await w.eatEndlessPair(t);
        await w.fillEndlessTable(t, showDialog: false);
        final score = int.parse(w.endlessText(t, 'score'));
        await tapKey(t, 'back');
        await run(t, 3000);
        expect(daily ? s.dailyChallengeBest : s.endlessBest, score);
        expect(s.coins, (score / 200).round());
        expect(find.byType(ResultDialog), findsNothing);
        expect(find.text('OPEN'), findsOneWidget);
      });
    }

    testWidgets('喝酸梅湯後繼續吃，中途離開只補多賺的金幣', (t) async {
      final s = await load();
      await open(t, endless(s));
      await w.eatEndlessPair(t);
      await w.fillEndlessTable(t);
      expect(s.coins, greaterThan(0));
      await tapKey(t, 'dialog_ad');
      await run(t, 600);
      await w.eatEndlessPair(t);
      final score = int.parse(w.endlessText(t, 'score'));
      await tapKey(t, 'back');
      await run(t, 600);
      await tapKey(t, 'confirm_leave');
      await run(t, 1000);
      expect(s.coins, closeTo(score / 200, 1), reason: '不會重複發');
    });

    testWidgets('遊戲券：還沒翻牌就離開會退；翻過就不退', (t) async {
      final s = await load();
      await s.usePlayTicket();
      expect(s.playTickets, 2);
      await open(t, endless(s));
      await tapKey(t, 'back');
      await run(t, 800);
      expect(s.playTickets, 3);
      expect(find.text('還沒開始玩，遊戲券退給你了'), findsOneWidget);

      await s.usePlayTicket();
      await open(t, endless(s));
      await w.missEndlessPair(t);
      await tapKey(t, 'back');
      await run(t, 800);
      expect(s.playTickets, 2);
    });

    testWidgets('重新開始：還沒翻牌不用券；0 分但翻過要先確認並說明要用券', (t) async {
      final s = await load();
      await open(t, endless(s));
      await tapKey(t, 'restart');
      await run(t, 400);
      expect(s.playTickets, 3);
      expect(find.byKey(const ValueKey('confirm_restart')), findsNothing);

      final card = w.tableOnScreen(t).keys.first;
      await tapKey(t, 'card_$card');
      await tapKey(t, 'restart');
      await run(t, 400);
      expect(find.text('重新開始要再用一張遊戲券。'), findsOneWidget);
      expect(s.playTickets, 3, reason: '還沒確認');
      await tapKey(t, 'confirm_restart');
      await run(t, 600);
      expect(s.playTickets, 2);
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('撈金魚：還沒下網就離開會退遊戲券', (t) async {
    final s = await load();
    await s.usePlayTicket();
    await open(t, GoldfishScreen(launcher: launcher(s)));
    await tapKey(t, 'back');
    await run(t, 800);
    expect(s.playTickets, 3);
  });

  test('退遊戲券：買的退回買的；只退一次；沒用過不退；跨過午夜不多送', () async {
    var now = DateTime(2026, 12, 21, 23, 59);
    final s = await load({'play_tickets': 1}, () => now);
    expect(await s.refundPlayTicket(), isFalse);
    for (var i = 0; i < 4; i++) {
      await s.usePlayTicket();
    }
    expect(s.playTickets, 0);
    expect(await s.refundPlayTicket(), isTrue);
    expect((s.freePlayTicketsLeft, s.boughtPlayTickets), (0, 1));
    expect(await s.refundPlayTicket(), isFalse);

    now = DateTime(2026, 12, 22, 23, 59);
    await s.usePlayTicket();
    now = DateTime(2026, 12, 23);
    expect(await s.refundPlayTicket(), isFalse);
    expect(s.freePlayTicketsLeft, 3);
  });

  testWidgets('看廣告換遊戲券：廣告播不出來要提示', (t) async {
    final s = await load();
    for (var i = 0; i < 3; i++) {
      await s.usePlayTicket();
    }
    ads.rewardSucceeds = false;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) => TextButton(
              onPressed: () => usePlayTicket(c, s, ads, w.FakeSoundService()), child: const Text('GO')),
        ),
      ),
    ));
    await t.tap(find.text('GO'));
    await run(t, 600);
    await tapKey(t, 'ticket_ad');
    await run(t, 600);
    expect(find.text('廣告目前無法播放，請稍後再試'), findsOneWidget);
    expect(s.playTickets, 0);
  });

  group('攤位連點', () {
    test('同時領兩次只拿一份；升級、上架不會把金幣扣成負的；開張費只收一次', () async {
      var now = DateTime(2026, 12, 21, 12);
      final s = await load({'coins': 800}, () => now);
      await Future.wait([s.openStall(), s.openStall()]);
      expect(s.coins, 600);
      now = now.add(const Duration(hours: 3));
      final pending = s.stallPendingPreview;
      expect(pending, greaterThan(0));
      final got = await Future.wait([s.collectStall(), s.collectStall()]);
      expect(got.reduce((a, b) => a + b), pending);
      expect(s.coins, 600 + pending);
      expect(s.stallIncomeTotal, pending);

      final up = await Future.wait([s.upgradeStall(), s.upgradeStall()]);
      expect(up, [true, false]);
      expect((s.stallLevel, s.coins), (2, 100 + pending));

      await s.addCoins(200 - s.coins);
      final add = await Future.wait([s.addStallFlavor(CutletFlavor.values[1]), s.addStallFlavor(CutletFlavor.values[1])]);
      expect(add, [true, false]);
      expect((s.stallFlavors.length, s.coins), (2, 50));
    });

    testWidgets('畫面上連點領取：只算一次', (t) async {
      var now = DateTime(2026, 12, 21, 12);
      final s = await load({'coins': 5000}, () => now);
      await s.openStall();
      now = now.add(const Duration(hours: 3));
      await open(t, StallScreen(launcher: launcher(s)));
      final before = s.coins, pending = s.stallPendingPreview;
      await t.tap(find.byKey(const ValueKey('stall_collect')));
      await t.tap(find.byKey(const ValueKey('stall_collect')), warnIfMissed: false);
      await run(t, 500);
      expect(s.coins, before + pending);
      await t.pumpWidget(const SizedBox());
    });
  });

  group('每日提醒', () {
    test('一次排 3 則：第 1 則之後 2 天、6 天；還沒開攤位就提簽到和轉盤', () async {
      final now = DateTime(2026, 12, 21, 12);
      final s = await load(const {}, () => now);
      final r = planReminders(s, now);
      expect(r.map((e) => e.at), [DateTime(2026, 12, 21, 20), DateTime(2026, 12, 23, 20), DateTime(2026, 12, 27, 20)]);
      expect(r[1].body, '簽到獎勵和免費轉盤等你來領！');
      expect(r[2].body, startsWith('好久不見'));
      expect(planReminders(s, DateTime(2026, 12, 30, 21)).map((e) => e.at),
          [DateTime(2026, 12, 31, 20), DateTime(2027, 1, 2, 20), DateTime(2027, 1, 6, 20)]);
    });

    test('攤位到時候食材賣光或收入存滿，才寫進第 1 則；第 2 則提醒領攤位收入', () async {
      var now = DateTime(2026, 12, 21, 10);
      final s = await load({'coins': 200}, () => now);
      await s.openStall();
      expect(planReminders(s, now).first.body, '今天的簽到獎勵、免費轉盤、攤位的收入還沒領，快來領！');
      expect(planReminders(s, now)[1].body, startsWith('攤位的收入等你來領'));

      // 下午 3 點剛領過、也補了貨：到 8 點只有 5 小時，還沒滿
      final prefs = await SharedPreferences.getInstance();
      now = DateTime(2026, 12, 21, 15);
      await s.collectStall();
      await prefs.setInt('stall_stock', 40);
      expect(planReminders(s, now).first.body, '今天的簽到獎勵、免費轉盤還沒領，快來領！');

      now = DateTime(2026, 12, 21, 21);
      await s.collectStall();
      final next = planReminders(s, now).first;
      expect(next.at, DateTime(2026, 12, 22, 20));
      expect(next.body, startsWith('攤位的食材賣光了，收入等你來領！'));

      // 食材很多：先存滿 8 小時
      await prefs.setInt('stall_stock', 500);
      expect(planReminders(s, now).first.body, startsWith('攤位的收入滿了！'));
    });

    test('食材賣光、沒有收入可以領：不提攤位', () async {
      final now = DateTime(2026, 12, 21, 21);
      final s = await load({'coins': 200}, () => now);
      await s.openStall();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('stall_stock', 0);
      final r = planReminders(s, now);
      expect(r[0].body, isNot(contains('攤位')));
      expect(r[1].body, isNot(contains('攤位')));
    });
  });

  test('開 App 時沒網路：恢復後按購買會重新載入商品，不用重開 App', () async {
    final s = await load();
    final iap = _OfflineIap();
    final service = StorePurchaseService(s, iap: iap, restoreWait: Duration.zero);
    await service.init();
    expect(service.price('coins_30'), isNull);
    expect(await service.buy('coins_30'), PurchaseResult.unavailable);

    iap.online = true;
    final result = service.buy('coins_30');
    await Future<void>.delayed(Duration.zero);
    expect(iap.bought, ['coins_30']);
    iap.emit([purchase('coins_30', PurchaseStatus.purchased)]);
    expect(await result, PurchaseResult.success);
    expect(service.price('coins_30'), isNotNull);
    final queries = iap.queries;
    await service.ensureLoaded();
    expect(iap.queries, queries, reason: '載入過就不再查');
  });

  testWidgets('設定頁顯示實際安裝的版本', (t) async {
    PackageInfo.setMockInitialValues(
        appName: '', packageName: '', version: '1.0.14', buildNumber: '27', buildSignature: '');
    final s = await load();
    t.view.physicalSize = const Size(1200, 6000);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: SettingsScreen(store: s, sounds: w.FakeSoundService(), purchases: const ClosedPurchaseService())));
    await run(t, 300);
    await t.scrollUntilVisible(find.byKey(const ValueKey('app_version')), 300);
    expect(find.text('1.0.14 (27)'), findsOneWidget);
  });
}

/// 沒網路時查不到任何商品。
class _OfflineIap extends FakeIap {
  bool online = false;
  int queries = 0;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) async {
    queries++;
    return online
        ? super.queryProductDetails(identifiers)
        : ProductDetailsResponse(productDetails: [], notFoundIDs: identifiers.toList());
  }
}
