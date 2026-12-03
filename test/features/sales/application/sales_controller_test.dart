import 'package:poultryfarm/features/finance/domain/finance_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/money/money.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';
import 'package:poultryfarm/features/sales/application/sales_controller.dart';
import 'package:poultryfarm/features/sales/domain/sale_models.dart';

import '../../../support/fakes.dart';

const flockId = FlockId('flock-1');

SaleDraft draft({DateTime? date, String? adopt}) => SaleDraft(
  flockId: flockId,
  date: date ?? DateTime(2026, 12, 3),
  birds: 10,
  totalAmount: const MoneyRial(1000),
  adoptEntryId: adopt,
);

void main() {
  late FakeSalesRepository sales;
  late FakeStockRepository stock;
  late SalesController controller;

  setUp(() {
    sales = FakeSalesRepository();
    stock = FakeStockRepository(live: 70, sold: 30);
    controller = SalesController(sales, stock);
  });

  test('save without an editing id creates', () async {
    await controller.save(draft());

    expect(sales.created, hasLength(1));
    expect(sales.updated, isEmpty);
  });

  test('save with an editing id updates', () async {
    await controller.save(draft(), editingId: 'sale-9');

    expect(sales.updated.single.$1, 'sale-9');
    expect(sales.created, isEmpty);
  });

  test('the date reaching the repository is the picked calendar day, not '
      'a UTC conversion of local midnight', () async {
    await controller.save(draft(date: DateTime(2026, 12, 3)));

    final saved = sales.created.single.date;
    expect(saved, DateTime.utc(2026, 12, 3));
    expect(saved.isUtc, isTrue);
  });

  test('the adopt id and every other field pass through', () async {
    await controller.save(draft(adopt: 'entry-1'));

    final saved = sales.created.single;
    expect(saved.adoptEntryId, 'entry-1');
    expect(saved.birds, 10);
    expect(saved.totalAmount.value, 1000);
  });

  test('repository errors propagate unchanged', () async {
    sales.error = StateError('stock');
    await expectLater(controller.save(draft()), throwsA(isA<StateError>()));
    sales.error = ArgumentError('bad');
    await expectLater(controller.save(draft()), throwsA(isA<ArgumentError>()));
  });

  test('delete, live birds and sold birds delegate', () async {
    await controller.delete('sale-1');
    expect(sales.deleted, ['sale-1']);
    expect(await controller.liveBirds(flockId), 70);
    expect(await controller.watchSoldBirds(flockId).first, 30);
  });

  test('applies calendarDay to the due date and passes the settlement', () async {
    await controller.save(
      SaleDraft(
        flockId: flockId,
        date: DateTime(2026, 12, 3),
        birds: 10,
        totalAmount: const MoneyRial(1000),
        dueDate: DateTime(2026, 12, 20),
        settlement: const DealSettlement(paid: MoneyRial(1000)),
      ),
    );

    final saved = sales.created.single;
    expect(saved.dueDate, DateTime.utc(2026, 12, 20));
    expect(saved.settlement!.paid.value, 1000);
  });
  test('passes the due date and settlement into the draft', () async {
    await controller.save(
      SaleDraft(
        flockId: flockId,
        date: DateTime(2026, 12, 3),
        birds: 10,
        totalAmount: const MoneyRial(1000),
        settlement: const DealSettlement(
          counterpartyId: 'a',
          paid: MoneyRial(300),
        ),
        dueDate: DateTime(2026, 12, 20),
      ),
    );

    final saved = sales.created.single;
    expect(saved.settlement!.counterpartyId, 'a');
    expect(saved.settlement!.paid.value, 300);
    expect(saved.dueDate, DateTime.utc(2026, 12, 20));
  });
}
