import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Requests permission to post notifications: POST_NOTIFICATIONS on Android 13+
/// and the alert/sound/badge authorization prompt on iOS. Returns whether
/// notifications may be posted. Never throws — a failed permission query at
/// startup must not be worse than simply having no reminders, so any error
/// (including an unsupported or null platform implementation) yields `false`.
Future<bool> requestNotificationPermission({
  FlutterLocalNotificationsPlugin? plugin,
}) async {
  try {
    final resolved = plugin ?? FlutterLocalNotificationsPlugin();
    final android = resolved
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = resolved
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return false;
  } catch (_) {
    return false;
  }
}

/// Whether exact alarms may be scheduled (Android 12+). Never throws — returns
/// `false` on any error or on a non-Android platform (iOS has no such concept
/// and fires scheduled notifications at their time regardless).
Future<bool> canScheduleExactAlarms({
  FlutterLocalNotificationsPlugin? plugin,
}) async {
  try {
    final android = (plugin ?? FlutterLocalNotificationsPlugin())
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    return await android.canScheduleExactNotifications() ?? false;
  } catch (_) {
    return false;
  }
}
