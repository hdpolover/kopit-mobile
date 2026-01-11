import 'package:kopit/core/database/app_database.dart';
import 'package:kopit/features/clipboard/data/repositories/clipboard_repository_impl.dart';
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
}
