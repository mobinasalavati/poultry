import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz;

import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Must run before any zoned notification scheduling (see
  // `LocalNotificationService.schedule`).
  tz.initializeTimeZones();
  runApp(const ProviderScope(child: App()));
}
