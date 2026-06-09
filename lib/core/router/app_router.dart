import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';
import '../../features/analytics/presentation/pages/analytics_page.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/clipboard/presentation/pages/clipboard_page.dart';
import '../../features/keyboard/presentation/pages/keyboard_setup_page.dart';
import '../../features/settings/presentation/pages/help_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';

@singleton
class AppRouter {
  final GoRouter router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const ClipboardPage(),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) => const ChatPage(),
      ),
      GoRoute(
        path: '/analytics',
        builder: (context, state) => const AnalyticsPage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: '/keyboard-setup',
        builder: (context, state) => const KeyboardSetupPage(),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const HelpPage(),
      ),
    ],
  );
}
