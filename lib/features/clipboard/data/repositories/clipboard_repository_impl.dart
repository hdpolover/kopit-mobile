import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:kopit/core/enums/sort_order.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/clip_type.dart';
import '../../../../core/utils/classification_service.dart';
import '../../../../core/services/gemini_service.dart';
import '../../domain/entities/clipboard_item.dart';
import '../../domain/repositories/clipboard_repository.dart';

@LazySingleton(as: ClipboardRepository)
class ClipboardRepositoryImpl implements ClipboardRepository {
  final AppDatabase _db;
  final ClassificationService _classificationService;
  final GeminiService _geminiService;
  final SharedPreferences _prefs;

  ClipboardRepositoryImpl(this._db, this._classificationService, this._geminiService, this._prefs);

  @override
  Stream<List<ClipboardItem>> getClipboardItems({
    int? limit,
    int offset = 0,
    SortOrder sortOrder = SortOrder.newest,
    String? typeFilter,
  }) {
    final query = _db.select(_db.clipboardClips);

    if (typeFilter != null && typeFilter.isNotEmpty) {
      query.where((t) => t.type.equals(typeFilter));
    }

    query.orderBy([
      (t) => OrderingTerm(expression: t.isPinned, mode: OrderingMode.desc),
      (t) {
        switch (sortOrder) {
          case SortOrder.oldest:
            return OrderingTerm(expression: t.createdAt, mode: OrderingMode.asc);
          case SortOrder.alphabetical:
            return OrderingTerm(expression: t.content, mode: OrderingMode.asc);
          case SortOrder.newest:
            return OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc);
        }
      },
    ]);

    if (limit != null) {
      query.limit(limit, offset: offset);
    }

    return query.watch().map((rows) {
      return rows
          .map(
            (row) => ClipboardItem(
              id: row.id,
              content: row.content,
              createdAt: row.createdAt,
              isPinned: row.isPinned,
              category: row.category,
              type: row.type ?? 'text',
              isSensitive: row.isSensitive ?? false,
              summary: row.summary,
              copyCount: row.copyCount ?? 0,
            ),
          )
          .toList();
    });
  }

  @override
  Future<int> getTotalCount() async {
    final result = await _db
        .customSelect(
          'SELECT COUNT(*) as count FROM clipboard_clips',
          readsFrom: {_db.clipboardClips},
        )
        .getSingle();
    return result.read<int>('count');
  }

  @override
  Future<List<String>> getDistinctTypes() async {
    final rows = await _db
        .customSelect(
          "SELECT DISTINCT type FROM clipboard_clips "
          "WHERE type IS NOT NULL AND type != '' ORDER BY type",
          readsFrom: {_db.clipboardClips},
        )
        .get();
    return rows.map((r) => r.read<String>('type')).toList();
  }

  @override
  Future<List<ClipboardItem>> getAllClips() async {
    final rows = await (_db.select(_db.clipboardClips)
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .get();
    return rows
        .map(
          (row) => ClipboardItem(
            id: row.id,
            content: row.content,
            createdAt: row.createdAt,
            isPinned: row.isPinned,
            category: row.category,
            type: row.type ?? 'text',
            isSensitive: row.isSensitive ?? false,
            summary: row.summary,
            copyCount: row.copyCount ?? 0,
          ),
        )
        .toList();
  }

  @override
  Future<int> importClips(List<ClipboardItem> items) async {
    int inserted = 0;
    for (final item in items) {
      final trimmed = item.content.trim();
      if (trimmed.isEmpty) continue;
      // Skip clips already present (dedup by exact content).
      if (await contentExists(trimmed)) continue;

      await _db.into(_db.clipboardClips).insert(
            ClipboardClipsCompanion.insert(
              content: trimmed,
              createdAt: item.createdAt,
              isPinned: Value(item.isPinned),
              category: Value(item.category),
              type: Value(item.type),
              isSensitive: Value(item.isSensitive),
              summary: Value(item.summary),
              copyCount: Value(item.copyCount),
            ),
          );
      inserted++;
    }
    return inserted;
  }

  @override
  Future<bool> contentExists(String content) async {
    final result =
        await (_db.select(_db.clipboardClips)
              ..where((t) => t.content.equals(content))
              ..limit(1))
            .get();
    return result.isNotEmpty;
  }

  @override
  Future<void> cleanupOldClips({int keepCount = 1000}) async {
    // Keep all pinned items, and keep the most recent N unpinned items.
    // Delete only unpinned items that are NOT in the top N recent unpinned items.
    await _db.customStatement('''
      DELETE FROM clipboard_clips 
      WHERE is_pinned = 0 
      AND id NOT IN (
        SELECT id FROM clipboard_clips 
        WHERE is_pinned = 0
        ORDER BY created_at DESC
        LIMIT ?
      )
    ''', [keepCount]);
  }

  @override
  Future<void> deleteClipsOlderThan(DateTime date) async {
    await (_db.delete(_db.clipboardClips)
      ..where((t) => t.isPinned.not()) // Don't delete pinned items
      ..where((t) => t.createdAt.isSmallerThanValue(date))
    ).go();
  }

  @override
  Future<void> performMaintenance() async {
    // Throttling: Only run maintenance once every 24 hours
    final int lastRun = _prefs.getInt('last_maintenance_run') ?? 0;
    final int now = DateTime.now().millisecondsSinceEpoch;
    // 24 hours = 86400000 ms
    if (now - lastRun < 86400000) {
      return;
    }

    // 1. Time-based cleanup (from settings)
    final int autoDeleteDays = _prefs.getInt('settings_auto_delete_days') ?? 30; // Default to 30 days
    if (autoDeleteDays > 0) {
      final cutoffDate = DateTime.now().subtract(Duration(days: autoDeleteDays));
      await deleteClipsOlderThan(cutoffDate);
    }
    
    // 2. Count-based cleanup (safety net)
    await cleanupOldClips(keepCount: 1000); // Keep last 1000 + all pinned
    
    // 3. Update last run time
    await _prefs.setInt('last_maintenance_run', now);
  }

  @override
  Future<void> addClipboardItem(
    String content, {
    String? type,
    bool? isSensitive,
  }) async {
    // Trim whitespace
    final trimmed = content.trim();

    // Validation
    if (trimmed.isEmpty) return;
    if (trimmed.length > 10000) {
      throw Exception('Content exceeds maximum length (10,000 characters)');
    }

    // Check for duplicates
    final exists = await contentExists(trimmed);
    if (exists) return; // Silently ignore duplicates

    // Determine type and sensitive status if not provided
    ClipType finalType = ClipType.text;
    bool finalIsSensitive = false;
    List<ExtractedEntityData> entities = [];

    if (type == null || isSensitive == null) {
      final classification = await _classificationService.classify(trimmed);
       // Use classification values unless overridden
      finalType = type != null ? ClipType.fromString(type) : classification.type;
      finalIsSensitive = isSensitive ?? classification.isSensitive;
      entities = classification.entities;
    } else {
       finalType = ClipType.fromString(type);
       finalIsSensitive = isSensitive;
    }

    // Auto-Summarize for long text
    final bool isAiEnabled = _prefs.getBool('settings_ai_enabled') ?? false;
    final bool shouldSummarize = trimmed.length > 500 && finalType == ClipType.text && !finalIsSensitive && isAiEnabled;

    final id = await _db.into(_db.clipboardClips).insert(
          ClipboardClipsCompanion.insert(
            content: trimmed,
            createdAt: DateTime.now(),
            type: Value(finalType.name.toLowerCase()),
            isSensitive: Value(finalIsSensitive),
            // Insert initially without summary to be fast
            summary: const Value(null),
          ),
        );

    // Insert Entities
    for (final entity in entities) {
        await _db.into(_db.clipboardExtractedEntities).insert(
            ClipboardExtractedEntitiesCompanion.insert(
                clipId: id,
                entityType: entity.type,
                entityValue: entity.content,
                startOffset: Value(entity.start),
                endOffset: Value(entity.end),
            )
        );
    }

    // Generate summary asynchronously and update later
    if (shouldSummarize) {
      // Fire and forget, but handle error locally to not crash
      _geminiService.generateSummary(trimmed).then((summary) async {
         if (summary != null && summary.isNotEmpty) {
           await (_db.update(_db.clipboardClips)..where((t) => t.id.equals(id))).write(
             ClipboardClipsCompanion(summary: Value(summary)),
           );
         }
      }).catchError((e) {
        // Ignore summary errors
      });
    }
  }

  @override
  Future<void> deleteClipboardItem(int id) async {
    await (_db.delete(_db.clipboardClips)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> deleteClips(List<int> ids) async {
    if (ids.isEmpty) return;
    await (_db.delete(_db.clipboardClips)..where((t) => t.id.isIn(ids))).go();
  }

  @override
  Future<void> updateClipboardContent(int id, String content) async {
    final trimmed = content.trim();

    // Validation mirrors addClipboardItem.
    if (trimmed.isEmpty) return;
    if (trimmed.length > 10000) {
      throw Exception('Content exceeds maximum length (10,000 characters)');
    }

    // Re-classify so the type/sensitivity stay accurate for the new content.
    final classification = await _classificationService.classify(trimmed);
    final ClipType finalType = classification.type;
    final bool finalIsSensitive = classification.isSensitive;

    // The FTS index is kept in sync automatically by the UPDATE trigger.
    // Clear the stale summary; it is regenerated below when applicable.
    await (_db.update(_db.clipboardClips)..where((t) => t.id.equals(id))).write(
      ClipboardClipsCompanion(
        content: Value(trimmed),
        type: Value(finalType.name.toLowerCase()),
        isSensitive: Value(finalIsSensitive),
        summary: const Value(null),
      ),
    );

    // Replace extracted entities so they reflect the edited content.
    await (_db.delete(_db.clipboardExtractedEntities)
          ..where((t) => t.clipId.equals(id)))
        .go();
    for (final entity in classification.entities) {
      await _db.into(_db.clipboardExtractedEntities).insert(
            ClipboardExtractedEntitiesCompanion.insert(
              clipId: id,
              entityType: entity.type,
              entityValue: entity.content,
              startOffset: Value(entity.start),
              endOffset: Value(entity.end),
            ),
          );
    }

    // Re-summarize long text asynchronously, same rules as on insert.
    final bool isAiEnabled = _prefs.getBool('settings_ai_enabled') ?? false;
    final bool shouldSummarize = trimmed.length > 500 &&
        finalType == ClipType.text &&
        !finalIsSensitive &&
        isAiEnabled;
    if (shouldSummarize) {
      _geminiService.generateSummary(trimmed).then((summary) async {
        if (summary != null && summary.isNotEmpty) {
          await (_db.update(_db.clipboardClips)..where((t) => t.id.equals(id)))
              .write(ClipboardClipsCompanion(summary: Value(summary)));
        }
      }).catchError((e) {
        // Ignore summary errors.
      });
    }
  }

  @override
  Future<void> togglePin(int id) async {
    final item = await (_db.select(
      _db.clipboardClips,
    )..where((t) => t.id.equals(id))).getSingle();
    await (_db.update(_db.clipboardClips)..where((t) => t.id.equals(id))).write(
      ClipboardClipsCompanion(isPinned: Value(!item.isPinned)),
    );
  }

  @override
  Future<void> deleteAllClipboardItems() async {
    await _db.delete(_db.clipboardClips).go();
  }

  @override
  Future<List<ClipboardItem>> searchClipboardItems(String query) async {
    if (query.trim().isEmpty) return [];

    // Escape quotes for FTS5 and add prefix matching
    final sanitized = query.replaceAll('"', '""').trim();

    // Use proper FTS5 MATCH with ranking, limit to 50 results
    final results = await _db
        .customSelect(
          '''
          SELECT c.* FROM clipboard_clips c
          INNER JOIN clipboard_search s ON c.id = s.rowid
          WHERE clipboard_search MATCH ?
          ORDER BY rank
          LIMIT 50
          ''',
          variables: [Variable.withString('"$sanitized"*')],
          readsFrom: {_db.clipboardClips, _db.clipboardSearch},
        )
        .get();

    return results.map((row) {
      // Safely read boolean value
      final isPinnedRaw = row.data['is_pinned'];
      final bool isPinned = isPinnedRaw is int
          ? isPinnedRaw == 1
          : isPinnedRaw is bool
          ? isPinnedRaw
          : false; // Fallback

      // Safely read DateTime
      final createdAtRaw = row.data['created_at'];
      final DateTime createdAt = createdAtRaw is int
          ? DateTime.fromMillisecondsSinceEpoch(createdAtRaw * 1000)
          : row.read<DateTime>('created_at');

      return ClipboardItem(
        id: row.read<int>('id'),
        content: row.read<String>('content'),
        createdAt: createdAt,
        isPinned: isPinned,
        category: row.readNullable<String>('category'),
        type: row.readNullable<String>('type') ?? 'text',
        isSensitive: row.readNullable<bool>('is_sensitive') ?? false,
        summary: row.readNullable<String>('summary'),
        copyCount: row.readNullable<int>('copy_count') ?? 0,
      );
    }).toList();
  }

  @override
  Future<ClipboardItem?> getClipboardItem(int id) async {
    final row = await (_db.select(_db.clipboardClips)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();

    if (row == null) return null;

    return ClipboardItem(
      id: row.id,
      content: row.content,
      createdAt: row.createdAt,
      isPinned: row.isPinned,
      category: row.category,
      type: row.type ?? 'text',
      isSensitive: row.isSensitive ?? false,
      summary: row.summary,
      copyCount: row.copyCount ?? 0,
    );
  }

  @override
  Future<void> incrementCopyCount(int id) async {
    await _db.customStatement(
      'UPDATE clipboard_clips SET copy_count = copy_count + 1 WHERE id = ?',
      [id],
    );
  }
}
