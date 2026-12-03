import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/features/finance/domain/settlement_invariants.dart';

LedgerDeal deal(
  String id, {
  int amount = 100,
  String direction = 'income',
  String? counterparty = 'c1',
  DateTime? day,
  bool tracked = true,
}) => LedgerDeal(
  id: id,
  amountRial: amount,
  direction: direction,
  counterpartyId: counterparty,
  day: day ?? DateTime.utc(2026, 1, 10),
  tracked: tracked,
);

LedgerDocument doc(
  String id,
  List<({String entryId, int amountRial})> shares, {
  int? amount,
  String direction = 'receipt',
  String? counterparty = 'c1',
  DateTime? day,
  String method = 'cash',
  String? origin,
}) => LedgerDocument(
  id: id,
  direction: direction,
  counterpartyId: counterparty,
  day: day ?? DateTime.utc(2026, 1, 11),
  amountRial: amount ?? shares.fold(0, (sum, s) => sum + s.amountRial),
  method: method,
  originEntryId: origin,
  allocations: shares,
);

({String entryId, int amountRial}) share(String entryId, int amount) =>
    (entryId: entryId, amountRial: amount);

SettlementViolation? check(
  List<LedgerDeal> deals,
  List<LedgerDocument> documents,
) => findSettlementViolation(deals: deals, documents: documents);

void main() {
  test('a consistent ledger returns null', () {
    expect(
      check(
        [deal('e1'), deal('e2', amount: 50)],
        [
          doc('d1', [share('e1', 60), share('e2', 20)]),
          doc('d2', [share('e1', 40)]),
        ],
      ),
      isNull,
    );
  });

  test('a deal over-allocated by its documents is a violation', () {
    expect(
      check(
        [deal('e1')],
        [
          doc('d1', [share('e1', 60)]),
          doc('d2', [share('e1', 50)]),
        ],
      ),
      SettlementViolation.dealOverAllocated,
    );
  });

  test('a document whose shares do not add up to its amount is a violation',
      () {
    expect(
      check(
        [deal('e1')],
        [
          doc('d1', [share('e1', 60)], amount: 70),
        ],
      ),
      SettlementViolation.sharesDoNotAddUp,
    );
  });

  test('a zero share or a zero document is a violation', () {
    expect(
      check(
        [deal('e1'), deal('e2')],
        [
          doc('d1', [share('e1', 60), share('e2', 0)]),
        ],
      ),
      SettlementViolation.nonPositiveAmount,
    );
    expect(
      check(
        [deal('e1')],
        [doc('d1', [], amount: 0)],
      ),
      SettlementViolation.nonPositiveAmount,
    );
  });

  test('a document dated the day before its deal is a violation', () {
    expect(
      check(
        [deal('e1', day: DateTime.utc(2026, 1, 12))],
        [
          doc('d1', [share('e1', 10)], day: DateTime.utc(2026, 1, 11)),
        ],
      ),
      SettlementViolation.documentBeforeDeal,
    );
  });

  test('an income deal on a payment document is a violation', () {
    expect(
      check(
        [deal('e1')],
        [
          doc('d1', [share('e1', 10)], direction: 'payment'),
        ],
      ),
      SettlementViolation.directionMismatch,
    );
  });

  test('a deal of another counterparty is a violation', () {
    expect(
      check(
        [deal('e1', counterparty: 'c2')],
        [
          doc('d1', [share('e1', 10)]),
        ],
      ),
      SettlementViolation.partyMismatch,
    );
  });

  test('a counterparty-less document may pay one counterparty-less deal', () {
    expect(
      check(
        [deal('e1', counterparty: null)],
        [
          doc('d1', [share('e1', 100)], counterparty: null),
        ],
      ),
      isNull,
    );
  });

  test('a counterparty-less document with two allocations is a violation',
      () {
    expect(
      check(
        [deal('e1', counterparty: null), deal('e2', counterparty: null)],
        [
          doc('d1', [share('e1', 10), share('e2', 10)], counterparty: null),
        ],
      ),
      SettlementViolation.partyMismatch,
    );
  });

  test('a counterparty-less document on a deal that has a counterparty is a '
      'violation', () {
    expect(
      check(
        [deal('e1')],
        [
          doc('d1', [share('e1', 10)], counterparty: null),
        ],
      ),
      SettlementViolation.partyMismatch,
    );
  });

  test('an allocation to an untracked deal is a violation', () {
    expect(
      check(
        [deal('e1', tracked: false)],
        [
          doc('d1', [share('e1', 10)]),
        ],
      ),
      SettlementViolation.untrackedDeal,
    );
  });

  test('a tracked deal with a balance and no counterparty is a violation', () {
    expect(
      check([deal('e1', counterparty: null)], const []),
      SettlementViolation.balanceWithoutCounterparty,
    );
  });

  test('a fully settled tracked deal needs no counterparty', () {
    expect(
      check(
        [deal('e1', counterparty: null)],
        [
          doc('d1', [share('e1', 100)], counterparty: null),
        ],
      ),
      isNull,
    );
  });

  test('the same (document, deal) pair twice is a violation', () {
    expect(
      check(
        [deal('e1')],
        [
          doc('d1', [share('e1', 10), share('e1', 20)]),
        ],
      ),
      SettlementViolation.duplicatePair,
    );
  });

  test('an unknown method or direction is a violation', () {
    expect(
      check(
        [deal('e1')],
        [
          doc('d1', [share('e1', 10)], method: 'bitcoin'),
        ],
      ),
      SettlementViolation.unknownValue,
    );
    expect(
      check(
        [deal('e1')],
        [
          doc('d1', [share('e1', 10)], direction: 'refund'),
        ],
      ),
      SettlementViolation.unknownValue,
    );
  });

  test('an origin document with two allocations, or whose allocation is on '
      'another entry, is a violation', () {
    expect(
      check(
        [deal('e1'), deal('e2')],
        [
          doc('d1', [share('e1', 10), share('e2', 10)], origin: 'e1'),
        ],
      ),
      SettlementViolation.badOriginShape,
    );
    expect(
      check(
        [deal('e1'), deal('e2')],
        [
          doc('d1', [share('e2', 10)], origin: 'e1'),
        ],
      ),
      SettlementViolation.badOriginShape,
    );
  });

  test('an origin document with its one allocation on its entry is fine', () {
    expect(
      check(
        [deal('e1')],
        [
          doc('d1', [share('e1', 100)], origin: 'e1'),
        ],
      ),
      isNull,
    );
  });

  test('an entry stored as 11th 20:30Z and a document on the 11th compare as '
      'the same day', () {
    expect(
      check(
        [deal('e1', day: DateTime.utc(2026, 1, 11, 20, 30))],
        [
          doc('d1', [share('e1', 10)], day: DateTime.utc(2026, 1, 11)),
        ],
      ),
      isNull,
    );
    expect(dealDay(DateTime.utc(2026, 1, 11, 20, 30)), DateTime.utc(2026, 1, 11));
  });
}
