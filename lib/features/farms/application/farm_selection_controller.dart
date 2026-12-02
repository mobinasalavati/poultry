import 'dart:async';

import '../../../core/messages.dart';
import '../data/farm_repository.dart';
import '../data/farm_selection_store.dart';
import '../domain/farm_models.dart';

/// Owns "which farm is the user working in". The choice is persisted through
/// [FarmSelectionStore] and kept valid as farms are renamed, archived,
/// deleted, created or restored from a backup.
final class FarmSelectionController {
  FarmSelectionController({required this.farms, required this.store});

  final FarmRepository farms;
  final FarmSelectionStore store;

  final StreamController<Farm?> _changes = StreamController<Farm?>.broadcast();
  Future<void>? _starting;
  StreamSubscription<List<Farm>>? _subscription;
  Future<void> _queue = Future<void>.value();
  bool _disposed = false;
  Farm? _current;

  Farm? get current => _current;

  /// Emits the current farm to every new listener first, then each change.
  Stream<Farm?> watchCurrent() {
    late StreamController<Farm?> controller;
    StreamSubscription<Farm?>? changes;
    controller = StreamController<Farm?>(
      onListen: () {
        controller.add(_current);
        changes = _changes.stream.listen(controller.add);
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  /// Resolves the initial selection and starts following the farm list.
  /// Safe to call more than once.
  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    await _reconcile(await farms.all());
    // Reconciling is idempotent, so the first emission (the same list again,
    // or a change that raced with the line above) is simply handled too.
    _subscription = farms.watchAll().listen(
      (list) => _queue = _queue.then((_) => _reconcile(list)),
    );
  }

  Future<void> select(FarmId id) async {
    final farm = await farms.byId(id);
    if (farm == null || !farm.isActive) {
      throw StateError(CoreMessages.errorFarmNotFound);
    }
    await store.write(farm.id);
    _setCurrent(farm);
  }

  Future<void> dispose() async {
    _disposed = true;
    await _subscription?.cancel();
    await _queue;
    await _changes.close();
  }

  Future<void> _reconcile(List<Farm> farms) async {
    if (_disposed) return;
    final active = farms.where((farm) => farm.isActive).toList();
    final current = _current;
    if (current != null) {
      final still = active.where((farm) => farm.id == current.id).firstOrNull;
      if (still != null) {
        _setCurrent(still);
        return;
      }
    }
    // Initial resolution, or the current farm is archived/deleted/missing.
    // Re-read the store first: a backup restore replaces every table,
    // including lastSelectedFarmId, and that id may be valid again.
    final stored = await store.read();
    final storedFarm = stored == null
        ? null
        : active.where((farm) => farm.id == stored).firstOrNull;
    final next = storedFarm ?? active.firstOrNull;
    // Only a fallback needs writing: a still-valid stored id is never
    // overwritten (stored == next.id in that case).
    if (next != null && stored != next.id) await store.write(next.id);
    if (_disposed) return;
    _setCurrent(next);
  }

  void _setCurrent(Farm? farm) {
    if (farm == _current) return;
    _current = farm;
    if (!_changes.isClosed) _changes.add(farm);
  }
}
