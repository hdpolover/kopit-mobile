import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:injectable/injectable.dart';

import '../utils/classification_service.dart';

part 'app_database.g.dart';

@DriftDatabase(
  include: {'../../features/clipboard/data/datasources/local/clipboard.drift'},
)
@singleton
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          // Indexes added in v2
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_content_hash ON clipboard_clips(substr(content, 1, 100));');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_created_at ON clipboard_clips(created_at DESC);');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_pinned_date ON clipboard_clips(is_pinned DESC, created_at DESC);');
        }

        if (from < 3) {
          // AI & Analytics columns added in v3
          await m.addColumn(clipboardClips, clipboardClips.type);
          await m.addColumn(clipboardClips, clipboardClips.isSensitive);
          await m.addColumn(clipboardClips, clipboardClips.summary);
          await m.addColumn(clipboardClips, clipboardClips.copyCount);
        }

        if (from < 4) {
          // Detailed logs and entities added in v4
          await m.createTable(clipboardUsageLogs);
          await m.createTable(clipboardExtractedEntities);
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_usage_date ON clipboard_usage_logs(interacted_at DESC);');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_entity_type ON clipboard_extracted_entities(entity_type);');
        }

        if (from < 5) {
          // Chat messages added in v5
          await m.createTable(chatMessages);
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_chat_timestamp ON chat_messages(timestamp DESC);');
        }

        if (from < 6) {
          // Chat Sessions added in v6
          await m.createTable(chatSessions);

          // Create a default session to migrate existing messages to
          final defaultSessionId = await into(chatSessions).insert(
              ChatSessionsCompanion.insert(
                title: const Value("Previous Chat"),
                createdAt: Value(DateTime.now()),
              ));

          // Migrate chat_messages: Rename -> Create new -> Copy -> Drop old
          await customStatement('ALTER TABLE chat_messages RENAME TO chat_messages_old');
          
          // Create the new table with the session_id column
          await m.createTable(chatMessages);

          // Copy old messages to the new table with the default session ID
          // Note: We format the timestamp manually or let SQLite handle it if format matches
          await customStatement('''
            INSERT INTO chat_messages (role, content, timestamp, session_id)
            SELECT role, content, timestamp, $defaultSessionId FROM chat_messages_old
          ''');

          await customStatement('DROP TABLE chat_messages_old');

          // Re-create indices
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_chat_timestamp ON chat_messages(timestamp DESC);');
          await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_chat_session ON chat_messages(session_id);');
        }

        if (from < 7) {
          // Secret detection added in v7: flag clips stored before it.
          await reclassifyStoredSecrets();
        }
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }

  /// Marks stored clips as sensitive when they look like keys, tokens or
  /// passwords. Clips saved before detection existed were never flagged.
  Future<void> reclassifyStoredSecrets() async {
    final rows = await customSelect(
      "SELECT id, content FROM clipboard_clips "
      "WHERE COALESCE(is_sensitive, 0) = 0 AND COALESCE(type, '') != 'crypto'",
    ).get();
    for (final row in rows) {
      if (!ClassificationService.looksSecret(row.read<String>('content'))) continue;
      await customUpdate(
        'UPDATE clipboard_clips SET is_sensitive = 1 WHERE id = ?',
        variables: [Variable.withInt(row.read<int>('id'))],
        updates: {clipboardClips},
      );
    }
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'kopit.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
