import 'package:drift/drift.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/chat_message.dart' as domain;
import '../../domain/repositories/chat_repository.dart';
import '../../../clipboard/domain/repositories/clipboard_repository.dart';

@LazySingleton(as: ChatRepository)
class ChatRepositoryImpl implements ChatRepository {
  final AppDatabase _db;
  final ClipboardRepository _clipboardRepository;
  GenerativeModel? _model;

  ChatRepositoryImpl(this._db, this._clipboardRepository) {
    if (EnvConfig.geminiApiKey.isNotEmpty) {
      _model = GenerativeModel(
        model: 'gemini-1.5-pro',
        apiKey: EnvConfig.geminiApiKey,
      );
    }
  }

  @override
  Stream<List<domain.ChatMessage>> getChatHistory() {
    return (_db.select(_db.chatMessages)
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
    // 1. Save User Message to DB
    await _db.into(_db.chatMessages).insert(
          ChatMessagesCompanion.insert(
            role: 'user',
            content: message,
            timestamp: Value(DateTime.now()),
          ),
        );

    // 2. Prepare RAG Context (Search relevant clips)
    // Basic RAG: Fetch relevant clips using FTS based on the user's query
    String contextData = '';
    try {
       // Search for top 5 most relevant clips to the query
       final relevantClips = await _clipboardRepository.searchClipboardItems(message);
       // Take top 5
       final topClips = relevantClips.take(5);
       
       if (topClips.isNotEmpty) {
         contextData = topClips.map((c) => "- ${c.content} (Type: ${c.type})").join('\n');
       } else {
         // Fallback: If search yields nothing, maybe fetch recent text clips?
         // For now, let's just leave context empty if no direct match found, 
         // or we could provide the last 10 clips generally.
         final recentClipsStream = _clipboardRepository.getClipboardItems(limit: 10);
         final recentClips = await recentClipsStream.first;
         contextData = recentClips.map((c) => "- ${c.content}").join('\n');
       }
    } catch (e) {
      // Ignore context errors
    }

    // 3. Call AI
    String aiResponseText = '';
    if (_model == null) {
      aiResponseText = "I'm sorry, I can't answer that because the API key is missing. Please check .env file.";
    } else {
      try {
        final prompt = '''
You are a helpful assistant for a Clipboard Manager app called "Kopit".
The user is asking a question or request: "$message"

Here is some context from their clipboard history that might be relevant:
$contextData

Instructions:
1. Answer the user's question based on the context provided above.
2. If the answer is in the clipboard context, cite it strictly. 
3. If the user asks to summarize, summarize the context items.
4. If the context is empty or irrelevant, politely say you couldn't find relevant info in their clipboard history.
5. Keep answers concise and helpful.
''';

        final content = [Content.text(prompt)];
        final response = await _model!.generateContent(content);
        aiResponseText = response.text ?? "I'm sorry, I didn't get that.";
      } catch (e) {
        aiResponseText = "Error communicating with AI: $e";
      }
    }

    // 4. Save AI Response to DB
    await _db.into(_db.chatMessages).insert(
          ChatMessagesCompanion.insert(
            role: 'ai',
            content: aiResponseText,
            timestamp: Value(DateTime.now()),
          ),
        );
  }

  @override
  Future<void> clearHistory() async {
    await _db.delete(_db.chatMessages).go();
  }
}
