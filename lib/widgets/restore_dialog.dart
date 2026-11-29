import 'package:flutter/material.dart';

import '../theme.dart';

/// 按「恢復購買」前先問一次，並說明哪些東西可以恢復。回傳 true 表示確定要恢復。
Future<bool> confirmRestore(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: NightColors.paper,
      title: const Text('恢復購買？', style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
      content: const Text(
        '會向商店查詢你買過的永久項目，拿回「永久移除廣告」和新手禮包的限定卡背。\n\n'
        '金幣、道具和月卡用掉就沒了，換手機或重裝後無法恢復。',
        style: TextStyle(color: NightColors.ink, height: 1.5),
      ),
      actions: [
        TextButton(
          key: const ValueKey('cancel_restore'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('取消', style: TextStyle(color: NightColors.ink)),
        ),
        TextButton(
          key: const ValueKey('confirm_restore'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('恢復', style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// 恢復購買結束後的提示文字（null 表示商店還沒開放）。
String restoreResultText(bool? restored) => switch (restored) {
      null => '儲值功能即將開放，敬請期待',
      true => '已恢復永久移除廣告和限定卡背（金幣、道具和月卡無法恢復）',
      false => '沒有可以恢復的永久項目（金幣、道具和月卡無法恢復）',
    };
