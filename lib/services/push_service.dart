import 'dart:io' show Platform;
import 'dart:ui' show Color;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:url_launcher/url_launcher.dart';

import '../firebase_options.dart';
import 'economy.dart';
import 'update_service.dart';

/// 遠端推播（Firebase Cloud Messaging）：從 Firebase 後台「Messaging」發通知給所有玩家，
/// 例如新版上架、活動消息。
///
/// - 不會自己跳權限詢問：沿用每日提醒那邊問過的通知權限（iOS 安靜通知也收得到）。
/// - 每台裝置都訂閱主題 [allTopic]，再加上平台主題 `ios`／`android`，後台可以只發給其中一邊。
/// - 通知的「其他選項 → 自訂資料」加 `open` = `store`，玩家點通知就直接打開商店頁（適合「新版上架」）。
abstract final class PushService {
  static const allTopic = 'all';

  /// Android 推播用的通知頻道（AndroidManifest 也指定成預設頻道）。
  static const androidChannel = AndroidNotificationChannel(
    'news',
    '最新消息',
    description: '新版本上架、活動消息',
    importance: Importance.high,
  );

  /// 自訂資料 `open` 的值：打開商店頁。
  static const openStore = 'store';

  static bool _started = false;

  /// App 啟動時呼叫一次。任何錯誤都吞掉，推播開不起來不影響遊戲。
  static Future<void> init() async {
    if (_started) return;
    _started = true;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      final messaging = FirebaseMessaging.instance;
      // iOS：App 開著的時候也照樣顯示橫幅
      await messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      if (Platform.isAndroid) {
        await FlutterLocalNotificationsPlugin()
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(androidChannel);
        // Android：App 開著時 FCM 不會自己顯示，改用本機通知顯示
        FirebaseMessaging.onMessage.listen(_showOnAndroid);
      }
      FirebaseMessaging.onMessageOpenedApp.listen(_opened);
      final initial = await messaging.getInitialMessage();
      if (initial != null) _opened(initial);
      await _subscribe(messaging);
    } catch (e) {
      debugPrint('推播初始化失敗：$e');
    }
  }

  /// 訂閱主題要等拿得到 token（iOS 要先拿到 APNs token）；拿不到就算了，下次開 App 再試。
  static Future<void> _subscribe(FirebaseMessaging messaging) async {
    if (Platform.isIOS) {
      String? apns;
      for (var i = 0; i < 5 && apns == null; i++) {
        apns = await messaging.getAPNSToken();
        if (apns == null) await Future<void>.delayed(const Duration(seconds: 2));
      }
      if (apns == null) return;
    }
    await messaging.subscribeToTopic(allTopic);
    await messaging.subscribeToTopic(Platform.isIOS ? 'ios' : 'android');
  }

  static Future<void> _showOnAndroid(RemoteMessage message) async {
    final n = message.notification;
    if (n == null) return;
    try {
      await FlutterLocalNotificationsPlugin().show(
        message.hashCode,
        n.title,
        n.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            androidChannel.id,
            androidChannel.name,
            channelDescription: androidChannel.description,
            importance: Importance.high,
            priority: Priority.high,
            icon: 'ic_notification',
            color: const Color(0xFFE8432F),
          ),
        ),
      );
    } catch (e) {
      debugPrint('推播顯示失敗：$e');
    }
  }

  /// 玩家點了推播。
  static void _opened(RemoteMessage message) {
    final open = message.data['open'];
    Economy.event('push_open', {if (open is String) 'open': open});
    if (open == openStore) {
      launchUrl(UpdateService(platform: defaultTargetPlatform).storeUrl, mode: LaunchMode.externalApplication)
          .catchError((_) => false);
    }
  }
}
