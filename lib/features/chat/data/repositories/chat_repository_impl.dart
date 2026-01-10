import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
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
  
  // Choose model: gemini-1.5-flash, gemini-1.5-pro, gemini-pro, gemini-2.5-flash
  static const String _modelName = 'gemini-2.5-flash';

  ChatRepositoryImpl(this._db, this._clipboardRepository);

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
    String contextData = '';
    try {
       // Search for top 5 most relevant clips to the query
       final relevantClips = await _clipboardRepository.searchClipboardItems(message);
       final topClips = relevantClips.take(5);
       
       if (topClips.isNotEmpty) {
         contextData = topClips.map((c) => "- ${c.content} (Type: ${c.type})").join('\n');
       } else {
         final recentClipsStream = _clipboardRepository.getClipboardItems(limit: 10);
         final recentClips = await recentClipsStream.first;
         contextData = recentClips.map((c) => "- ${c.content}").join('\n');
       }
    } catch (e) {
      // Ignore context errors
    }

    // 3. Call AI via REST API
    String aiResponseText = '';
    final apiKey = EnvConfig.geminiApiKey;
    
    if (apiKey.isEmpty) {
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

        final url = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$_modelName:generateContent?key=$apiKey');
        
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            "contents": [
              {
                "parts": [
                  {"text": prompt}
                ]
              }
            ]
          }),
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          // Parse response: candidates[0].content.parts[0].text
          try {
             aiResponseText = data['candidates'][0]['content']['parts'][0]['text'];
          } catch (e) {
             aiResponseText = "Error parsing AI response: ${response.body}";
          }
        } else {
          aiResponseText = "AI Error (${response.statusCode}): ${response.body}";
        }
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
