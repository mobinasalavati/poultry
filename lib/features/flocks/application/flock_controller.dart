import '../data/flock_repository.dart';
import '../domain/flock_models.dart';

final class FlockController {
  const FlockController(this.repository);

  final FlockRepository repository;

  Future<Flock> createActiveFlock(FlockDraft draft) => repository.create(draft);

  Future<void> completeActiveFlock(FlockCloseout closeout) =>
      repository.complete(closeout);
}
