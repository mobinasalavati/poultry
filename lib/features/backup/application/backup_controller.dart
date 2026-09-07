import 'dart:typed_data';

import '../../../core/backup/backup_service.dart';

/// Thin seam between the backup UI (Task 3) and [BackupService]. Its only
/// job is to keep UI concerns (e.g. `file_picker`) out of the service layer
/// while staying a plain, easily testable Dart class.
final class BackupController {
  BackupController({required this.service});

  final BackupService service;

  Future<Uint8List> export({required String password}) {
    return service.exportBackup(password: password);
  }

  Future<BackupSummary> inspect(Uint8List bytes, {required String password}) {
    return service.inspectBackup(bytes, password);
  }

  Future<void> restore(
    Uint8List bytes, {
    required String password,
    required String pin,
  }) {
    return service.restoreBackup(bytes, password: password, currentPin: pin);
  }
}
