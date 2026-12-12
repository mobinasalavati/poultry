import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../messages.dart';
import 'notification_permissions.dart';

abstract interface class NotificationService {
  Future<void> schedule({
    required int id,
    required String title,
    required DateTime scheduledAt,
  });

  Future<void> cancel(int id);
}

/// Drives one Persian, high-importance reminder channel through
/// `flutter_local_notifications` (22.3.0). Every platform call is wrapped so a
/// notification failure can never propagate into a save/persist path or crash
/// startup — it degrades to a no-op, exactly like `LocalBiometricService`
/// returns `false` when `local_auth` fails.
final class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Stable id of the one channel this app uses. Never change it — Android
  /// keys a channel's user-visible settings by this string.
  static const _channelId = 'poultryfarm_reminders';

  final FlutterLocalNotificationsPlugin _plugin;

  var _initialized = false;

  /// Must be awaited once before any scheduling. Safe to call twice — the
  /// second call is a no-op.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // The iOS permission prompt is requested explicitly through
          // `requestNotificationPermission`, never implicitly at init.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _initialized = true;
    } catch (error) {
      _log('initialize failed', error);
    }
  }

  @override
  Future<void> schedule({
    required int id,
    required String title,
    required DateTime scheduledAt,
  }) async {
    try {
      if (!_initialized) await initialize();
      if (!_initialized) return;

      // `tz.local` is `Etc/UTC`: `main.dart` calls `tz.initializeTimeZones()`
      // but never `tz.setLocalLocation`. Harmless for a one-shot schedule —
      // `TZDateTime.from` preserves the absolute instant and `zonedSchedule`
      // fires at that instant regardless of the location's wall-clock rules.
      // Do NOT add `matchDateTimeComponents` recurrence, or build a
      // `TZDateTime` from wall-clock components, without first resolving a real
      // local location.
      final tz.TZDateTime scheduledDate;
      try {
        scheduledDate = tz.TZDateTime.from(scheduledAt, tz.local);
      } catch (error) {
        _log('resolving the local time zone failed', error);
        return;
      }

      final exact = await canScheduleExactAlarms(plugin: _plugin);
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        scheduledDate: scheduledDate,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            CoreMessages.notificationChannelName,
            channelDescription: CoreMessages.notificationChannelDescription,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
        ),
      );
    } catch (error) {
      _log('scheduling reminder $id failed', error);
    }
  }

  @override
  Future<void> cancel(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (error) {
      _log('cancelling reminder $id failed', error);
    }
  }

  void _log(String message, Object error) {
    assert(() {
      debugPrint('LocalNotificationService: $message: $error');
      return true;
    }());
  }
}
