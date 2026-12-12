import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/notifications/notification_permissions.dart';

void main() {
  // The host test VM has neither the Android nor the iOS implementation
  // registered, so both helpers must degrade to `false` instead of throwing —
  // the same path a failed platform query takes on a device.
  test('requestNotificationPermission is false without a platform', () async {
    expect(await requestNotificationPermission(), isFalse);
  });

  test('canScheduleExactAlarms is false without a platform', () async {
    expect(await canScheduleExactAlarms(), isFalse);
  });
}
