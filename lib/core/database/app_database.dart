import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:injectable/injectable.dart';

part 'app_database.g.dart';

@DriftDatabase(
  include: {'../../features/clipboard/data/datasources/local/clipboard.drift'},
)
@singleton
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 5;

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
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'kopit.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
