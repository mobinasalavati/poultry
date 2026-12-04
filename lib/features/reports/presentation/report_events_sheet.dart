import 'package:flutter/material.dart';

import '../../../app/app_strings.dart';
import '../../../app/design/tokens.dart';
import '../../../core/date/jalali_date_service.dart';
import '../../../core/money/money.dart';
import '../application/report_chart_labels.dart';
import '../application/report_karnameh_text.dart';
import '../domain/report_chart_data.dart';
import '../domain/report_event_models.dart';
import 'report_event_markers.dart';

/// Read-only list of the karnameh events of the report range, grouped by chart
/// bucket. On first layout the group of [initialBucket] is scrolled into view
/// (or the nearest following bucket with events, else the nearest earlier one).
class ReportEventsSheet extends StatefulWidget {
  const ReportEventsSheet({
    required this.events,
    required this.unit,
    required this.bucketStarts,
    required this.initialBucket,
    required this.isAllFarms,
    required this.currencyUnit,
    super.key,
  });

  final List<ReportEvent> events;
  final ChartBucketUnit unit;
  final List<DateTime> bucketStarts;
  final int initialBucket;
  final bool isAllFarms;
  final CurrencyUnit currencyUnit;

  @override
  State<ReportEventsSheet> createState() => _ReportEventsSheetState();
}

class _ReportEventsSheetState extends State<ReportEventsSheet> {
  final Map<int, GlobalKey> _keys = {};

  Map<int, List<ReportEvent>> _grouped() {
    final groups = <int, List<ReportEvent>>{};
    for (final event in widget.events) {
      groups.putIfAbsent(event.bucket, () => []).add(event);
    }
    return Map.fromEntries(
      groups.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
  }

  int? _targetBucket(Iterable<int> buckets) {
    int? later;
    int? earlier;
    for (final b in buckets) {
      if (b >= widget.initialBucket) {
        if (later == null || b < later) later = b;
      } else if (earlier == null || b > earlier) {
        earlier = b;
      }
    }
    return later ?? earlier;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _targetBucket(_keys.keys);
      final context = target == null ? null : _keys[target]?.currentContext;
      if (context != null) {
        Scrollable.ensureVisible(context);
      }
    });
  }

  String _headerOf(int bucket) {
    final starts = widget.bucketStarts;
    if (bucket < 0 || bucket >= starts.length) return '';
    return chartBucketLabel(widget.unit, starts[bucket], bucket);
  }

  @override
  Widget build(BuildContext context) {
    final groups = _grouped();
    _keys.removeWhere((bucket, _) => !groups.containsKey(bucket));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.reportsEventsSheetTitle, style: AppTypography.title),
          const SizedBox(height: AppSpacing.md),
          if (groups.isEmpty)
            const Text(
              AppStrings.reportsEventsNoneMessage,
              style: AppTypography.body,
            ),
          for (final entry in groups.entries) ...[
            Padding(
              key: _keys.putIfAbsent(entry.key, GlobalKey.new),
              padding: const EdgeInsets.only(
                top: AppSpacing.md,
                bottom: AppSpacing.sm,
              ),
              child: Semantics(
                header: true,
                child: Text(_headerOf(entry.key), style: AppTypography.label),
              ),
            ),
            for (final event in entry.value)
              _EventRow(
                event: event,
                isAllFarms: widget.isAllFarms,
                currencyUnit: widget.currencyUnit,
              ),
          ],
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.event,
    required this.isAllFarms,
    required this.currencyUnit,
  });

  final ReportEvent event;
  final bool isAllFarms;
  final CurrencyUnit currencyUnit;

  @override
  Widget build(BuildContext context) {
    final farm = event.farmName;
    return Semantics(
      label: reportEventSemanticsLabel(
        event,
        currencyUnit,
        withFarm: isAllFarms,
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReportEventGlyph(kind: event.kind, size: AppSpacing.xl),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reportEventName(event.kind), style: AppTypography.body),
                  Text(
                    reportEventDetail(event, currencyUnit),
                    style: AppTypography.label,
                  ),
                  Text(formatJalali(event.day), style: AppTypography.label),
                  if (isAllFarms && farm != null)
                    Text(farm, style: AppTypography.label),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens [ReportEventsSheet] as a bottom sheet.
Future<void> showReportEventsSheet({
  required BuildContext context,
  required List<ReportEvent> events,
  required ChartBucketUnit unit,
  required List<DateTime> bucketStarts,
  required int initialBucket,
  required bool isAllFarms,
  required CurrencyUnit currencyUnit,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => SafeArea(
    child: ReportEventsSheet(
      events: events,
      unit: unit,
      bucketStarts: bucketStarts,
      initialBucket: initialBucket,
      isAllFarms: isAllFarms,
      currencyUnit: currencyUnit,
    ),
  ),
);
