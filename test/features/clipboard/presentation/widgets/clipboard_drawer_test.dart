import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:kopit/features/clipboard/presentation/widgets/clipboard_drawer.dart';

void main() {
  setUpAll(() async {
    // Try loading the development env file which is registered in pubspec
    try {
      await dotenv.load(fileName: '.env.development');
    } catch (e) {
      // If loading fails (e.g. file invalid or missing in test context), we might be stuck.
      // But let's hope it works or we catch it.
      // However, if we can't load it, `EnvConfig` will explode.
      // Let's try to manually hack the internal map if possible? 
      // No, Dart mirrors are disabled.
      debugPrint('Failed to load .env: $e');
    }
  });

  testWidgets('ClipboardDrawer renders correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          drawer: ClipboardDrawer(),
          body: SizedBox(),
        ),
      ),
    );

    // Open the drawer
    final ScaffoldState state = tester.firstState(find.byType(Scaffold));
    state.openDrawer();
    await tester.pumpAndSettle();

    // Verify Header
    expect(find.textContaining('Kopit'), findsOneWidget); // Matches 'Kopit' or 'Kopit Dev'
    // Let's just look for one of the texts I added
    expect(find.text('Smart & Clean'), findsOneWidget);

    // Verify Items
    expect(find.text('Clipboard'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    
    // Scroll down to find About
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    
    expect(find.text('About'), findsOneWidget);

    // Verify Section Headers
    expect(find.text('Account & Preferences'), findsOneWidget);
    expect(find.text('Support'), findsOneWidget);
  });
}
