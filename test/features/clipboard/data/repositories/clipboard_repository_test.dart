import 'package:kopit/core/database/app_database.dart';
import 'package:kopit/features/clipboard/data/repositories/clipboard_repository_impl.dart';
import 'package:kopit/features/clipboard/domain/entities/clipboard_item.dart';
import 'package:kopit/core/utils/classification_service.dart';
import 'package:kopit/core/services/gemini_service.dart';
import 'package:kopit/core/enums/clip_type.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clipboard_repository_test.mocks.dart';

@GenerateMocks([ClassificationService, GeminiService, SharedPreferences])
void main() {
  late AppDatabase database;
  late ClipboardRepositoryImpl repository;
  late MockClassificationService mockClassificationService;
  late MockGeminiService mockGeminiService;
  late MockSharedPreferences mockSharedPreferences;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    mockClassificationService = MockClassificationService();
    mockGeminiService = MockGeminiService();
    mockSharedPreferences = MockSharedPreferences();
    
    // Default stub
    when(mockClassificationService.classify(any)).thenAnswer(
      (_) async => const ClassificationResult(type: ClipType.text)
    );

    // Default stub for GeminiService
    when(mockGeminiService.generateSummary(any))
      .thenAnswer((_) async => null);

    // Default stub for SharedPreferences
    when(mockSharedPreferences.getBool(any)).thenReturn(true);
    when(mockSharedPreferences.getInt(any)).thenReturn(30);

    repository = ClipboardRepositoryImpl(
      database,
      mockClassificationService,
      mockGeminiService,
      mockSharedPreferences,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('should add and retrieve clipboard items', () async {
    await repository.addClipboardItem('Test Content');

    final items = await repository.getClipboardItems().first;
    
    expect(items.length, 1);
    expect(items.first.content, 'Test Content');
    expect(items.first.isPinned, false);
  });

  test('should delete clipboard item', () async {
    await repository.addClipboardItem('To Delete');
    var items = await repository.getClipboardItems().first;
    expect(items.length, 1);
    final id = items.first.id;

    await repository.deleteClipboardItem(id);

    items = await repository.getClipboardItems().first;
    expect(items.isEmpty, true);
  });

  test('should toggle pin status', () async {
    await repository.addClipboardItem('Pin Me');
    var items = await repository.getClipboardItems().first;
    final id = items.first.id;
    expect(items.first.isPinned, false);

    await repository.togglePin(id);

    items = await repository.getClipboardItems().first;
    expect(items.first.isPinned, true);

    await repository.togglePin(id);
    items = await repository.getClipboardItems().first;
    expect(items.first.isPinned, false);
  });

  test('should search clipboard items', () async {
    await repository.addClipboardItem('Apple');
    await repository.addClipboardItem('Banana');
    await repository.addClipboardItem('Pineapple');

    // Note: FTS5 might behave differently in memory or require specific setup.
    // But since we used LIKE as a fallback in the repo implementation, it should work fine.
    
    final results = await repository.searchClipboardItems('Apple');
    expect(results.length, 1); // Apple only (Prefix search)
    expect(results.first.content, 'Apple');
    
    final results2 = await repository.searchClipboardItems('Banana');
    expect(results2.length, 1);
  });

  test('should not generate summary if AI is disabled in settings', () async {
    // Arrange
    when(mockSharedPreferences.getBool('settings_ai_enabled')).thenReturn(false);
    final longContent = 'A' * 600; // > 500 chars

    // Act
    await repository.addClipboardItem(longContent);

    // Assert
    verifyNever(mockGeminiService.generateSummary(any));
    
    final items = await repository.getClipboardItems().first;
    expect(items.first.summary, null);
  });

  test('should generate summary if AI is enabled in settings and content is long', () async {
    // Arrange
    when(mockSharedPreferences.getBool('settings_ai_enabled')).thenReturn(true);
    when(mockGeminiService.generateSummary(any)).thenAnswer((_) async => 'Summary');
    final longContent = 'A' * 600;

    // Act
    await repository.addClipboardItem(longContent);

    // Allow async summary update to complete
    await Future.delayed(const Duration(milliseconds: 50));

    // Assert
    verify(mockGeminiService.generateSummary(any)).called(1);

    final items = await repository.getClipboardItems().first;
    expect(items.first.summary, 'Summary');
  });

  test('should update clipboard content and reindex FTS search', () async {
    await repository.addClipboardItem('Original');
    var items = await repository.getClipboardItems().first;
    final id = items.first.id;

    await repository.updateClipboardContent(id, 'Edited Banana');

    items = await repository.getClipboardItems().first;
    expect(items.length, 1);
    expect(items.first.content, 'Edited Banana');

    // The UPDATE trigger keeps FTS in sync: searchable by the new content.
    final results = await repository.searchClipboardItems('Banana');
    expect(results.length, 1);
    expect(results.first.id, id);
  });

  test('should ignore empty content on update', () async {
    await repository.addClipboardItem('Keep me');
    final id = (await repository.getClipboardItems().first).first.id;

    await repository.updateClipboardContent(id, '   ');

    final items = await repository.getClipboardItems().first;
    expect(items.first.content, 'Keep me');
  });

  test('should filter clipboard items by type', () async {
    when(mockClassificationService.classify('https://example.com')).thenAnswer(
      (_) async => const ClassificationResult(type: ClipType.url),
    );
    await repository.addClipboardItem('https://example.com'); // -> url
    await repository.addClipboardItem('plain note'); // -> text (default stub)

    final urls = await repository.getClipboardItems(typeFilter: 'url').first;
    expect(urls.length, 1);
    expect(urls.first.type, 'url');

    final all = await repository.getClipboardItems().first;
    expect(all.length, 2);
  });

  test('should return distinct clip types', () async {
    when(mockClassificationService.classify('https://a.com')).thenAnswer(
      (_) async => const ClassificationResult(type: ClipType.url),
    );
    await repository.addClipboardItem('https://a.com'); // -> url
    await repository.addClipboardItem('note one'); // -> text
    await repository.addClipboardItem('note two'); // -> text

    final types = await repository.getDistinctTypes();
    expect(types.toSet(), {'text', 'url'});
  });

  test('deleteClips removes multiple clips at once', () async {
    await repository.addClipboardItem('a');
    await repository.addClipboardItem('b');
    await repository.addClipboardItem('c');
    final all = await repository.getAllClips();
    final idsToDelete = all.take(2).map((c) => c.id).toList();

    await repository.deleteClips(idsToDelete);

    final remaining = await repository.getAllClips();
    expect(remaining.length, 1);
  });

  test('deleteClips with an empty list is a no-op', () async {
    await repository.addClipboardItem('keep');
    await repository.deleteClips([]);
    expect((await repository.getAllClips()).length, 1);
  });

  test('getAllClips returns every stored clip', () async {
    await repository.addClipboardItem('one');
    await repository.addClipboardItem('two');

    final all = await repository.getAllClips();
    expect(all.length, 2);
  });

  test('importClips inserts new clips, preserves metadata, skips duplicates',
      () async {
    await repository.addClipboardItem('existing');

    final imported = await repository.importClips([
      ClipboardItem(id: 0, content: 'existing', createdAt: DateTime(2024)),
      ClipboardItem(
        id: 0,
        content: 'fresh',
        createdAt: DateTime(2024, 5, 6),
        isPinned: true,
        type: 'url',
        copyCount: 4,
      ),
    ]);

    expect(imported, 1); // duplicate skipped

    final all = await repository.getAllClips();
    expect(all.length, 2);
    final fresh = all.firstWhere((c) => c.content == 'fresh');
    expect(fresh.isPinned, isTrue);
    expect(fresh.type, 'url');
    expect(fresh.copyCount, 4);
    expect(fresh.createdAt, DateTime(2024, 5, 6));
  });
}
