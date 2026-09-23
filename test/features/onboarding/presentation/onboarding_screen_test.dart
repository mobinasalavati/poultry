import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/database/app_database.dart';
import 'package:poultryfarm/core/security/pin_service.dart';
import 'package:poultryfarm/features/onboarding/application/onboarding_controller.dart';
import 'package:poultryfarm/features/onboarding/presentation/onboarding_screen.dart';
import '../../../support/fakes.dart';

void main() {
  Future<OnboardingController> buildController() async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    return OnboardingController(
      database: database,
      keyStore: FakeKeyStore(),
      pinService: PinService(),
      biometricService: FakeBiometricService(),
    );
  }

  testWidgets('renders the full-bleed amber header with the app name', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          controller: await buildController(),
          onCompleted: () {},
        ),
      ),
    );

    expect(find.text('مرغداری'), findsOneWidget);
  });

  testWidgets('a successful save calls onCompleted', (tester) async {
    // The form now has two extra unit dropdowns (feed/water), so the save
    // button sits below the default 800x600 test surface — enlarge it
    // rather than scroll, matching dashboard_screen_test.dart's pattern for
    // the same "form taller than the default viewport" situation.
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          controller: await buildController(),
          onCompleted: () => completed = true,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'مزرعه من');
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.tap(find.text('ذخیره و شروع'));
    await tester.pumpAndSettle();

    expect(completed, isTrue);
  });

  testWidgets('an invalid PIN shows an error and does not call onCompleted', (tester) async {
    tester.view.physicalSize = const Size(1000, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OnboardingScreen(
          controller: await buildController(),
          onCompleted: () => completed = true,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'مزرعه من');
    // Fewer than the four digits PinService requires.
    await tester.enterText(find.byType(TextField).at(1), '12');
    await tester.tap(find.text('ذخیره و شروع'));
    await tester.pumpAndSettle();

    expect(find.text('PIN باید حداقل چهار رقم باشد'), findsOneWidget);
    expect(completed, isFalse);
  });
}
