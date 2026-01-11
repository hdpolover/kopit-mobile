import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/services/gemini_service.dart';
import '../../../../core/constants/ai_constants.dart';
import '../../domain/entities/chat_message.dart' as domain;
import '../../domain/repositories/chat_repository.dart';
import '../../../clipboard/domain/repositories/clipboard_repository.dart';

@LazySingleton(as: ChatRepository)
class ChatRepositoryImpl implements ChatRepository {
  final AppDatabase _db;
  final ClipboardRepository _clipboardRepository;
  final GeminiService _geminiService;

  int? _currentSessionId;

  ChatRepositoryImpl(this._db, this._clipboardRepository, this._geminiService);

  @override
  Future<void> startNewSession() async {
    _currentSessionId = await _db.into(_db.chatSessions).insert(
          ChatSessionsCompanion.insert(
            title: const Value('New Chat'),
          ),
        );
  }

  @override
  Stream<List<domain.ChatMessage>> getChatHistory() {
    if (_currentSessionId == null) {
      return Stream.value([]);
    }

    return (_db.select(_db.chatMessages)
          ..where((t) => t.sessionId.equals(_currentSessionId!))
          ..orderBy([
            (t) => OrderingTerm(expression: t.timestamp, mode: OrderingMode.asc),
          ]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => domain.ChatMessage(
                  id: row.id,
                  role: row.role == 'user' ? domain.ChatRole.user : domain.ChatRole.ai,
                  content: row.content,
                  timestamp: row.timestamp,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> sendMessage(String message) async {
    if (_currentSessionId == null) {
      await startNewSession();
    }

    // 1. Save User Message to DB
    await _db.into(_db.chatMessages).insert(
          ChatMessagesCompanion.insert(
            sessionId: _currentSessionId!,
            role: 'user',
            content: message,
            timestamp: Value(DateTime.now()),
          ),
        );

    // 2. Prepare RAG Context (Search relevant clips)
    String contextData = '';
    try {
       // Search for top 5 most relevant clips to the query
       final relevantClips = await _clipboardRepository.searchClipboardItems(message);
       final topClips = relevantClips.take(10); // Increase context window slightly
       
       if (topClips.isNotEmpty) {
         contextData = topClips.map((c) => "ID: ${c.id} | Type: ${c.type} | Content: ${c.content}").join('\n');
       } else {
         final recentClipsStream = _clipboardRepository.getClipboardItems(limit: 10);
         final recentClips = await recentClipsStream.first;
         contextData = recentClips.map((c) => "ID: ${c.id} | Content: ${c.content}").join('\n');
       }
    } catch (e) {
      // Ignore context errors
    }

    // 3. Call AI via GeminiService
    String aiResponseText = '';
    
      try {
        final prompt = '''
You are Kopit Assistant, a helpful AI for the Kopit Clipboard Manager.
The user is asking: "$message"

Relevant Clipboard History (ID | Type | Content):
$contextData

${AiConstants.systemInstruction}
''';

        aiResponseText = await _geminiService.generateContent(prompt);

      } catch (e) {
        aiResponseText = "Error communicating with AI: $e";
      }

    // 4. Save AI Response to DB
    await _db.into(_db.chatMessages).insert(
          ChatMessagesCompanion.insert(
            sessionId: _currentSessionId!,
            role: 'ai',
            content: aiResponseText,
            timestamp: Value(DateTime.now()),
          ),
        );
  }

  @override
  Future<void> clearHistory() async {
    if (_currentSessionId != null) {
      await (_db.delete(_db.chatMessages)
            ..where((t) => t.sessionId.equals(_currentSessionId!)))
          .go();
    }
  }

  @override
  Future<void> ensureWelcomeMessage() async {
    if (_currentSessionId == null) {
       await startNewSession();
    }

    final count = await (_db.select(_db.chatMessages)
          ..where((t) => t.sessionId.equals(_currentSessionId!)))
        .get();

    if (count.isEmpty) {
      await _db.into(_db.chatMessages).insert(
            ChatMessagesCompanion.insert(
              sessionId: _currentSessionId!,
              role: 'ai',
              content:
                  'Hello! I\'m your Kopit Assistant. 👋\n\nI can help you:\n• Find specific clips ("Find my email")\n• Summarize long text ("Summarize the last copy")\n• Extract information\n\nHow can I help you today?',
              timestamp: Value(DateTime.now()),
            ),
          );
    }
  }
}
