import 'package:bloc_test/bloc_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:kopit/core/usecases/usecase.dart';
import 'package:kopit/core/error/failures.dart';
import 'package:kopit/features/clipboard/domain/entities/clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/repositories/clipboard_repository.dart';
import 'package:kopit/features/clipboard/domain/usecases/add_clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/usecases/delete_all_clipboard_items.dart';
import 'package:kopit/features/clipboard/domain/usecases/delete_clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/usecases/get_clipboard_items.dart';
import 'package:kopit/features/clipboard/domain/usecases/perform_maintenance.dart';
import 'package:kopit/features/clipboard/domain/usecases/search_clipboard_items.dart';
import 'package:kopit/features/clipboard/domain/usecases/toggle_pin_item.dart';
import 'package:kopit/features/clipboard/presentation/bloc/clipboard_bloc.dart';
import 'package:kopit/features/clipboard/presentation/bloc/clipboard_event.dart' as clipboard_events;
import 'package:kopit/features/clipboard/presentation/bloc/clipboard_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'clipboard_bloc_test.mocks.dart';

@GenerateMocks([
  GetClipboardItems,
  AddClipboardItem,
  DeleteClipboardItem,
  TogglePinItem,
  SearchClipboardItems,
  DeleteAllClipboardItems,
  PerformMaintenance,
  ClipboardRepository,
])
void main() {
  late ClipboardBloc clipboardBloc;
  late MockGetClipboardItems mockGetClipboardItems;
  late MockAddClipboardItem mockAddClipboardItem;
  late MockDeleteClipboardItem mockDeleteClipboardItem;
  late MockTogglePinItem mockTogglePinItem;
  late MockSearchClipboardItems mockSearchClipboardItems;
  late MockDeleteAllClipboardItems mockDeleteAllClipboardItems;
  late MockPerformMaintenance mockPerformMaintenance;
  late MockClipboardRepository mockClipboardRepository;

  setUp(() {
    provideDummy<Either<Failure, void>>(const Right(null));
    provideDummy<Either<Failure, List<ClipboardItem>>>(const Right([]));

    mockGetClipboardItems = MockGetClipboardItems();
    mockAddClipboardItem = MockAddClipboardItem();
    mockDeleteClipboardItem = MockDeleteClipboardItem();
    mockTogglePinItem = MockTogglePinItem();
    mockSearchClipboardItems = MockSearchClipboardItems();
    mockDeleteAllClipboardItems = MockDeleteAllClipboardItems();
    mockPerformMaintenance = MockPerformMaintenance();
    mockClipboardRepository = MockClipboardRepository();

    when(mockPerformMaintenance(any)).thenAnswer((_) async => const Right(null));

    clipboardBloc = ClipboardBloc(
      mockGetClipboardItems,
      mockAddClipboardItem,
      mockDeleteClipboardItem,
      mockTogglePinItem,
      mockSearchClipboardItems,
      mockDeleteAllClipboardItems,
      mockPerformMaintenance,
      mockClipboardRepository,
    );
  });

  tearDown(() {
    clipboardBloc.close();
  });

  final tClipboardItem = ClipboardItem(
    id: 1,
    content: 'Test Content',
    createdAt: DateTime.now(),
  );
  final tClipboardList = [tClipboardItem];

  test('initial state should be ClipboardLoading', () {
    expect(clipboardBloc.state, equals(ClipboardLoading()));
  });

  blocTest<ClipboardBloc, ClipboardState>(
    'emits [ClipboardLoading, ClipboardLoaded] when LoadClipboardItems is added and usecase returns data',
    build: () {
      when(mockGetClipboardItems.call(limit: anyNamed('limit')))
          .thenAnswer((_) => Stream.value(tClipboardList));
      return clipboardBloc;
    },
    act: (bloc) => bloc.add(clipboard_events.LoadClipboardItems()),
    expect: () => [
      ClipboardLoading(),
      ClipboardLoaded(tClipboardList),
    ],
  );

  blocTest<ClipboardBloc, ClipboardState>(
    'emits [ClipboardError] when LoadClipboardItems is added and usecase throws error',
    build: () {
      when(mockGetClipboardItems.call(limit: anyNamed('limit')))
          .thenAnswer((_) => Stream.error('Error loading clips'));
      return clipboardBloc;
    },
    act: (bloc) => bloc.add(clipboard_events.LoadClipboardItems()),
    expect: () => [
      ClipboardLoading(),
      const ClipboardError('Error loading clips'),
    ],
  );

  blocTest<ClipboardBloc, ClipboardState>(
    'calls AddClipboardItem usecase when AddClipboardItem is added',
    build: () {
      when(mockAddClipboardItem.call(any))
          .thenAnswer((_) async => const Right(null));
      return clipboardBloc;
    },
    act: (bloc) => bloc.add(const clipboard_events.AddClipboardItem('New Clip')),
    verify: (bloc) {
      verify(mockAddClipboardItem.call('New Clip')).called(1);
    },
  );

  blocTest<ClipboardBloc, ClipboardState>(
    'calls DeleteClipboardItem usecase when DeleteClipboardItem is added',
    build: () {
      when(mockDeleteClipboardItem.call(any))
          .thenAnswer((_) async => const Right(null));
      return clipboardBloc;
    },
    act: (bloc) => bloc.add(const clipboard_events.DeleteClipboardItem(1)),
    verify: (bloc) {
      verify(mockDeleteClipboardItem.call(1)).called(1);
    },
  );

  blocTest<ClipboardBloc, ClipboardState>(
    'emits [ClipboardLoading, ClipboardLoaded] when SearchClipboardItems is added',
    build: () {
      when(mockSearchClipboardItems.call(any))
          .thenAnswer((_) async => Right(tClipboardList));
      return clipboardBloc;
    },
    act: (bloc) => bloc.add(const clipboard_events.SearchClipboardItems('Test')),
    expect: () => [
      ClipboardLoading(),
      // Expect isSearchResult to be true
      ClipboardLoaded(tClipboardList, hasMore: false, isSearchResult: true),
    ],
    verify: (bloc) {
      verify(mockSearchClipboardItems.call('Test')).called(1);
    },
  );

  group('CopyClipboardItem', () {
    blocTest<ClipboardBloc, ClipboardState>(
      'calls incrementCopyCount on repository when item is copied',
      build: () {
        when(mockClipboardRepository.incrementCopyCount(1))
            .thenAnswer((_) async {});
        return clipboardBloc;
      },
      act: (bloc) => bloc.add(const clipboard_events.CopyClipboardItem(1)),
      verify: (_) {
        verify(mockClipboardRepository.incrementCopyCount(1)).called(1);
      },
    );
  });
}

