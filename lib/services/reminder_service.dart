import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'progress_store.dart';
import '../l10n/l10n.dart';

/// 一則排好的提醒。
class Reminder {
  const Reminder({required this.at, required this.title, required this.body});

  final DateTime at;
  final String title;
  final String body;

  @override
  bool operator ==(Object other) => other is Reminder && other.at == at && other.title == title && other.body == body;

  @override
  int get hashCode => Object.hash(at, title, body);

  @override
  String toString() => 'Reminder($at, $title, $body)';
}

/// 每天提醒的時間（晚上 8 點）。
const reminderHour = 20;

/// 依目前的進度決定下一則提醒（一天最多一則，太多玩家會關掉通知）：
/// - 還沒到今天晚上 8 點、而且今天還有獎勵沒領：今天 8 點提醒，寫出還沒領的是什麼。
/// - 其他情況：明天晚上 8 點提醒。
Reminder planReminder(ProgressStore store, DateTime now) {
  final today = DateTime(now.year, now.month, now.day, reminderHour);
  if (now.isBefore(today)) {
    final pending = [
      if (store.canClaimMonthCard) l10n.reminder01,
      if (store.canCheckIn) l10n.reminder02,
      if (store.wheelFreeAvailable) l10n.reminder03,
    ];
    if (pending.isNotEmpty) {
      return Reminder(at: today, title: l10n.reminder04, body: l10n.reminder05(pending.join('、')));
    }
  }
  final tomorrow = DateTime(now.year, now.month, now.day + 1, reminderHour);
  return Reminder(
    at: tomorrow,
    title: l10n.reminder04,
    body: store.monthCardActive ? l10n.reminder06 : l10n.reminder07,
  );
}

/// 每日提醒。畫面只依賴這個介面，測試時換成假的。
abstract class ReminderService {
  /// 請使用者允許通知，回傳是否允許。iOS 目前是安靜通知的話，會跳出系統詢問升級成一般通知。
  Future<bool> requestPermission();

  /// 不跳任何詢問就能開的通知：iOS 的安靜通知（provisional，只進通知中心、不響不跳橫幅），
  /// Android 12 以下本來就允許。拿得到回傳 true；Android 13 以上沒權限、或玩家在系統關掉了回傳 false。
  Future<bool> enableQuietly();

  /// 目前是不是 iOS 的安靜通知（還沒升級成一般通知）。
  Future<bool> isQuiet();

  /// 依目前進度重新排下一則提醒（會先取消之前排的）。
  Future<void> reschedule(ProgressStore store);

  /// 取消所有提醒（關掉每日提醒時）。
  Future<void> cancelAll();
}

/// 用 flutter_local_notifications 在手機上排程通知，不需要伺服器。
class LocalReminderService implements ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _id = 1;

  /// 白色燈籠剪影（android/app/src/main/res/drawable/ic_notification.xml）。
  /// 狀態列只顯示形狀，用彩色的 App 圖示會變成一塊白色方塊。
  static const _androidIcon = 'ic_notification';
  static final _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_reminder',
      l10n.reminder08,
      channelDescription: l10n.reminder09,
      icon: _androidIcon,
      color: Color(0xFFE8432F), // 通知展開時圖示的燈籠紅
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// App 啟動時呼叫：設定時區和通知（不會跳出權限詢問）。
  Future<void> init() async {
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
      await _plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings(_androidIcon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ));
      _ready = true;
    } catch (e) {
      debugPrint('通知初始化失敗：$e');
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) return await android.requestNotificationsPermission() ?? false;
    } catch (e) {
      debugPrint('通知權限詢問失敗：$e');
    }
    return false;
  }

  @override
  Future<bool> enableQuietly() async {
    if (!_ready) return false;
    try {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, badge: true, sound: true, provisional: true) ?? false;
      }
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) return await android.areNotificationsEnabled() ?? false;
    } catch (e) {
      debugPrint('安靜通知開啟失敗：$e');
    }
    return false;
  }

  @override
  Future<bool> isQuiet() async {
    if (!_ready) return false;
    try {
      final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      final options = await ios?.checkPermissions();
      return options != null && options.isProvisionalEnabled && !options.isAlertEnabled;
    } catch (e) {
      debugPrint('查詢通知權限失敗：$e');
      return false;
    }
  }

  @override
  Future<void> reschedule(ProgressStore store) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(_id);
      final reminder = planReminder(store, DateTime.now());
      await _plugin.zonedSchedule(
        _id,
        reminder.title,
        reminder.body,
        tz.TZDateTime.from(reminder.at, tz.local),
        _details,
        // 不需要精準到秒，用省電的排程，也不用跟使用者要「精確鬧鐘」權限
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('排程提醒失敗：$e');
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('取消提醒失敗：$e');
    }
  }
}

/// App 啟動時：已開提醒就重排；從沒問過、也沒自己設定過的玩家，用不跳詢問的方式預設開啟。
/// 玩家自己關過（設定或詢問時按「不用了」）就不會再自動打開。
Future<void> startReminders(ProgressStore store, ReminderService reminders) async {
  if (store.reminderOn) {
    await reminders.reschedule(store);
    return;
  }
  if (store.reminderDecided || store.reminderAsked) return;
  if (!await reminders.enableQuietly()) return;
  await store.setReminderOn(true);
  await reminders.reschedule(store);
}
