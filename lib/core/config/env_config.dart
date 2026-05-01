import 'package:flutter_dotenv/flutter_dotenv.dart';

class EnvConfig {
  static String get flavor => dotenv.env['FLAVOR'] ?? 'unknown';
  static String get appName => dotenv.env['APP_NAME'] ?? 'Kopit';

  // Set at compile-time via --dart-define=GEMINI_API_KEY=xxx
  // Never store this in .env files — those are bundled as plaintext APK assets.
  static const geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
}
