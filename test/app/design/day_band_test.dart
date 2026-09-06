import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/design/day_band.dart';
import 'package:poultryfarm/app/design/tokens.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return Directionality(
    textDirection: TextDirection.rtl,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Material(child: child),
    ),
  );
}

double _fillWidthFactor(WidgetTester tester) {
  return tester.widget<FractionallySizedBox>(find.byType(FractionallySizedBox)).widthFactor!;
}

void main() {
  group('DayBand', () {
    testWidgets('renders day 1 of a 42-day cycle with Persian digits', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DayBand(
            dayOfCycle: 1,
            cycleLength: 42,
            loggedToday: false,
            onLogToday: () {},
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      expect(find.text('۱'), findsOneWidget);
      expect(find.text('روز از ۴۲'), findsOneWidget);
      expect(_fillWidthFactor(tester), closeTo(1 / 42, 0.0001));
    });

    testWidgets('renders mid-cycle day 23', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DayBand(
            dayOfCycle: 23,
            cycleLength: 42,
            loggedToday: false,
            onLogToday: () {},
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      expect(find.text('۲۳'), findsOneWidget);
      expect(find.text('روز از ۴۲'), findsOneWidget);
      expect(_fillWidthFactor(tester), closeTo(23 / 42, 0.0001));
    });

    testWidgets('clamps the progress fill but keeps showing the real day number past cycle length', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          DayBand(
            dayOfCycle: 45,
            cycleLength: 42,
            loggedToday: false,
            onLogToday: () {},
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      expect(find.text('۴۵'), findsOneWidget);
      expect(find.text('روز از ۴۲'), findsOneWidget);
      expect(_fillWidthFactor(tester), 1.0);
    });

    testWidgets('not-logged state shows rust dot, "not logged" text, and the log-today action', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          DayBand(
            dayOfCycle: 10,
            cycleLength: 42,
            loggedToday: false,
            onLogToday: () => tapped = true,
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      expect(find.text('امروز ثبت نشده'), findsOneWidget);
      expect(find.text('امروز ثبت شد'), findsNothing);
      expect(find.text('ثبت امروز'), findsOneWidget);

      final dot = tester.widget<Container>(find.byType(Container).first);
      final decoration = dot.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.rust);

      await tester.tap(find.text('ثبت امروز'));
      expect(tapped, isTrue);
    });

    testWidgets('logged state shows onAmber dot, "logged" text, and no action', (tester) async {
      await tester.pumpWidget(
        _wrap(
          DayBand(
            dayOfCycle: 10,
            cycleLength: 42,
            loggedToday: true,
            onLogToday: () {},
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      expect(find.text('امروز ثبت شد'), findsOneWidget);
      expect(find.text('امروز ثبت نشده'), findsNothing);
      expect(find.text('ثبت امروز'), findsNothing);

      final dot = tester.widget<Container>(find.byType(Container).first);
      final decoration = dot.decoration! as BoxDecoration;
      expect(decoration.color, AppColors.onAmber);
    });

    testWidgets('the log-today action is at least 56dp tall (glove-friendly minimum target)', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          DayBand(
            dayOfCycle: 10,
            cycleLength: 42,
            loggedToday: false,
            onLogToday: () {},
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();

      final actionSize = tester.getSize(
        find.ancestor(of: find.text('ثبت امروز'), matching: find.byType(InkWell)),
      );
      expect(actionSize.height, greaterThanOrEqualTo(AppSpacing.targetMin));
      expect(AppSpacing.targetPrimary, greaterThanOrEqualTo(AppSpacing.targetMin));
    });

    testWidgets('skips the fill animation and jumps to target when disableAnimations is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          DayBand(
            dayOfCycle: 21,
            cycleLength: 42,
            loggedToday: false,
            onLogToday: () {},
          ),
          disableAnimations: true,
        ),
      );

      // No extra pump-and-settle needed: the very first frame should already
      // be at the target fraction when animations are disabled.
      await tester.pump();
      expect(_fillWidthFactor(tester), closeTo(0.5, 0.0001));
    });

    testWidgets('animates the fill toward its target over time when animations are enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          DayBand(
            dayOfCycle: 21,
            cycleLength: 42,
            loggedToday: false,
            onLogToday: () {},
          ),
        ),
      );

      // First frame: animation just started, should not yet be at target.
      await tester.pump();
      final firstFrame = _fillWidthFactor(tester);

      await tester.pump(const Duration(milliseconds: 200));
      final midFrame = _fillWidthFactor(tester);

      await tester.pump(const Duration(milliseconds: 400));
      final finalFrame = _fillWidthFactor(tester);

      expect(finalFrame, closeTo(0.5, 0.0001));
      expect(midFrame, greaterThan(firstFrame));
    });
  });
}
