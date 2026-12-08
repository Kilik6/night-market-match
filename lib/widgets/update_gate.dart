import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../l10n/l10n.dart';

/// 包在首頁外面：[check] 回報版本太舊時，跳出關不掉的「請更新」視窗。
///
/// [check] 在 main 一開 App 就開始跑，和開場動畫同時進行，不會拖慢進遊戲。
/// App 從背景回到畫面時再用 [recheck] 檢查一次：玩家常常沒關掉 App，
/// 只檢查冷啟動的話，留在背景的舊版永遠不會跳出更新視窗。
class UpdateGate extends StatefulWidget {
  const UpdateGate({
    super.key,
    required this.child,
    required this.check,
    required this.storeUrl,
    this.recheck,
    this.openStore,
  });

  final Widget child;

  /// 回傳 true 表示必須更新。
  final Future<bool> check;

  /// 從背景回來時重新檢查，null 表示不重新檢查。
  final Future<bool> Function()? recheck;

  /// 「前往更新」要開的商店頁面。
  final Uri storeUrl;

  /// 開商店的方式，測試時可以換掉。
  final Future<void> Function(Uri url)? openStore;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  bool _shown = false;

  /// 正在檢查時不再發新的請求（快速切換 App 不會一直打網路）。
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _handle(widget.check);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final recheck = widget.recheck;
    if (state != AppLifecycleState.resumed || recheck == null || _shown || _checking) return;
    _handle(recheck());
  }

  Future<void> _handle(Future<bool> check) async {
    _checking = true;
    final bool needsUpdate;
    try {
      needsUpdate = await check;
    } catch (_) {
      return; // 檢查失敗一律放行
    } finally {
      _checking = false;
    }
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
        title: Text(l10n.update01, style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
        content: Text(
          l10n.update02,
          style: TextStyle(color: NightColors.ink, height: 1.5),
        ),
        actions: [
          TextButton(
            key: const ValueKey('force_update'),
            onPressed: onUpdate,
            child: Text(l10n.update03, style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
