import '../../flocks/domain/flock_models.dart';
import '../data/farm_repository.dart';
import '../domain/farm_models.dart';
import '../domain/farm_overview.dart';

/// What widgets call to manage farms; they never touch [FarmRepository].
final class FarmController {
  FarmController(this._repository);

  final FarmRepository _repository;

  Future<Farm> create(FarmDraft draft) => _repository.create(draft);

  Future<Farm?> byId(FarmId id) => _repository.byId(id);

  Future<List<Farm>> all() => _repository.all();

  Stream<List<Farm>> watchAll() => _repository.watchAll();

  Stream<List<FarmOverview>> watchOverviews() => _repository.watchOverviews();

  Future<void> update(FarmId id, {String? name, FarmKind? kind}) =>
      _repository.update(id, name: name, kind: kind);

  Future<void> archive(FarmId id) => _repository.archive(id);

  Future<void> reactivate(FarmId id) => _repository.reactivate(id);

  Future<void> delete(FarmId id) => _repository.delete(id);

  Future<String?> notificationLabelForFlock(FlockId flockId) =>
      _repository.notificationLabelForFlock(flockId);
}
