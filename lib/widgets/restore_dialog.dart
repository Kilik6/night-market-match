import 'package:flutter/material.dart';

import '../theme.dart';
import '../l10n/l10n.dart';

/// 按「恢復購買」前先問一次，並說明哪些東西可以恢復。回傳 true 表示確定要恢復。
Future<bool> confirmRestore(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: NightColors.paper,
      title: Text(l10n.restore01, style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
      content: Text(
        l10n.restore02,
        style: TextStyle(color: NightColors.ink, height: 1.5),
      ),
      actions: [
        TextButton(
          key: const ValueKey('cancel_restore'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.restore03, style: TextStyle(color: NightColors.ink)),
        ),
        TextButton(
          key: const ValueKey('confirm_restore'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.restore04, style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// 恢復購買結束後的提示文字（null 表示商店還沒開放）。
String restoreResultText(bool? restored) => switch (restored) {
      null => l10n.restore05,
      true => l10n.restore06,
      false => l10n.restore07,
    };
