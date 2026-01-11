import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:kopit/features/analytics/domain/entities/analytics_data.dart';
import 'package:kopit/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:kopit/features/analytics/presentation/bloc/analytics_event.dart';
import 'package:kopit/features/analytics/presentation/bloc/analytics_state.dart';
import 'package:kopit/features/analytics/presentation/pages/analytics_page.dart';
import 'package:mockito/mockito.dart';

class MockAnalyticsBloc extends MockBloc<AnalyticsEvent, AnalyticsState> implements AnalyticsBloc {}

void main() {
  late MockAnalyticsBloc mockAnalyticsBloc;

  setUp(() async {
    mockAnalyticsBloc = MockAnalyticsBloc();
    final getIt = GetIt.instance;
    await getIt.reset();
    getIt.registerFactory<AnalyticsBloc>(() => mockAnalyticsBloc);
  });

  tearDown(() async {
    await GetIt.instance.reset();
  });

  Widget createWidgetUnderTest() {
    return const MaterialApp(
      home: AnalyticsPage(),
    );
  }

  testWidgets('renders loading state', (WidgetTester tester) async {
    whenListen(
      mockAnalyticsBloc,
      Stream.value(AnalyticsLoading()),
      initialState: AnalyticsLoading(),
    );

    await tester.pumpWidget(createWidgetUnderTest());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('renders loaded state with stats', (WidgetTester tester) async {
    final overview = AnalyticsOverview(
      totalClips: 100,
      pinnedClips: 5,
      mostFrequentType: 'text',
      typeStats: [
        ClipTypeStat(type: 'text', count: 80, percentage: 80),
        ClipTypeStat(type: 'url', count: 20, percentage: 20),
      ],
      activityStats: [
        DailyActivityStat(date: DateTime.now(), count: 10),
      ],
    );

    whenListen(
      mockAnalyticsBloc,
      Stream.value(AnalyticsLoaded(overview)),
      initialState: AnalyticsLoaded(overview),
    );

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Total Clips'), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
    expect(find.text('Pinned Items'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('Weekly Activity'), findsOneWidget);
    expect(find.text('Content Types'), findsOneWidget);
  });

  testWidgets('renders error state', (WidgetTester tester) async {
    whenListen(
      mockAnalyticsBloc,
      Stream.value(const AnalyticsError('Failed to load')),
      initialState: const AnalyticsError('Failed to load'),
    );

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pump();

    expect(find.text('Error: Failed to load'), findsOneWidget);
  });
}
