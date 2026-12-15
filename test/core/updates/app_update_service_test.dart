import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/updates/app_update_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ir.joojeh/app_updates');
  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return <String, Object?>{'state': 'disabled'};
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  test('default manifest URL targets the local HTTPS server', () {
    expect(embeddedUpdateManifestUrl, 'https://10.88.162.42/latest.json');
  });

  test(
    'empty configuration disables native updater without checking',
    () async {
      final service = AndroidAppUpdateService();
      expect((await service.configure('')).phase, UpdatePhase.disabled);
      expect(calls.single.method, 'configure');
      expect((calls.single.arguments as Map)['manifestUrl'], '');
    },
  );

  test('non-HTTPS configuration is rejected before reaching Android', () async {
    await expectLater(
      AndroidAppUpdateService().configure('http://example.com/latest.json'),
      throwsFormatException,
    );
    expect(calls, isEmpty);
  });

  test('ready status exposes the version but no private APK path', () {
    final status = AppUpdateStatus.fromMap({
      'state': 'ready',
      'versionName': '1.0.1',
      'downloadedBytes': 50,
      'totalBytes': 50,
    });
    expect(status.phase, UpdatePhase.ready);
    expect(status.versionName, '1.0.1');
    expect(status.progress, 1);
  });

  test('unknown native state fails closed', () {
    expect(
      AppUpdateStatus.fromMap({'state': 'unknown'}).phase,
      UpdatePhase.error,
    );
  });
}
