import '../entities/clipboard_item.dart';

abstract class ClipboardRepository {
  Stream<List<ClipboardItem>> getClipboardItems({int? limit, int offset = 0});
  Future<int> getTotalCount();
  Future<void> addClipboardItem(
    String content, {
    String? type,
    bool? isSensitive,
  });
  Future<void> deleteClipboardItem(int id);
  Future<void> togglePin(int id);
  Future<void> deleteAllClipboardItems();
  Future<List<ClipboardItem>> searchClipboardItems(String query);
  Future<bool> contentExists(String content);
  Future<void> cleanupOldClips({int keepCount = 1000});
  Future<void> deleteClipsOlderThan(DateTime date);
  Future<void> performMaintenance();
  Future<ClipboardItem?> getClipboardItem(int id);
}
