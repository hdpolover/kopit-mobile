// test/core/database/reclassify_stored_secrets_test.dart
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopit/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> insert(String content, {String type = 'text'}) =>
      db.into(db.clipboardClips).insert(ClipboardClipsCompanion.insert(
            content: content,
            createdAt: DateTime(2025, 1, 1),
            type: Value(type),
            isSensitive: const Value(false),
          ));

  Future<bool> sensitive(int id) async =>
      (await (db.select(db.clipboardClips)..where((t) => t.id.equals(id)))
              .getSingle())
          .isSensitive ??
      false;

  test('flags old clips that look secret and leaves the rest alone', () async {
    final token = await insert('ghp_FAKEFAKEFAKEFAKEFAKEFAKEFAKEFAKEFAKE');
    final note = await insert('grocery list for saturday');
    final wallet =
        await insert('0x${'ab12' * 10}', type: 'crypto');

    await db.reclassifyStoredSecrets();

    expect(await sensitive(token), isTrue);
    expect(await sensitive(note), isFalse);
    expect(await sensitive(wallet), isFalse);
  });
}
