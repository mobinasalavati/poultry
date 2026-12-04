import '../../../app/app_strings.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/format/persian_numerals.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_format.dart';
import '../domain/report_event_models.dart';

/// One piece of the karnameh «تعداد» line. A [warning] segment is drawn with
/// the warning colour (and is still readable without it).
final class KarnamehSegment {
  const KarnamehSegment(this.text, {this.warning = false});

  final String text;
  final bool warning;
}

/// The label that opens the «تعداد» line: the day form for a single-day report.
String karnamehSummaryPrefix({required bool isDaily}) => isDaily
    ? AppStrings.reportsKarnamehDayPrefix
    : AppStrings.reportsKarnamehPeriodPrefix;

String _n(int value) => toPersianDigits(groupThousands('$value'));

/// The segments of the karnameh «تعداد» line, in display order.
List<KarnamehSegment> karnamehSummarySegments(
  KarnamehSummary summary, {
  required bool isAllFarms,
}) {
  final segments = <KarnamehSegment>[];
  if (summary.activeDays > 0) {
    final recorded = summary.recordedDays < summary.activeDays
        ? summary.recordedDays
        : summary.activeDays;
    final unit = isAllFarms
        ? AppStrings.reportsKarnamehFlockDaysRecordedSuffix
        : AppStrings.reportsKarnamehDaysRecordedSuffix;
    segments.add(
      KarnamehSegment(
        '${_n(recorded)}${AppStrings.reportsKarnamehOf}'
        '${_n(summary.activeDays)}$unit',
      ),
    );
    final missing = summary.activeDays - summary.recordedDays;
    if (missing > 0) {
      segments.add(
        KarnamehSegment(
          '${_n(missing)}${AppStrings.reportsKarnamehMissingSuffix}',
          warning: true,
        ),
      );
    }
  }
  if (summary.sales > 0) {
    segments.add(
      KarnamehSegment(
        '${_n(summary.sales)}${AppStrings.reportsKarnamehSalesSuffix}',
      ),
    );
  }
  if (summary.medications > 0) {
    segments.add(
      KarnamehSegment(
        '${_n(summary.medications)}'
        '${AppStrings.reportsKarnamehMedicationSuffix}',
      ),
    );
  }
  if (summary.expenses > 0) {
    segments.add(
      KarnamehSegment(
        '${_n(summary.expenses)}${AppStrings.reportsKarnamehExpensesSuffix}',
      ),
    );
  }
  if (segments.isEmpty) {
    segments.add(
      const KarnamehSegment(AppStrings.reportsKarnamehNoActiveFlock),
    );
  }
  return segments;
}

String reportEventLetter(ReportEventKind kind) => switch (kind) {
  ReportEventKind.arrival => AppStrings.reportEventLetterArrival,
  ReportEventKind.closeout => AppStrings.reportEventLetterCloseout,
  ReportEventKind.sale => AppStrings.reportEventLetterSale,
  ReportEventKind.medication => AppStrings.reportEventLetterMedication,
  ReportEventKind.highMortality => AppStrings.reportEventLetterHighMortality,
};

String reportEventName(ReportEventKind kind) => switch (kind) {
  ReportEventKind.arrival => AppStrings.reportEventNameArrival,
  ReportEventKind.closeout => AppStrings.reportEventNameCloseout,
  ReportEventKind.sale => AppStrings.reportEventNameSale,
  ReportEventKind.medication => AppStrings.reportEventNameMedication,
  ReportEventKind.highMortality => AppStrings.reportEventNameHighMortality,
};

/// The detail line of an event; money is unsigned via [formatMoney].
String reportEventDetail(ReportEvent event, CurrencyUnit unit) {
  switch (event.kind) {
    case ReportEventKind.sale:
      final birds =
          '${_n(event.count ?? 0)}${AppStrings.reportsEventBirdsSuffix}';
      final amount = event.amount;
      if (amount == null) return birds;
      return '$birds${AppStrings.reportsKarnamehSeparator}'
          '${formatMoney(amount, unit)}';
    case ReportEventKind.medication:
      final title = event.title ?? '';
      final scheduled = event.scheduledDay;
      if (scheduled == null) return title;
      return '$title${AppStrings.reportsKarnamehSeparator}'
          '${AppStrings.reportsEventScheduledOnPrefix}'
          '${formatJalali(scheduled)}';
    case ReportEventKind.highMortality:
      return '${_n(event.count ?? 0)}${AppStrings.reportsEventDeadSuffix}';
    case ReportEventKind.arrival:
      return '${AppStrings.reportsEventInitialBirdsPrefix}'
          '${_n(event.count ?? 0)}';
    case ReportEventKind.closeout:
      return AppStrings.reportsEventCloseoutDetail;
  }
}

/// The screen-reader label of an event marker.
String reportEventSemanticsLabel(
  ReportEvent event,
  CurrencyUnit unit, {
  required bool withFarm,
}) {
  final parts = <String>[
    formatJalali(event.day),
    reportEventName(event.kind),
    reportEventDetail(event, unit),
  ];
  final farm = event.farmName;
  if (withFarm && farm != null) parts.add(farm);
  return parts.join(AppStrings.reportsKarnamehSeparator);
}
