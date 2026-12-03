import '../../../core/date/day_key.dart';
import '../data/settlement_repository.dart';
import '../domain/finance_models.dart';
import '../domain/settlement_calculations.dart';
import '../domain/settlement_models.dart';

final class SettlementController {
  SettlementController(this._repository, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final SettlementRepository _repository;
  final DateTime Function() _now;

  Stream<List<Settlement>> watchFor(String counterpartyId) =>
      _repository.watchFor(counterpartyId);

  Future<List<OpenDeal>> openDealsFor(
    String counterpartyId,
    SettlementDirection direction, {
    String? includingSettlementId,
  }) =>
      _repository.openDealsFor(
        counterpartyId,
        direction,
        includingSettlementId: includingSettlementId,
      );

  /// Validates first, so the user gets the message before the data layer
  /// would give it. Repository `StateError`s propagate unchanged.
  Future<Settlement> create(SettlementDraft draft) async {
    final normalized = _normalize(draft);
    await _validate(normalized);
    return _repository.create(normalized);
  }

  Future<void> update(String settlementId, SettlementDraft draft) async {
    final normalized = _normalize(draft);
    await _validate(normalized, includingSettlementId: settlementId);
    await _repository.update(settlementId, normalized);
  }

  Future<void> delete(String settlementId) => _repository.delete(settlementId);

  Future<void> settleLegacyEntry(
    String entryId,
    DealSettlement settlement, {
    DateTime? paidOn,
    DateTime? dueDate,
  }) =>
      _repository.settleLegacyEntry(
        entryId,
        settlement,
        paidOn: paidOn == null ? null : calendarDay(paidOn),
        dueDate: dueDate == null ? null : calendarDay(dueDate),
      );

  /// A picked date is a calendar day (a Jalali pick is local midnight).
  SettlementDraft _normalize(SettlementDraft draft) => SettlementDraft(
        direction: draft.direction,
        counterpartyId: draft.counterpartyId,
        date: calendarDay(draft.date),
        amount: draft.amount,
        method: draft.method,
        note: draft.note,
        allocations: draft.allocations,
      );

  Future<void> _validate(
    SettlementDraft draft, {
    String? includingSettlementId,
  }) async {
    final counterpartyId = draft.counterpartyId;
    if (counterpartyId == null) return;
    final open = await _repository.openDealsFor(
      counterpartyId,
      draft.direction,
      includingSettlementId: includingSettlementId,
    );
    final message = validateSettlementDraft(
      draft,
      deals: {for (final deal in open) deal.entry.id: deal},
      today: _now(),
    );
    if (message != null) throw StateError(message);
  }
}
