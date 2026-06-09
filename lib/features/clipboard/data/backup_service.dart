import 'package:injectable/injectable.dart';

import '../domain/entities/clipboard_item.dart';
import '../domain/repositories/clipboard_repository.dart';
import 'backup_serializer.dart';

class BackupImportResult {
  final bool isValid;
  final int imported;
  final int total;

  const BackupImportResult({
    required this.isValid,
    this.imported = 0,
    this.total = 0,
  });

  const BackupImportResult.invalid()
      : isValid = false,
        imported = 0,
        total = 0;

  /// Clips skipped because they already existed.
  int get skipped => total - imported;
}

/// Orchestrates clipboard export/import. File and share I/O stay in the UI so
/// this remains unit-testable against a mocked repository.
@lazySingleton
class BackupService {
  final ClipboardRepository _repository;

  BackupService(this._repository);

  Future<String> exportJson() async =>
      BackupSerializer.encode(await _repository.getAllClips());

  Future<BackupImportResult> importJson(String source) async {
    final List<ClipboardItem> clips;
    try {
      clips = BackupSerializer.decode(source);
    } on FormatException {
      return const BackupImportResult.invalid();
    }
    final inserted = await _repository.importClips(clips);
    return BackupImportResult(
      isValid: true,
      imported: inserted,
      total: clips.length,
    );
  }
}
