import '../data/counterparty_repository.dart';
import '../domain/settlement_models.dart';

final class CounterpartyController {
  CounterpartyController(this._repository);

  final CounterpartyRepository _repository;

  Stream<List<Counterparty>> watchAll({bool includeArchived = false}) =>
      _repository.watchAll(includeArchived: includeArchived);

  Future<Counterparty> create(CounterpartyDraft draft) =>
      _repository.create(_clean(draft));

  Future<void> update(String id, CounterpartyDraft draft) =>
      _repository.update(id, _clean(draft));

  Future<void> setArchived(String id, bool archived) =>
      _repository.setArchived(id, archived);

  Stream<List<CounterpartyBalance>> watchBalances() =>
      _repository.watchBalances();

  Stream<int> watchUnreviewedDealCount() =>
      _repository.watchUnreviewedDealCount();

  CounterpartyDraft _clean(CounterpartyDraft draft) => CounterpartyDraft(
        name: draft.name.trim(),
        phone: _blankToNull(draft.phone),
        note: _blankToNull(draft.note),
      );

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
