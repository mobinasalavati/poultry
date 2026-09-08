import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Requests the POST_NOTIFICATIONS permission (Android 13+). Returns whether
/// notifications may be posted. Never throws — a failed permission query at
/// startup must not be worse than simply having no reminders, so any error
/// (including a non-Android or null platform implementation) yields `false`.
Future<bool> requestNotificationPermission({
  FlutterLocalNotificationsPlugin? plugin,
}) async {
  try {
    final android = (plugin ?? FlutterLocalNotificationsPlugin())
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    return await android.requestNotificationsPermission() ?? false;
  } catch (_) {
    return false;
  }
}

/// Whether exact alarms may be scheduled (Android 12+). Never throws — returns
/// `false` on any error or on a non-Android platform.
Future<bool> canScheduleExactAlarms({
  FlutterLocalNotificationsPlugin? plugin,
}) async {
  try {
    final android = (plugin ?? FlutterLocalNotificationsPlugin())
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    return await android.canScheduleExactNotifications() ?? false;
  } catch (_) {
    return false;
  }
}
