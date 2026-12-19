import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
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
            createdAt: Value(DateTime.now()),
          ),
        );
    await _cleanupOldSessions();
  }

  Future<void> _cleanupOldSessions() async {
    await _db.customStatement('''
      DELETE FROM chat_sessions
      WHERE id NOT IN (
        SELECT id FROM chat_sessions
        ORDER BY created_at DESC
        LIMIT 10
      )
    ''');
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
       // A. Search for top relevant clips to the query
       final relevantClips = await _clipboardRepository.searchClipboardItems(message);
       
       // B. Get recent history (Last 50 items)
       final recentClipsStream = _clipboardRepository.getClipboardItems(limit: 50);
       final recentClips = await recentClipsStream.first;

       // Combine: Priority to search results, then recent history
       // Use a Map to deduplicate by ID
       final Map<int, dynamic> composedClips = {};
       
       // Add recent clips first (so they are the base)
       for (final c in recentClips) {
         composedClips[c.id] = c;
       }
       // Overwrite/Add relevant search results (to ensure they are included)
       for (final c in relevantClips.take(10)) {
         composedClips[c.id] = c;
       }
       
       // Sensitive clips (OTPs, card numbers) never leave the device.
       final finalClips =
           composedClips.values.where((c) => !c.isSensitive).toList();
       // Sort by ID desc (proxy for recency) or just keep them as is
       // List context data
       if (finalClips.isNotEmpty) {
         contextData = finalClips.map((c) {
           // Truncate content to avoid token limit explosion with 50 items
           String content = c.content.replaceAll('\n', ' ');
           if (content.length > 200) {
             content = '${content.substring(0, 200)}...';
           }
           return "ID: ${c.id} | Type: ${c.type} | Content: $content";
         }).join('\n');
       }
    } on Exception catch (e) {
      debugPrint('[ChatRepository] Failed to build RAG context: $e');
      // Continue with empty context — AI still responds without clipboard data.
    }

    // 3. Prepare Conversation History
    String conversationHistory = '';
    try {
      final history = await (_db.select(_db.chatMessages)
            ..where((t) => t.sessionId.equals(_currentSessionId!))
            ..orderBy([
              (t) => OrderingTerm(expression: t.timestamp, mode: OrderingMode.desc),
            ])
            ..limit(10)) // Last 10 messages for context
          .get();
      
      // Reverse to chronological order (Oldest -> Newest)
      final sortedHistory = history.reversed.toList();
      
      if (sortedHistory.isNotEmpty) {
        conversationHistory = sortedHistory.map((m) {
          final role = m.role == 'user' ? 'User' : 'Assistant';
          return '$role: ${m.content}';
        }).join('\n\n');
      }
    } on Exception catch (e) {
      debugPrint('[ChatRepository] Failed to load conversation history: $e');
    }

    // 4. Call AI via GeminiService
    String aiResponseText = '';
    
      try {
        final prompt = '''
You are Kopit Assistant, a helpful AI for the Kopit Clipboard Manager.

RECENT CONVERSATION HISTORY:
$conversationHistory

CURRENT USER QUERY:
"$message"

RELEVANT CLIPBOARD ITEMS (ID | Type | Content):
$contextData

${AiConstants.systemInstruction}
''';

        aiResponseText = await _geminiService.generateContent(prompt);

      } on Exception catch (e) {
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
                  'Hi there! I\'m **Kopit AI**, your personal clipboard assistant. 🤖\n\nI have access to your clipboard history and can help you:\n\n🔍 **Search & Find**\n"Find the email address I copied yesterday"\n"Show me that flight confirmation code"\n\n📝 **Summarize & Analyze**\n"Summarize the last article I copied"\n"What are the key points from that long text?"\n\n💡 **Extract Info**\n"Get all phone numbers from the last 10 clips"\n\nJust ask, and I\'ll find it for you!',
              timestamp: Value(DateTime.now()),
            ),
          );
    }
  }
}
