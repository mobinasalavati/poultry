import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_theme.dart';
import 'package:poultryfarm/app/design/number_field.dart';
import 'package:poultryfarm/app/design/tokens.dart';

import '../../support/ui_preview.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.build(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  group('NumberField', () {
    testWidgets('renders the label and the unit suffix', (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _wrap(
          NumberField(label: 'تعداد', unit: 'قطعه', controller: controller),
        ),
      );

      expect(find.text('تعداد'), findsOneWidget);
      expect(find.text('قطعه'), findsOneWidget);
    });

    testWidgets('defaults to a non-decimal numeric keyboard', (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _wrap(
          NumberField(label: 'تعداد', unit: 'قطعه', controller: controller),
        ),
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.keyboardType, const TextInputType.numberWithOptions());
    });

    testWidgets('allowDecimal switches to a decimal numeric keyboard', (
      tester,
    ) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _wrap(
          NumberField(
            label: 'خوراک',
            unit: 'کیلوگرم',
            controller: controller,
            allowDecimal: true,
          ),
        ),
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(
        field.keyboardType,
        const TextInputType.numberWithOptions(decimal: true),
      );
    });

    testWidgets('entered text is readable via the controller', (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _wrap(
          NumberField(label: 'تعداد', unit: 'قطعه', controller: controller),
        ),
      );

      await tester.enterText(find.byType(TextField), '۱۲۳');
      expect(controller.text, '۱۲۳');
    });

    testWidgets('meets the 48dp target-secondary height', (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _wrap(
          NumberField(label: 'تعداد', unit: 'قطعه', controller: controller),
        ),
      );

      final size = tester.getSize(find.byType(TextField));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.targetSecondary));
    });

    testWidgets('shows the helper text under the field when given', (
      tester,
    ) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _wrap(
          NumberField(
            label: 'تعداد',
            unit: 'قطعه',
            controller: controller,
            helper: 'راهنما',
          ),
        ),
      );

      expect(find.text('راهنما'), findsOneWidget);
    });

    testWidgets('has no helper text by default', (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _wrap(
          NumberField(label: 'تعداد', unit: 'قطعه', controller: controller),
        ),
      );

      expect(
        tester.widget<TextField>(find.byType(TextField)).decoration!.helperText,
        isNull,
      );
    });

    testWidgets('a helper does not overflow at 360 wide and text scale 1.5', (
      tester,
    ) async {
      final controller = TextEditingController();
      await pumpUiPreview(
        tester,
        Scaffold(
          body: NumberField(
            label: 'تعداد',
            unit: 'قطعه',
            controller: controller,
            helper: 'این یک راهنمای بلند برای آزمون است که باید بدون سرریز در دو یا سه خط جا بگیرد و خوانا بماند.',
          ),
        ),
        'number-field-helper',
        width: 360,
        textScale: 1.5,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
