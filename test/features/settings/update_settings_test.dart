import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/app_updates.dart';
import 'package:poultryfarm/core/updates/app_update_service.dart';
import 'package:poultryfarm/features/settings/presentation/update_settings.dart';

void main() {
  testWidgets('no server leaves automatic checks and install disabled', (
    tester,
  ) async {
    final service = _UpdateService(UpdatePhase.disabled);
    await tester.pumpWidget(_app(service, url: ''));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.updateDisabled), findsOneWidget);
    expect(find.text(AppStrings.updateCheck), findsNothing);
    expect(find.text(AppStrings.updateInstall), findsNothing);
    expect(service.checks, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('configured app checks automatically and supports manual retry', (
    tester,
  ) async {
    final service = _UpdateService(UpdatePhase.waiting);
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    expect(service.checks, [false]);
    await tester.tap(find.text(AppStrings.updateCheck));
    await tester.pumpAndSettle();
    expect(service.checks, [false, true]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'ready update opens install and explains unknown-source permission',
    (tester) async {
      final service = _UpdateService(UpdatePhase.ready);
      await tester.pumpWidget(_app(service));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.updateReady('1.0.1')), findsOneWidget);
      await tester.tap(find.text(AppStrings.updateInstall));
      await tester.pumpAndSettle();
      expect(service.installs, 1);
      expect(find.text(AppStrings.updatePermissionRequired), findsOneWidget);
      expect(find.text(AppStrings.updateReady('1.0.1')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'installation failure is recoverable and does not remove ready status',
    (tester) async {
      final service = _UpdateService(UpdatePhase.ready)..failInstall = true;
      await tester.pumpWidget(_app(service));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.updateInstall));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.updateInstallFailed), findsOneWidget);
      expect(find.text(AppStrings.updateReady('1.0.1')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

Widget _app(
  _UpdateService service, {
  String url = 'https://example.com/latest.json',
}) => AppUpdates(
  service: service,
  manifestUrl: url,
  child: const MaterialApp(home: Scaffold(body: UpdateSettings())),
);

final class _UpdateService implements AppUpdateService {
  _UpdateService(this.phase);
  final UpdatePhase phase;
  final checks = <bool>[];
  var installs = 0;
  var failInstall = false;
  @override
  Future<AppUpdateStatus> configure(String manifestUrl) async => status();
  @override
  Future<AppUpdateStatus> status() async =>
      AppUpdateStatus(phase: phase, versionName: '1.0.1');
  @override
  Future<AppUpdateStatus> check({bool force = true}) async {
    checks.add(force);
    return status();
  }

  @override
  Future<UpdateInstallResult> install() async {
    installs++;
    if (failInstall) throw StateError('installer unavailable');
    return UpdateInstallResult.permissionRequired;
  }
}
