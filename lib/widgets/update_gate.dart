import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';

/// 包在首頁外面：[check] 回報版本太舊時，跳出關不掉的「請更新」視窗。
///
/// [check] 在 main 一開 App 就開始跑，和開場動畫同時進行，不會拖慢進遊戲。
class UpdateGate extends StatefulWidget {
  const UpdateGate({
    super.key,
    required this.child,
    required this.check,
    required this.storeUrl,
    this.openStore,
  });

  final Widget child;

  /// 回傳 true 表示必須更新。
  final Future<bool> check;

  /// 「前往更新」要開的商店頁面。
  final Uri storeUrl;

  /// 開商店的方式，測試時可以換掉。
  final Future<void> Function(Uri url)? openStore;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    widget.check.then((needsUpdate) {
      if (!needsUpdate || !mounted || _shown) return;
      _shown = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (_) => ForceUpdateDialog(
          onUpdate: () => (widget.openStore ?? _launch)(widget.storeUrl),
        ),
      );
    });
  }

  static Future<void> _launch(Uri url) async {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 「有新版本」視窗：沒有關閉按鈕、按返回鍵也關不掉，只能去商店更新。
class ForceUpdateDialog extends StatelessWidget {
  const ForceUpdateDialog({super.key, required this.onUpdate});

  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: NightColors.paper,
        title: const Text('夜市有新版本囉！', style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
        content: const Text(
          '這個版本已經停止支援，請更新到最新版本再繼續玩。\n\n你的遊戲進度都保存在手機裡，更新後不會不見。',
          style: TextStyle(color: NightColors.ink, height: 1.5),
        ),
        actions: [
          TextButton(
            key: const ValueKey('force_update'),
            onPressed: onUpdate,
            child: const Text('前往更新', style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
