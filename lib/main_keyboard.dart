import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/di/injection.dart';
import 'features/keyboard/presentation/pages/keyboard_page.dart';

@pragma('vm:entry-point')
void keyboardMain() async {
  // Ensure binding
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment basics (fail gracefully if not found, but needed for DI potentially)
  try {
    await dotenv.load(fileName: '.env.development');
  } catch (e) {
    debugPrint("Keyboard: Env load failed: $e");
  }

  // Setup DI
  await configureDependencies();

  runApp(const KeyboardApp());
}

class KeyboardApp extends StatelessWidget {
  const KeyboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kopit Keyboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF2B2B2B),
      ),
      home: const KeyboardPage(),
    );
  }
}
