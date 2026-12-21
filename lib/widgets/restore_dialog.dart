import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import 'stall_dialog.dart';

/// 按「恢復購買」前先問一次，並說明哪些東西可以恢復。回傳 true 表示確定要恢復。
Future<bool> confirmRestore(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StallDialog(
      title: l10n.restore01,
      face: 'assets/street/player.png',
      actions: [
        StallDialogButton(
          key: const ValueKey('cancel_restore'),
          label: l10n.restore03,
          primary: false,
          onTap: () => Navigator.of(context).pop(false),
        ),
        StallDialogButton(
          key: const ValueKey('confirm_restore'),
          label: l10n.restore04,
          onTap: () => Navigator.of(context).pop(true),
        ),
      ],
      children: [StallDialogNote(l10n.restore02)],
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
