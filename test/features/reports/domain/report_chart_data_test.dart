import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/daily_logs/domain/daily_log_models.dart';
import 'package:poultryfarm/features/finance/domain/finance_category_suggestions.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/reports/domain/report_chart_data.dart';
import 'package:poultryfarm/features/reports/domain/report_models.dart';

void main() {
  group('bucketUnitFor', () {
    test('maps periods to the calendar unit each of their buckets spans', () {
      expect(bucketUnitFor(ReportPeriod.daily), ChartBucketUnit.day);
      expect(bucketUnitFor(ReportPeriod.weekly), ChartBucketUnit.day);
      expect(bucketUnitFor(ReportPeriod.monthly), ChartBucketUnit.week);
      expect(bucketUnitFor(ReportPeriod.yearly), ChartBucketUnit.month);
      expect(bucketUnitFor(ReportPeriod.custom), ChartBucketUnit.month);
    });
  });

  group('buildFinanceTrend', () {
    test('buckets a weekly range into one point per day', () {
      final range = ReportRange(
        start: DateTime(2026, 3, 2),
        end: DateTime(2026, 3, 9),
      );
      final buckets = buildFinanceTrend(
        entries: [
          _entry(
            DateTime(2026, 3, 2),
            amount: 1000,
            direction: FinanceDirection.income,
          ),
          _entry(
            DateTime(2026, 3, 4),
            amount: 500,
            direction: FinanceDirection.expense,
          ),
          // Same day as the first entry: totals must accumulate, not overwrite.
          _entry(
            DateTime(2026, 3, 2),
            amount: 200,
            direction: FinanceDirection.income,
          ),
        ],
        range: range,
        unit: ChartBucketUnit.day,
      );

      expect(buckets, hasLength(7));
      expect(buckets[0].incomeRial, 1200);
      expect(buckets[0].expenseRial, 0);
      expect(buckets[2].expenseRial, 500);
      expect(buckets[2].incomeRial, 0);
      expect(
        buckets.skip(3).every((b) => b.incomeRial == 0 && b.expenseRial == 0),
        isTrue,
      );
    });

    test('buckets a monthly range into one point per week', () {
      final range = ReportRange(
        start: DateTime(2026, 3),
        end: DateTime(2026, 4),
      );
      final buckets = buildFinanceTrend(
        entries: [
          _entry(
            DateTime(2026, 3, 1),
            amount: 100,
            direction: FinanceDirection.income,
          ),
          // Eight days later: the second week bucket.
          _entry(
            DateTime(2026, 3, 9),
            amount: 300,
            direction: FinanceDirection.expense,
          ),
        ],
        range: range,
        unit: ChartBucketUnit.week,
      );

      expect(buckets, hasLength(5));
      expect(buckets[0].incomeRial, 100);
      expect(buckets[1].expenseRial, 300);
    });

    test('buckets a yearly range into one point per month', () {
      final range = ReportRange(start: DateTime(2026), end: DateTime(2027));
      final buckets = buildFinanceTrend(
        entries: [
          _entry(
            DateTime(2026, 1, 15),
            amount: 100,
            direction: FinanceDirection.income,
          ),
          _entry(
            DateTime(2026, 6, 3),
            amount: 250,
            direction: FinanceDirection.expense,
          ),
        ],
        range: range,
        unit: ChartBucketUnit.month,
      );

      expect(buckets, hasLength(12));
      expect(buckets[0].incomeRial, 100);
      expect(buckets[5].expenseRial, 250);
    });

    test('ignores entries outside the range', () {
      final range = ReportRange(
        start: DateTime(2026, 3),
        end: DateTime(2026, 4),
      );
      final buckets = buildFinanceTrend(
        entries: [
          _entry(
            DateTime(2026, 5, 1),
            amount: 999,
            direction: FinanceDirection.income,
          ),
        ],
        range: range,
        unit: ChartBucketUnit.week,
      );

      expect(
        buckets.every((b) => b.incomeRial == 0 && b.expenseRial == 0),
        isTrue,
      );
    });
  });

  group('buildMortalityTrend', () {
    test('buckets a weekly range into one point per day', () {
      final range = ReportRange(
        start: DateTime(2026, 3, 2),
        end: DateTime(2026, 3, 9),
      );
      final buckets = buildMortalityTrend(
        logs: [
          _log(DateTime(2026, 3, 2), mortalityCount: 4),
          _log(DateTime(2026, 3, 4), mortalityCount: 2),
          // Same day as the first entry: totals must accumulate, not overwrite.
          _log(DateTime(2026, 3, 2), mortalityCount: 1),
        ],
        range: range,
        unit: ChartBucketUnit.day,
      );

      expect(buckets, hasLength(7));
      expect(buckets[0].mortalityCount, 5);
      expect(buckets[2].mortalityCount, 2);
      expect(buckets.skip(3).every((b) => b.mortalityCount == 0), isTrue);
    });

    test('buckets a monthly range into one point per week', () {
      final range = ReportRange(
        start: DateTime(2026, 3),
        end: DateTime(2026, 4),
      );
      final buckets = buildMortalityTrend(
        logs: [
          _log(DateTime(2026, 3, 1), mortalityCount: 3),
          // Eight days later: the second week bucket.
          _log(DateTime(2026, 3, 9), mortalityCount: 6),
        ],
        range: range,
        unit: ChartBucketUnit.week,
      );

      expect(buckets, hasLength(5));
      expect(buckets[0].mortalityCount, 3);
      expect(buckets[1].mortalityCount, 6);
    });

    test('buckets a yearly range into one point per month', () {
      final range = ReportRange(start: DateTime(2026), end: DateTime(2027));
      final buckets = buildMortalityTrend(
        logs: [
          _log(DateTime(2026, 1, 15), mortalityCount: 2),
          _log(DateTime(2026, 6, 3), mortalityCount: 7),
        ],
        range: range,
        unit: ChartBucketUnit.month,
      );

      expect(buckets, hasLength(12));
      expect(buckets[0].mortalityCount, 2);
      expect(buckets[5].mortalityCount, 7);
    });

    test('ignores logs outside the range', () {
      final range = ReportRange(
        start: DateTime(2026, 3),
        end: DateTime(2026, 4),
      );
      final buckets = buildMortalityTrend(
        logs: [_log(DateTime(2026, 5, 1), mortalityCount: 9)],
        range: range,
        unit: ChartBucketUnit.week,
      );

      expect(buckets.every((b) => b.mortalityCount == 0), isTrue);
    });
  });

  group('buildExpenseByCategory', () {
    test('sums expenses per category, descending, excluding income', () {
      final result = buildExpenseByCategory([
        _entry(
          DateTime(2026, 1, 1),
          amount: 100,
          direction: FinanceDirection.expense,
          category: 'دان',
        ),
        _entry(
          DateTime(2026, 1, 2),
          amount: 300,
          direction: FinanceDirection.expense,
          category: 'دارو',
        ),
        _entry(
          DateTime(2026, 1, 3),
          amount: 50,
          direction: FinanceDirection.expense,
          category: 'دان',
        ),
        _entry(
          DateTime(2026, 1, 4),
          amount: 999999,
          direction: FinanceDirection.income,
          category: 'فروش',
        ),
      ]);

      expect(result, hasLength(2));
      expect(result[0].category, 'دارو');
      expect(result[0].amountRial, 300);
      expect(result[1].category, 'دان');
      expect(result[1].amountRial, 150);
    });

    test('returns an empty list when there are no expenses', () {
      expect(buildExpenseByCategory(const []), isEmpty);
    });
  });

  group('capCategoriesForChart', () {
    test('returns categories unchanged when under maxSlices', () {
      final categories = [_category('دان', 500), _category('دارو', 300)];

      final result = capCategoriesForChart(
        categories: categories,
        otherLabel: 'سایر',
      );

      expect(result, categories);
    });

    test('returns categories unchanged when exactly at maxSlices', () {
      final categories = [
        _category('a', 600),
        _category('b', 500),
        _category('c', 400),
        _category('d', 300),
        _category('e', 200),
        _category('f', 100),
      ];

      final result = capCategoriesForChart(
        categories: categories,
        otherLabel: 'سایر',
        maxSlices: 6,
      );

      expect(result, categories);
    });

    test('folds everything past maxSlices - 1 into one "other" slice', () {
      final categories = [
        _category('a', 600),
        _category('b', 500),
        _category('c', 400),
        _category('d', 300),
        _category('e', 200),
        _category('f', 100),
        _category('g', 50),
      ];

      final result = capCategoriesForChart(
        categories: categories,
        otherLabel: 'سایر',
        maxSlices: 6,
      );

      expect(result, hasLength(6));
      expect(result.take(5).toList(), categories.take(5).toList());
      expect(result[5].category, 'سایر');
      expect(result[5].amountRial, 150); // 100 (f) + 50 (g)
    });

    test('returns an empty list unchanged', () {
      final result = capCategoriesForChart(
        categories: const [],
        otherLabel: 'سایر',
      );

      expect(result, isEmpty);
    });

    test('the synthetic "other" label is neither a suggested category nor a '
        'kept category name', () {
      // A farmer category called «سایر» that is big enough to stay a kept
      // slice must stay distinguishable from the folded slice, on screen and
      // in the PDF legend alike.
      final categories = [
        for (var i = 0; i < 4; i++)
          CategoryAmount(category: 'دسته $i', amountRial: 3000 - i),
        const CategoryAmount(category: 'سایر', amountRial: 2000),
        for (var i = 4; i < 6; i++)
          CategoryAmount(category: 'دسته $i', amountRial: 1000 - i),
        const CategoryAmount(category: 'کارگر', amountRial: 5),
      ];
      final result = capCategoriesForChart(
        categories: categories,
        otherLabel: AppStrings.reportsOtherCategoryLabel,
      );
      final names = result.map((c) => c.category).toList();
      expect(names.toSet().length, names.length);

      // Nor may it equal anything the app suggests as a category.
      final suggested = {
        ...expenseCategoryGroups.values.expand((group) => group),
        ...incomeCategorySuggestions,
        'سایر',
      };
      expect(suggested, isNot(contains(AppStrings.reportsOtherCategoryLabel)));
    });
  });

  group('expenseEntriesForCategory', () {
    final day = DateTime(2026, 3, 2);

    test('keeps only expense entries of exactly that category, in order', () {
      final a = _entry(
        day,
        amount: 3,
        direction: FinanceDirection.expense,
        category: 'دان',
      );
      final b = _entry(
        day,
        amount: 2,
        direction: FinanceDirection.expense,
        category: 'دارو',
      );
      final c = _entry(
        day,
        amount: 1,
        direction: FinanceDirection.expense,
        category: 'دان',
      );
      expect(expenseEntriesForCategory([a, b, c], 'دان'), [a, c]);
    });

    test('never includes income entries that share the category name', () {
      final income = _entry(
        day,
        amount: 9,
        direction: FinanceDirection.income,
        category: 'دان',
      );
      final expense = _entry(
        day,
        amount: 4,
        direction: FinanceDirection.expense,
        category: 'دان',
      );
      expect(expenseEntriesForCategory([income, expense], 'دان'), [expense]);
    });

    test('treats a trailing-space category as a different category', () {
      final spaced = _entry(
        day,
        amount: 5,
        direction: FinanceDirection.expense,
        category: 'دان ',
      );
      final exact = _entry(
        day,
        amount: 6,
        direction: FinanceDirection.expense,
        category: 'دان',
      );
      expect(expenseEntriesForCategory([spaced, exact], 'دان'), [exact]);
    });

    test('is empty for an unknown category', () {
      final e = _entry(
        day,
        amount: 5,
        direction: FinanceDirection.expense,
        category: 'دان',
      );
      expect(expenseEntriesForCategory([e], 'نیست'), isEmpty);
    });
  });
}

FinancialEntry _entry(
  DateTime entryDate, {
  required int amount,
  required FinanceDirection direction,
  String category = 'دسته',
}) => FinancialEntry(
  id: 'e-${entryDate.millisecondsSinceEpoch}-$amount',
  flockId: const FlockId('flock-1'),
  category: category,
  amount: MoneyRial(amount),
  direction: direction,
  entryDate: entryDate,
  paymentMethod: PaymentMethod.cash,
);

DailyLog _log(DateTime date, {required int mortalityCount}) => DailyLog(
  flockId: const FlockId('flock-1'),
  date: date,
  mortalityCount: mortalityCount,
  feedKg: 0,
  waterLiters: 0,
);

CategoryAmount _category(String name, int amountRial) =>
    CategoryAmount(category: name, amountRial: amountRial);
