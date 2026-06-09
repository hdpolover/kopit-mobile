import 'package:flutter_test/flutter_test.dart';
import 'package:kopit/features/clipboard/data/backup_serializer.dart';
import 'package:kopit/features/clipboard/domain/entities/clipboard_item.dart';

void main() {
  final clips = [
    ClipboardItem(
      id: 5,
      content: 'Hello',
      createdAt: DateTime(2024, 1, 2, 3, 4),
      isPinned: true,
      category: 'cat',
      type: 'url',
      isSensitive: true,
      summary: 'sum',
      copyCount: 3,
    ),
    ClipboardItem(id: 6, content: 'World', createdAt: DateTime(2024, 2, 3)),
  ];

  test('encode/decode round-trips clip data with ids reset to 0', () {
    final decoded = BackupSerializer.decode(BackupSerializer.encode(clips));

    expect(decoded.length, 2);
    final first = decoded.first;
    expect(first.id, 0);
    expect(first.content, 'Hello');
    expect(first.createdAt, DateTime(2024, 1, 2, 3, 4));
    expect(first.isPinned, isTrue);
    expect(first.category, 'cat');
    expect(first.type, 'url');
    expect(first.isSensitive, isTrue);
    expect(first.summary, 'sum');
    expect(first.copyCount, 3);
  });

  test('encode embeds the schema version', () {
    expect(BackupSerializer.encode(clips), contains('"version": 1'));
  });

  test('decode throws on non-JSON input', () {
    expect(() => BackupSerializer.decode('not json'), throwsFormatException);
  });

  test('decode throws when the clips list is missing', () {
    expect(
      () => BackupSerializer.decode('{"version":1}'),
      throwsFormatException,
    );
  });

  test('decode throws when an entry lacks content', () {
    expect(
      () => BackupSerializer.decode(
        '{"clips":[{"createdAt":"2024-01-01T00:00:00.000"}]}',
      ),
      throwsFormatException,
    );
  });
}
