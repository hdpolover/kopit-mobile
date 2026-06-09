import 'dart:convert';

import '../domain/entities/clipboard_item.dart';

/// Pure (de)serialization for clipboard backups. No I/O — file/share handling
/// lives in the UI, so this stays trivially unit-testable.
class BackupSerializer {
  /// Bump when the on-disk shape changes incompatibly.
  static const int version = 1;

  static String encode(List<ClipboardItem> clips) {
    return const JsonEncoder.withIndent('  ').convert({
      'version': version,
      'clips': clips
          .map(
            (c) => {
              'content': c.content,
              'createdAt': c.createdAt.toIso8601String(),
              'isPinned': c.isPinned,
              'category': c.category,
              'type': c.type,
              'isSensitive': c.isSensitive,
              'summary': c.summary,
              'copyCount': c.copyCount,
            },
          )
          .toList(),
    });
  }

  /// Parses a backup string into items. Throws [FormatException] on malformed
  /// input. Ids are reset to 0 — the importer assigns fresh ones.
  static List<ClipboardItem> decode(String source) {
    final Object? data;
    try {
      data = jsonDecode(source);
    } on FormatException {
      throw const FormatException('Backup file is not valid JSON');
    }

    if (data is! Map || data['clips'] is! List) {
      throw const FormatException('Backup file is missing a clips list');
    }

    return (data['clips'] as List).map((entry) {
      if (entry is! Map) {
        throw const FormatException('Invalid clip entry');
      }
      final content = entry['content'];
      final createdAt = entry['createdAt'];
      if (content is! String || createdAt is! String) {
        throw const FormatException('Clip entry missing content or createdAt');
      }
      return ClipboardItem(
        id: 0,
        content: content,
        createdAt: DateTime.parse(createdAt),
        isPinned: entry['isPinned'] as bool? ?? false,
        category: entry['category'] as String?,
        type: entry['type'] as String? ?? 'text',
        isSensitive: entry['isSensitive'] as bool? ?? false,
        summary: entry['summary'] as String?,
        copyCount: entry['copyCount'] as int? ?? 0,
      );
    }).toList();
  }
}
