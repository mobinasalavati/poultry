import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/app/app_strings.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/finance/application/finance_controller.dart';
import 'package:poultryfarm/features/finance/data/finance_repository.dart';
import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:poultryfarm/features/finance/presentation/finance_import_screen.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  testWidgets('shows the context label it was given', (tester) async {
    await tester.pumpWidget(
      _app(_FakeFinanceRepository(), bytes: null, contextLabel: 'مرغداری شمال · دوره ۱'),
    );

    expect(find.text('مرغداری شمال · دوره ۱'), findsOneWidget);
  });

  testWidgets('parses a picked file and previews ready and skipped rows', (tester) async {
    final repository = _FakeFinanceRepository();
    final bytes = _workbook([
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰۰'],
      ['تاریخ بد', 'روغن', '۲۰۰۰'],
    ]);
    await tester.pumpWidget(_app(repository, bytes: bytes));

    await tester.tap(find.text(AppStrings.financeImportPickFileAction));
    await tester.pump();

    expect(find.textContaining('ذرت'), findsOneWidget);
    expect(find.textContaining('روغن'), findsOneWidget);
    expect(find.text(AppStrings.financeImportConfirmAction), findsOneWidget);
  });

  testWidgets('confirming the preview saves only the ready rows', (tester) async {
    final repository = _FakeFinanceRepository();
    final bytes = _workbook([
      ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
      ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰۰'],
      ['تاریخ بد', 'روغن', '۲۰۰۰'],
    ]);
    await tester.pumpWidget(_app(repository, bytes: bytes));

    await tester.tap(find.text(AppStrings.financeImportPickFileAction));
    await tester.pump();
    await tester.tap(find.text(AppStrings.financeImportConfirmAction));
    await tester.pump();

    expect(repository.savedAllDrafts, hasLength(1));
    expect(repository.savedAllDrafts!.single.item, 'ذرت');
  });

  testWidgets('cancelling the file picker leaves the pick-file view in place', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, bytes: null));

    await tester.tap(find.text(AppStrings.financeImportPickFileAction));
    await tester.pump();

    expect(find.text(AppStrings.financeImportPickFileAction), findsOneWidget);
    expect(repository.savedAllDrafts, isNull);
  });

  testWidgets('an invalid file shows an error instead of a preview', (tester) async {
    final repository = _FakeFinanceRepository();
    await tester.pumpWidget(_app(repository, bytes: [1, 2, 3, 4]));

    await tester.tap(find.text(AppStrings.financeImportPickFileAction));
    await tester.pump();

    expect(find.text(AppStrings.financeImportPickFileAction), findsOneWidget);
    expect(find.text(AppStrings.financeImportConfirmAction), findsNothing);
  });

  group('settle-all switch', () {
    final switchFinder = find.byKey(const Key('import-settle-all'));

    testWidgets('is off by default and shows the method selector', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_FakeFinanceRepository(), bytes: null));

      expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);
      expect(find.text(AppStrings.financePaymentMethodCheck), findsOneWidget);
    });

    testWidgets('turning it on hides the method selector', (tester) async {
      await tester.pumpWidget(_app(_FakeFinanceRepository(), bytes: null));

      await tester.tap(switchFinder);
      await tester.pump();

      expect(find.text(AppStrings.financePaymentMethodCheck), findsNothing);
      expect(find.text(AppStrings.financeImportSettleAllHint), findsOneWidget);
    });

    testWidgets('on: every saved draft carries a full cash settlement', (
      tester,
    ) async {
      final repository = _FakeFinanceRepository();
      final bytes = _workbook([
        ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
        ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰۰'],
      ]);
      await tester.pumpWidget(_app(repository, bytes: bytes));

      await tester.tap(switchFinder);
      await tester.pump();
      await tester.tap(find.text(AppStrings.financeImportPickFileAction));
      await tester.pump();
      await tester.tap(find.text(AppStrings.financeImportConfirmAction));
      await tester.pump();

      final settlement = repository.savedAllDrafts!.single.settlement!;
      expect(settlement.paid.value, 500000);
      expect(settlement.counterpartyId, isNull);
    });

    testWidgets('off: drafts stay without a settlement', (tester) async {
      final repository = _FakeFinanceRepository();
      final bytes = _workbook([
        ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
        ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰۰'],
      ]);
      await tester.pumpWidget(_app(repository, bytes: bytes));

      await tester.tap(find.text(AppStrings.financeImportPickFileAction));
      await tester.pump();
      await tester.tap(find.text(AppStrings.financeImportConfirmAction));
      await tester.pump();

      expect(repository.savedAllDrafts!.single.settlement, isNull);
    });

    testWidgets('toggling in the preview re-parses the same file: a future '
        'row is skipped when on and ready when off', (tester) async {
      final repository = _FakeFinanceRepository();
      final bytes = _workbook([
        ['تاریخ', 'مورد خرید / شرح', 'مبلغ'],
        ['۱۴۰۴/۱۰/۱۱', 'ذرت', '۵۰۰۰۰۰'],
        ['۱۵۰۰/۰۱/۰۱', 'روغن', '۲۰۰۰'],
      ]);
      await tester.pumpWidget(_app(repository, bytes: bytes));
      await tester.tap(find.text(AppStrings.financeImportPickFileAction));
      await tester.pump();
      expect(find.textContaining(AppStrings.errorSettlementInFuture), findsNothing);

      await tester.tap(switchFinder);
      await tester.pump();
      expect(
        find.textContaining(AppStrings.errorSettlementInFuture),
        findsOneWidget,
      );

      await tester.tap(switchFinder);
      await tester.pump();
      expect(find.textContaining(AppStrings.errorSettlementInFuture), findsNothing);
      expect(find.textContaining('روغن'), findsOneWidget);
    });
  });
}

List<int> _workbook(List<List<String>> rows) {
  final workbook = Excel.createExcel();
  final sheet = workbook[workbook.getDefaultSheet()!];
  for (final row in rows) {
    sheet.appendRow([for (final cell in row) TextCellValue(cell)]);
  }
  return workbook.encode()!;
}

Widget _app(
  FinanceRepository repository, {
  required List<int>? bytes,
  String? contextLabel,
}) {
  return MaterialApp(
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: FinanceImportScreen(
        controller: FinanceController(repository),
        flockId: const FlockId('flock-1'),
        currencyUnit: CurrencyUnit.rial,
        contextLabel: contextLabel,
        pickFile: ({required FileType type, List<String>? allowedExtensions}) async {
          if (bytes == null) return null;
          return _FakePlatformFile(name: 'list.xlsx', bytes: Uint8List.fromList(bytes));
        },
      ),
    ),
  );
}

/// Same rationale as `backup_screen_test.dart`'s own `_FakePlatformFile`:
/// `PlatformFile` has no usable constructor in the installed version, and
/// `FinanceImportScreen` only ever calls `readAsBytes()` on the picked file.
final class _FakePlatformFile extends PlatformFile {
  _FakePlatformFile({required this.name, required this.bytes});

  final Uint8List bytes;

  @override
  final String name;

  @override
  get uri => throw UnimplementedError('unused by FinanceImportScreen');

  @override
  get xFile => throw UnimplementedError('unused by FinanceImportScreen');

  @override
  length() async => bytes.length;

  @override
  lengthSync() => bytes.length;

  @override
  readAsBytes() async => bytes;

  @override
  readAsByteStream() => Stream.value(bytes);
}

final class _FakeFinanceRepository implements FinanceRepository {
  List<FinancialEntryDraft>? savedAllDrafts;

  @override
  Future<void> save(FinancialEntryDraft draft) async {}

  @override
  Future<void> update(String id, FinancialEntryDraft draft) async {}

  @override
  Future<void> saveAll(List<FinancialEntryDraft> drafts) async {
    savedAllDrafts = drafts;
  }

  @override
  Stream<FinanceSummary> watchSummary(FlockId flockId, {DateTime? start, DateTime? end}) =>
      Stream.value(const FinanceSummary(totalExpenses: MoneyRial(0), totalIncome: MoneyRial(0)));

  @override
  Stream<List<FinancialEntry>> watchEntries(FlockId flockId) => Stream.value(const []);

  @override
  Future<void> delete(String id) async {}
}
