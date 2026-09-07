import 'package:flutter_test/flutter_test.dart';
import 'package:poultryfarm/core/messages.dart';
import 'package:poultryfarm/features/flocks/application/flock_controller.dart';
import 'package:poultryfarm/features/flocks/data/flock_repository.dart';
import 'package:poultryfarm/features/flocks/domain/flock_models.dart';

void main() {
  test('creates an active flock through the repository', () async {
    final repository = _FakeFlockRepository();
    final controller = FlockController(repository);

    final flock = await controller.createActiveFlock(
      const FlockDraft(name: 'گله', initialBirds: 100),
    );

    expect(flock.status, FlockStatus.active);
    expect(repository.createdDraft?.name, 'گله');
  });

  test('propagates second-active-flock rejection', () async {
    final repository = _FakeFlockRepository()..rejectCreate = true;
    final controller = FlockController(repository);

    expect(
      () => controller.createActiveFlock(
        const FlockDraft(name: 'گله دوم', initialBirds: 100),
      ),
      throwsStateError,
    );
  });
}

final class _FakeFlockRepository implements FlockRepository {
  FlockDraft? createdDraft;
  bool rejectCreate = false;

  @override
  Future<Flock> create(FlockDraft draft) async {
    if (rejectCreate) {
      throw StateError(CoreMessages.errorFlockAlreadyActive);
    }
    createdDraft = draft;
    return Flock(
      id: const FlockId('flock-1'),
      name: draft.name,
      initialBirds: draft.initialBirds,
      arrivalDate: draft.arrivalDate ?? DateTime.utc(2026, 1, 1),
      status: FlockStatus.active,
    );
  }

  @override
  Future<Flock?> active() async => null;

  @override
  Stream<Flock?> watchActive() => Stream.value(null);

  @override
  Future<void> complete(FlockCloseout closeout) async {}

  @override
  Future<List<Flock>> history() async => const [];

  @override
  Future<FlockCloseout?> closeoutFor(FlockId flockId) async => null;
}
