import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_market_match/services/update_service.dart';
import 'package:night_market_match/widgets/update_gate.dart';

UpdateService _service({
  required String current,
  String? body,
  Object? error,
  TargetPlatform platform = TargetPlatform.iOS,
}) =>
    UpdateService(
      platform: platform,
      currentVersion: () async => current,
      fetch: (_, __) async {
        if (error != null) throw error;
        return body!;
      },
    );

const _config = '{"ios":{"min_version":"1.0.2"},"android":{"min_version":"1.1.0"}}';

void main() {
  group('compareVersions', () {
    test('依數字大小比較，不是字串', () {
      expect(compareVersions('1.0.10', '1.0.9'), greaterThan(0));
      expect(compareVersions('1.0.1', '1.0.2'), lessThan(0));
      expect(compareVersions('2.0', '1.9.9'), greaterThan(0));
    });

    test('缺的段數當 0，忽略建置號', () {
      expect(compareVersions('1.0', '1.0.0'), 0);
      expect(compareVersions('1.0.2+10', '1.0.2'), 0);
    });
  });

  group('needsUpdate', () {
    test('目前版本低於最低版本要更新', () async {
      expect(await _service(current: '1.0.1', body: _config).needsUpdate(), isTrue);
    });

    test('等於或高於最低版本不用更新', () async {
      expect(await _service(current: '1.0.2', body: _config).needsUpdate(), isFalse);
      expect(await _service(current: '1.2.0', body: _config).needsUpdate(), isFalse);
    });

    test('各平台看自己的設定', () async {
      expect(
        await _service(current: '1.0.5', body: _config, platform: TargetPlatform.android).needsUpdate(),
        isTrue,
      );
    });

    test('網路錯誤、格式錯、缺欄位都不擋玩家', () async {
      expect(await _service(current: '1.0.0', error: Exception('offline')).needsUpdate(), isFalse);
      expect(await _service(current: '1.0.0', body: 'not json').needsUpdate(), isFalse);
      expect(await _service(current: '1.0.0', body: '{"android":{"min_version":"9.0"}}').needsUpdate(), isFalse);
      expect(await _service(current: '1.0.0', body: '{"ios":{"min_version":2}}').needsUpdate(), isFalse);
    });
  });

  group('UpdateGate', () {
    Future<void> pumpGate(WidgetTester tester, bool needsUpdate, List<Uri> opened) async {
      await tester.pumpWidget(MaterialApp(
        home: UpdateGate(
          check: Future.value(needsUpdate),
          storeUrl: Uri.parse('https://example.com/store'),
          openStore: (url) async => opened.add(url),
          child: const Text('home'),
        ),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('版本太舊跳出關不掉的更新視窗', (tester) async {
      final opened = <Uri>[];
      await pumpGate(tester, true, opened);
      expect(find.byType(ForceUpdateDialog), findsOneWidget);

      // 點外面、按返回鍵都關不掉
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
      await navigator.maybePop();
      await tester.pumpAndSettle();
      expect(find.byType(ForceUpdateDialog), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('force_update')));
      expect(opened, [Uri.parse('https://example.com/store')]);
      expect(find.byType(ForceUpdateDialog), findsOneWidget);
    });

    testWidgets('不用更新就直接顯示首頁', (tester) async {
      await pumpGate(tester, false, []);
      expect(find.text('home'), findsOneWidget);
      expect(find.byType(ForceUpdateDialog), findsNothing);
    });

    Future<void> pumpWithRecheck(WidgetTester tester, Future<bool> Function() recheck) async {
      await tester.pumpWidget(MaterialApp(
        home: UpdateGate(
          check: Future.value(false),
          recheck: recheck,
          storeUrl: Uri.parse('https://example.com/store'),
          openStore: (_) async {},
          child: const Text('home'),
        ),
      ));
      await tester.pumpAndSettle();
    }

    Future<void> backAndForth(WidgetTester tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    testWidgets('開 App 時不用更新，從背景回來時變成要更新就跳出視窗', (tester) async {
      var calls = 0;
      var needs = false;
      await pumpWithRecheck(tester, () async {
        calls++;
        return needs;
      });
      expect(find.byType(ForceUpdateDialog), findsNothing);

      await backAndForth(tester);
      expect(calls, 1);
      expect(find.byType(ForceUpdateDialog), findsNothing);

      needs = true; // 最低版本調高了
      await backAndForth(tester);
      expect(calls, 2);
      expect(find.byType(ForceUpdateDialog), findsOneWidget);

      // 已經跳出來就不再檢查、不會疊第二個視窗
      await backAndForth(tester);
      expect(calls, 2);
      expect(find.byType(ForceUpdateDialog), findsOneWidget);
    });

    testWidgets('從背景回來時檢查失敗就放行', (tester) async {
      await pumpWithRecheck(tester, () async => throw Exception('offline'));
      await backAndForth(tester);
      expect(find.text('home'), findsOneWidget);
      expect(find.byType(ForceUpdateDialog), findsNothing);
    });
  });
}
