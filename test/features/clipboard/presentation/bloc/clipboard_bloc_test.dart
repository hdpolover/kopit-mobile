import 'package:bloc_test/bloc_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:kopit/core/error/failures.dart';
import 'package:kopit/features/clipboard/domain/entities/clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/usecases/add_clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/usecases/delete_all_clipboard_items.dart';
import 'package:kopit/features/clipboard/domain/usecases/delete_clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/usecases/get_clipboard_items.dart';
import 'package:kopit/features/clipboard/domain/usecases/increment_copy_count.dart';
import 'package:kopit/features/clipboard/domain/usecases/perform_maintenance.dart';
import 'package:kopit/features/clipboard/domain/usecases/search_clipboard_items.dart';
import 'package:kopit/features/clipboard/domain/usecases/toggle_pin_item.dart';
import 'package:kopit/features/clipboard/domain/usecases/update_clipboard_item.dart';
import 'package:kopit/features/clipboard/domain/usecases/get_distinct_types.dart';
import 'package:kopit/features/clipboard/domain/usecases/delete_clipboard_items.dart';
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
  IncrementCopyCount,
  UpdateClipboardItem,
  GetDistinctTypes,
  DeleteClipboardItems,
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
  late MockIncrementCopyCount mockIncrementCopyCount;
  late MockUpdateClipboardItem mockUpdateClipboardItem;
  late MockGetDistinctTypes mockGetDistinctTypes;
  late MockDeleteClipboardItems mockDeleteClipboardItems;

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
    mockIncrementCopyCount = MockIncrementCopyCount();
    mockUpdateClipboardItem = MockUpdateClipboardItem();
    mockGetDistinctTypes = MockGetDistinctTypes();
    mockDeleteClipboardItems = MockDeleteClipboardItems();

    when(mockPerformMaintenance(any)).thenAnswer((_) async => const Right(null));
    when(mockGetDistinctTypes()).thenAnswer((_) async => <String>[]);
    when(mockUpdateClipboardItem(any))
        .thenAnswer((_) async => const Right(null));
    when(mockDeleteClipboardItems(any))
        .thenAnswer((_) async => const Right(null));

    clipboardBloc = ClipboardBloc(
      mockGetClipboardItems,
      mockAddClipboardItem,
      mockDeleteClipboardItem,
      mockTogglePinItem,
      mockSearchClipboardItems,
      mockDeleteAllClipboardItems,
      mockPerformMaintenance,
      mockIncrementCopyCount,
      mockUpdateClipboardItem,
      mockGetDistinctTypes,
      mockDeleteClipboardItems,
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

  blocTest<ClipboardBloc, ClipboardState>(
    'calls UpdateClipboardItem usecase when EditClipboardItem is added',
    build: () {
      when(mockUpdateClipboardItem(any))
          .thenAnswer((_) async => const Right(null));
      return clipboardBloc;
    },
    act: (bloc) =>
        bloc.add(const clipboard_events.EditClipboardItem(1, 'Edited')),
    verify: (bloc) {
      final captured =
          verify(mockUpdateClipboardItem(captureAny)).captured.single
              as EditClipParams;
      expect(captured.id, 1);
      expect(captured.content, 'Edited');
    },
  );

  blocTest<ClipboardBloc, ClipboardState>(
    'streams items filtered by type when FilterClipboardItems is added',
    build: () {
      when(mockGetDistinctTypes()).thenAnswer((_) async => ['text', 'url']);
      when(
        mockGetClipboardItems.call(
          limit: anyNamed('limit'),
          sortOrder: anyNamed('sortOrder'),
          typeFilter: anyNamed('typeFilter'),
        ),
      ).thenAnswer((_) => Stream.value(tClipboardList));
      return clipboardBloc;
    },
    act: (bloc) => bloc.add(const clipboard_events.FilterClipboardItems('url')),
    expect: () => [
      ClipboardLoaded(
        tClipboardList,
        currentFilter: 'url',
        availableTypes: const ['text', 'url'],
      ),
    ],
    verify: (bloc) {
      verify(
        mockGetClipboardItems.call(
          limit: anyNamed('limit'),
          sortOrder: anyNamed('sortOrder'),
          typeFilter: 'url',
        ),
      ).called(1);
    },
  );

  blocTest<ClipboardBloc, ClipboardState>(
    'ToggleItemSelection selects an item and enters selection mode',
    seed: () => ClipboardLoaded(tClipboardList),
    build: () => clipboardBloc,
    act: (bloc) => bloc.add(const clipboard_events.ToggleItemSelection(1)),
    expect: () => [
      ClipboardLoaded(tClipboardList, isSelectionMode: true, selectedIds: const {1}),
    ],
  );

  blocTest<ClipboardBloc, ClipboardState>(
    'DeleteSelectedItems deletes the selected ids via the usecase',
    seed: () => ClipboardLoaded(tClipboardList),
    build: () {
      when(mockDeleteClipboardItems(any))
          .thenAnswer((_) async => const Right(null));
      return clipboardBloc;
    },
    act: (bloc) {
      bloc.add(const clipboard_events.ToggleItemSelection(1));
      bloc.add(const clipboard_events.DeleteSelectedItems());
    },
    verify: (bloc) {
      final captured =
          verify(mockDeleteClipboardItems(captureAny)).captured.single
              as List<int>;
      expect(captured, [1]);
    },
  );

  group('CopyClipboardItem', () {
    blocTest<ClipboardBloc, ClipboardState>(
      'calls IncrementCopyCount use case when item is copied',
      build: () {
        when(mockIncrementCopyCount.call(1)).thenAnswer((_) async {});
        return clipboardBloc;
      },
      act: (bloc) => bloc.add(const clipboard_events.CopyClipboardItem(1)),
      verify: (_) {
        verify(mockIncrementCopyCount.call(1)).called(1);
      },
    );
  });
}
