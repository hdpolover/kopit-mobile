import '../entities/clipboard_item.dart';
import 'package:kopit/core/enums/sort_order.dart';

abstract class ClipboardRepository {
  Stream<List<ClipboardItem>> getClipboardItems({
    int? limit,
    int offset = 0,
    SortOrder sortOrder = SortOrder.newest,
    String? typeFilter,
  });
  Future<int> getTotalCount();
  Future<List<String>> getDistinctTypes();
  Future<List<ClipboardItem>> getAllClips();
  Future<int> importClips(List<ClipboardItem> items);
  Future<void> addClipboardItem(
    String content, {
    String? type,
    bool? isSensitive,
  });
  Future<void> deleteClipboardItem(int id);
  Future<void> deleteClips(List<int> ids);
  Future<void> updateClipboardContent(int id, String content);
  Future<void> togglePin(int id);
  Future<void> deleteAllClipboardItems();
  Future<List<ClipboardItem>> searchClipboardItems(String query);
  Future<bool> contentExists(String content);
  Future<void> cleanupOldClips({int keepCount = 1000});
  Future<void> deleteClipsOlderThan(DateTime date);
  Future<void> performMaintenance();
  Future<ClipboardItem?> getClipboardItem(int id);
  Future<void> incrementCopyCount(int id);
}
