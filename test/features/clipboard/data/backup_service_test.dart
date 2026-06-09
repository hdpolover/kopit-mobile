import 'package:flutter_test/flutter_test.dart';
import 'package:kopit/features/clipboard/data/backup_serializer.dart';
import 'package:kopit/features/clipboard/data/backup_service.dart';
import 'package:kopit/features/clipboard/domain/entities/clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/repositories/clipboard_repository.dart';

/// Hand-written fake: only the two methods BackupService touches are real.
class _FakeRepo implements ClipboardRepository {
  _FakeRepo(this.stored);

  List<ClipboardItem> stored;
  int lastImportCount = 0;

  @override
  Future<List<ClipboardItem>> getAllClips() async => stored;

  @override
  Future<int> importClips(List<ClipboardItem> items) async {
    lastImportCount = items.length;
    return items.length; // pretend all inserted
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  test('exportJson serializes the repository clips', () async {
    final service = BackupService(
      _FakeRepo([
        ClipboardItem(id: 1, content: 'A', createdAt: DateTime(2024)),
      ]),
    );

    expect(await service.exportJson(), contains('"content": "A"'));
  });

  test('importJson reports counts for a valid backup', () async {
    final repo = _FakeRepo([]);
    final service = BackupService(repo);
    final source = BackupSerializer.encode([
      ClipboardItem(id: 0, content: 'A', createdAt: DateTime(2024)),
      ClipboardItem(id: 0, content: 'B', createdAt: DateTime(2024)),
    ]);

    final result = await service.importJson(source);

    expect(result.isValid, isTrue);
    expect(result.total, 2);
    expect(result.imported, 2);
    expect(repo.lastImportCount, 2);
  });

  test('importJson returns invalid for malformed input', () async {
    final result = await BackupService(_FakeRepo([])).importJson('garbage');

    expect(result.isValid, isFalse);
    expect(result.imported, 0);
  });
}
