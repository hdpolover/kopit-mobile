// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_dotenv/flutter_dotenv.dart'; // Import dotenv
import 'package:kopit/app/app.dart';
import 'package:kopit/core/router/app_router.dart';
import 'package:kopit/core/utils/clipboard_watcher_service.dart';
import 'package:kopit/core/utils/share_intent_handler.dart';
import 'package:kopit/features/clipboard/presentation/bloc/clipboard_bloc.dart';
import 'package:kopit/features/clipboard/presentation/bloc/clipboard_state.dart';
import 'package:kopit/features/settings/presentation/bloc/settings_bloc.dart'; // Import SettingsBloc
import 'package:kopit/features/settings/presentation/bloc/settings_event.dart'; // Import SettingsEvent
import 'package:kopit/features/settings/presentation/bloc/settings_state.dart'; // Import SettingsState
import 'package:kopit/features/settings/presentation/bloc/theme_bloc.dart'; // Import ThemeBloc
import 'package:kopit/features/settings/presentation/bloc/theme_state.dart';
import 'package:flutter/material.dart'; // Import for ThemeMode
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'widget_test.mocks.dart';

@GenerateMocks([
  ClipboardBloc,
  ShareIntentHandler,
  ClipboardWatcherService,
  ThemeBloc, // Generate mock for ThemeBloc
  SettingsBloc, // Generate mock for SettingsBloc
])
void main() {
  late MockClipboardBloc mockClipboardBloc;
  late MockShareIntentHandler mockShareIntentHandler;
  late MockClipboardWatcherService mockClipboardWatcherService;
  late MockThemeBloc mockThemeBloc; // Mock instance
  late MockSettingsBloc mockSettingsBloc; // Mock instance
  late AppRouter appRouter;

  setUp(() async {
    // Load dotenv for testing
    await dotenv.load(fileName: '.env.test', isOptional: true, mergeWith: {
      'APP_NAME': 'Kopit',
      'FLAVOR': 'development',
    });

    mockClipboardBloc = MockClipboardBloc();
    mockShareIntentHandler = MockShareIntentHandler();
    mockClipboardWatcherService = MockClipboardWatcherService();
    mockThemeBloc = MockThemeBloc(); // Initialize mock
    mockSettingsBloc = MockSettingsBloc(); // Initialize mock
    appRouter = AppRouter();

    // Setup GetIt
    final getIt = GetIt.instance;
    getIt.reset();
    getIt.registerSingleton<ClipboardBloc>(mockClipboardBloc);
    getIt.registerSingleton<ShareIntentHandler>(mockShareIntentHandler);
    getIt.registerSingleton<ClipboardWatcherService>(mockClipboardWatcherService);
    getIt.registerSingleton<ThemeBloc>(mockThemeBloc); // Register mock
    getIt.registerSingleton<SettingsBloc>(mockSettingsBloc); // Register mock
    getIt.registerSingleton<AppRouter>(appRouter);

    // Stub methods for ClipboardBloc
    when(mockClipboardBloc.stream).thenAnswer((_) => Stream.value(ClipboardLoading()));
    when(mockClipboardBloc.state).thenReturn(ClipboardLoading());
    when(mockClipboardBloc.close()).thenAnswer((_) async {});
    when(mockClipboardBloc.add(any)).thenReturn(null);

    // Stub methods for ThemeBloc
    when(mockThemeBloc.stream).thenAnswer((_) => Stream.value(const ThemeState(themeMode: ThemeMode.system)));
    when(mockThemeBloc.state).thenReturn(const ThemeState(themeMode: ThemeMode.system)); 
    when(mockThemeBloc.close()).thenAnswer((_) async {});

    // Stub methods for SettingsBloc
    when(mockSettingsBloc.stream).thenAnswer((_) => Stream.value(const SettingsState(isAiEnabled: true)));
    when(mockSettingsBloc.state).thenReturn(const SettingsState(isAiEnabled: true));
    when(mockSettingsBloc.close()).thenAnswer((_) async {});
    when(mockSettingsBloc.add(any)).thenReturn(null);
  });

  tearDown(() {
    GetIt.instance.reset();
  });

  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ClipboardManagerApp());

    // Verify that the app title is present (AppBar)
    expect(find.text('Kopit'), findsOneWidget);

    // Verify FAB is present
    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
  });
}
