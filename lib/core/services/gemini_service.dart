import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import '../../core/config/env_config.dart';

@singleton
class GeminiService {
  // Shared configuration 
  static const String _modelName = 'gemini-2.5-flash';
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta/models';

  Future<String> generateContent(String prompt) async {
    final apiKey = EnvConfig.geminiApiKey;
    if (apiKey.isEmpty) {
      return "API Key missing.";
    }

    try {
      final url = Uri.parse('$_baseUrl/$_modelName:generateContent?key=$apiKey');
      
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
        return data['candidates']?[0]?['content']?['parts']?[0]?['text'] ?? "No response content.";
      } else {
        return "Error (${response.statusCode}): ${response.body}";
      }
    } catch (e) {
      return "Exception: $e";
    }
  }

  Future<String?> generateSummary(String text) async {
    if (text.length < 500) return null; // Too short to summarize

    final prompt = '''
Summarize the following text concisely in 2 sentences or less. 
Focus on the main idea or key details.

Text:
"""
$text
"""
''';

    final result = await generateContent(prompt);
    if (result.startsWith("Error") || result.startsWith("Exception") || result.startsWith("API Key")) {
      return null;
    }
    return result;
  }
}
