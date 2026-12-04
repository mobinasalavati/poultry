import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/app/design/tokens.dart';
import 'package:poultryfarm/features/reports/domain/report_event_models.dart';
import 'package:poultryfarm/features/reports/presentation/report_karnameh_summary.dart';

import '../../../support/ui_preview.dart';

void main() {
  const summary = KarnamehSummary(
    recordedDays: 20,
    activeDays: 30,
    sales: 2,
    medications: 3,
    expenses: 12,
  );

  Future<void> pumpLine(
    WidgetTester tester, {
    bool isDaily = false,
    bool isAllFarms = false,
    KarnamehSummary value = summary,
  }) => pumpUiPreview(
    tester,
    Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ReportKarnamehSummaryLine(
          summary: value,
          isAllFarms: isAllFarms,
          isDaily: isDaily,
        ),
      ),
    ),
    'report_karnameh_summary',
    width: 360,
    textScale: 1.5,
  );

  testWidgets('does not overflow at width 360 and scale 1.5', (tester) async {
    await pumpLine(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(ReportKarnamehSummaryLine), findsOneWidget);
  });

  testWidgets('shows the period prefix, or the day prefix when daily', (
    tester,
  ) async {
    await pumpLine(tester);
    expect(find.text(AppStrings.reportsKarnamehPeriodPrefix), findsOneWidget);
    expect(find.text(AppStrings.reportsKarnamehDayPrefix), findsNothing);

    await pumpLine(tester, isDaily: true);
    expect(find.text(AppStrings.reportsKarnamehDayPrefix), findsOneWidget);
    expect(find.text(AppStrings.reportsKarnamehPeriodPrefix), findsNothing);
  });

  testWidgets('the missing-days segment is drawn in the warning colour', (
    tester,
  ) async {
    await pumpLine(tester);
    final warning = tester
        .widgetList<Text>(find.byType(Text))
        .where((text) => text.textSpan?.style?.color == AppColors.rust)
        .toList();
    expect(warning, hasLength(1));
    expect(
      warning.single.textSpan!.toPlainText(),
      contains(AppStrings.reportsKarnamehMissingSuffix),
    );
  });

  testWidgets('the separator is never a child of its own', (tester) async {
    await pumpLine(tester);
    expect(find.text(AppStrings.reportsKarnamehSeparator), findsNothing);
    expect(find.text(AppStrings.reportsKarnamehSeparator.trim()), findsNothing);
    // It trails the preceding segment instead.
    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
        .toList();
    expect(
      texts.where((t) => t.endsWith(AppStrings.reportsKarnamehSeparator)),
      isNotEmpty,
    );
    expect(
      texts.where((t) => t.startsWith(AppStrings.reportsKarnamehSeparator)),
      isEmpty,
    );
    expect(texts.last.endsWith(AppStrings.reportsKarnamehSeparator), isFalse);
  });
}
