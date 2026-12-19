import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'package:kopit/core/database/app_database.dart';
import 'package:kopit/core/services/gemini_service.dart';
import 'package:kopit/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:kopit/features/clipboard/domain/entities/clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/repositories/clipboard_repository.dart';

import 'chat_repository_impl_test.mocks.dart';

@GenerateMocks([ClipboardRepository, GeminiService])
void main() {
  late AppDatabase db;
  late MockClipboardRepository mockClipboardRepo;
  late MockGeminiService mockGeminiService;
  late ChatRepositoryImpl sut;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    mockClipboardRepo = MockClipboardRepository();
    mockGeminiService = MockGeminiService();
    sut = ChatRepositoryImpl(db, mockClipboardRepo, mockGeminiService);
  });

  tearDown(() async {
    await db.close();
  });

  group('startNewSession', () {
    test('creates a new session row in chat_sessions', () async {
      await sut.startNewSession();

      final sessions = await db.select(db.chatSessions).get();
      expect(sessions.length, 1);
    });

    test('caps sessions at 10 when called more than 10 times', () async {
      for (var i = 0; i < 15; i++) {
        await sut.startNewSession();
      }

      final sessions = await db.select(db.chatSessions).get();
      expect(sessions.length, lessThanOrEqualTo(10));
    });
  });

  group('ensureWelcomeMessage', () {
    test('inserts welcome message for new session', () async {
      await sut.startNewSession();
      await sut.ensureWelcomeMessage();

      final messages = await db.select(db.chatMessages).get();
      expect(messages.length, 1);
      expect(messages.first.role, 'ai');
    });

    test('does not insert a second welcome message if one already exists',
        () async {
      await sut.startNewSession();
      await sut.ensureWelcomeMessage();
      await sut.ensureWelcomeMessage();

      final messages = await db.select(db.chatMessages).get();
      expect(messages.length, 1);
    });
  });

  group('sendMessage', () {
    setUp(() {
      when(mockClipboardRepo.searchClipboardItems(any))
          .thenAnswer((_) async => []);
      when(mockClipboardRepo.getClipboardItems(limit: anyNamed('limit')))
          .thenAnswer((_) => Stream.value([]));
      when(mockGeminiService.generateContent(any))
          .thenAnswer((_) async => 'Test AI response');
    });

    test('saves user message and AI response to DB', () async {
      await sut.startNewSession();
      await sut.sendMessage('Hello');

      final messages = await db.select(db.chatMessages).get();
      expect(messages.length, 2);
      expect(messages[0].role, 'user');
      expect(messages[0].content, 'Hello');
      expect(messages[1].role, 'ai');
      expect(messages[1].content, 'Test AI response');
    });

    test('includes clip content in the prompt sent to Gemini', () async {
      final testClip = ClipboardItem(
        id: 1,
        content: 'flutter@example.com',
        createdAt: DateTime(2026, 1, 1),
        isPinned: false,
        category: null,
        type: 'email',
        isSensitive: false,
        summary: null,
        copyCount: 0,
      );

      when(mockClipboardRepo.searchClipboardItems(any))
          .thenAnswer((_) async => [testClip]);
      when(mockClipboardRepo.getClipboardItems(limit: anyNamed('limit')))
          .thenAnswer((_) => Stream.value([testClip]));

      await sut.startNewSession();
      await sut.sendMessage('Find my email');

      final captured = verify(mockGeminiService.generateContent(captureAny))
          .captured
          .first as String;

      expect(captured, contains('flutter@example.com'));
    });

    test('never sends sensitive clips to Gemini', () async {
      ClipboardItem clip(int id, String content, {bool sensitive = false}) =>
          ClipboardItem(
            id: id,
            content: content,
            createdAt: DateTime(2026, 1, 1),
            isSensitive: sensitive,
          );
      final otp = clip(1, '482913', sensitive: true);
      final card = clip(2, '4111 1111 1111 1111', sensitive: true);
      final note = clip(3, 'grocery list');

      when(mockClipboardRepo.searchClipboardItems(any))
          .thenAnswer((_) async => [otp]);
      when(mockClipboardRepo.getClipboardItems(limit: anyNamed('limit')))
          .thenAnswer((_) => Stream.value([card, note]));

      await sut.startNewSession();
      await sut.sendMessage('What was my code?');

      final captured = verify(mockGeminiService.generateContent(captureAny))
          .captured
          .first as String;

      expect(captured, contains('grocery list'));
      expect(captured, isNot(contains('482913')));
      expect(captured, isNot(contains('4111 1111 1111 1111')));
    });

    test('saves error message to DB when GeminiService throws', () async {
      when(mockGeminiService.generateContent(any))
          .thenThrow(Exception('Network error'));

      await sut.startNewSession();
      await sut.sendMessage('Hello');

      final messages = await db.select(db.chatMessages).get();
      final aiMessage = messages.firstWhere((m) => m.role == 'ai');
      expect(aiMessage.content, contains('Error'));
    });
  });

  group('clearHistory', () {
    test('deletes all messages for current session', () async {
      await sut.startNewSession();
      await sut.ensureWelcomeMessage();

      await sut.clearHistory();

      final messages = await db.select(db.chatMessages).get();
      expect(messages, isEmpty);
    });

    test('does nothing when no session is active', () async {
      await expectLater(sut.clearHistory(), completes);
    });
  });

  group('getChatHistory', () {
    test('returns empty list when no session started', () async {
      final history = await sut.getChatHistory().first;
      expect(history, isEmpty);
    });

    test('returns messages for current session in chronological order',
        () async {
      when(mockClipboardRepo.searchClipboardItems(any))
          .thenAnswer((_) async => []);
      when(mockClipboardRepo.getClipboardItems(limit: anyNamed('limit')))
          .thenAnswer((_) => Stream.value([]));
      when(mockGeminiService.generateContent(any))
          .thenAnswer((_) async => 'Reply');

      await sut.startNewSession();
      await sut.sendMessage('First');
      await sut.sendMessage('Second');

      final history = await sut.getChatHistory().first;
      expect(history.length, 4); // 2 user + 2 ai
      expect(history[0].content, 'First');
      expect(history[2].content, 'Second');
    });
  });
}
