import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/progress_store.dart';
import '../services/reminder_service.dart';
import '../theme.dart';

/// 問一次要不要每天提醒（整個 App 只問一次，不在一打開就跳，玩家比較願意答應）。
///
/// 已經開著提醒的不問；[upgradeQuiet] 為 true 時（第一次簽到後），iOS 目前是安靜通知的也問，
/// 答應就升級成會跳橫幅、有聲音的一般通知。按「不用了」就關掉提醒（包括預設開的安靜通知）。
Future<void> askReminder(BuildContext context, ProgressStore store, ReminderService? reminders,
    {bool upgradeQuiet = false}) async {
  if (reminders == null || store.reminderAsked) return;
  if (store.reminderOn && !(upgradeQuiet && await reminders.isQuiet())) return;
  await store.setReminderAsked();
  if (!context.mounted) return;
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: NightColors.paper,
      title: Text(l10n.daily10, style: TextStyle(color: NightColors.ink, fontWeight: FontWeight.w800)),
      content: Text(l10n.daily11, style: TextStyle(color: NightColors.ink, height: 1.5)),
      actions: [
        TextButton(
          key: const ValueKey('reminder_no'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.daily12, style: TextStyle(color: NightColors.ink)),
        ),
        TextButton(
          key: const ValueKey('reminder_yes'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.daily13, style: TextStyle(color: Color(0xFFA2580A), fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  if (yes == true) {
    // 系統沒允許（或 iOS 升級被拒）時維持原狀：安靜通知照樣有
    if (!await reminders.requestPermission()) return;
    await store.setReminderOn(true);
    await reminders.reschedule(store);
  } else if (yes == false) {
    await store.setReminderOn(false);
    await reminders.cancelAll();
  }
}
