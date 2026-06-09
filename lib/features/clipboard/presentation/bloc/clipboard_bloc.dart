import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../domain/usecases/add_clipboard_item.dart' as usecase;
import '../../domain/usecases/delete_all_clipboard_items.dart' as usecase;
import '../../domain/usecases/delete_clipboard_item.dart' as usecase;
import '../../domain/usecases/get_clipboard_items.dart' as usecase;
import '../../domain/usecases/perform_maintenance.dart' as usecase;
import '../../domain/usecases/search_clipboard_items.dart' as usecase;
import '../../domain/usecases/toggle_pin_item.dart' as usecase;
import '../../domain/usecases/increment_copy_count.dart' as usecase;
import '../../domain/usecases/update_clipboard_item.dart' as usecase;
import '../../domain/usecases/get_distinct_types.dart' as usecase;
import '../../domain/usecases/delete_clipboard_items.dart' as usecase;
import '../../../../core/usecases/usecase.dart';
import 'clipboard_event.dart';
import 'clipboard_state.dart';

@injectable
class ClipboardBloc extends Bloc<ClipboardEvent, ClipboardState> {
  final usecase.GetClipboardItems _getClipboardItems;
  final usecase.AddClipboardItem _addClipboardItem;
  final usecase.DeleteClipboardItem _deleteClipboardItem;
  final usecase.TogglePinItem _togglePinItem;
  final usecase.SearchClipboardItems _searchClipboardItems;
  final usecase.DeleteAllClipboardItems _deleteAllClipboardItems;
  final usecase.PerformMaintenance _performMaintenance;
  final usecase.IncrementCopyCount _incrementCopyCount;
  final usecase.UpdateClipboardItem _updateClipboardItem;
  final usecase.GetDistinctTypes _getDistinctTypes;
  final usecase.DeleteClipboardItems _deleteClipboardItems;

  StreamSubscription? _clipboardSubscription;
  static const int _initialLimit = 20;
  static const int _maxLimit = 1000;
  static const int _loadMoreIncrement = 20;
  int _currentLimit = _initialLimit;
  SortOrder _currentSortOrder = SortOrder.newest;
  String? _currentTypeFilter;
  List<String> _availableTypes = const [];
  bool _selectionMode = false;
  Set<int> _selectedIds = const {};

  ClipboardBloc(
    this._getClipboardItems,
    this._addClipboardItem,
    this._deleteClipboardItem,
    this._togglePinItem,
    this._searchClipboardItems,
    this._deleteAllClipboardItems,
    this._performMaintenance,
    this._incrementCopyCount,
    this._updateClipboardItem,
    this._getDistinctTypes,
    this._deleteClipboardItems,
  ) : super(const ClipboardLoading()) {
    on<LoadClipboardItems>(_onLoadClipboardItems);
    on<LoadMoreClipboardItems>(_onLoadMoreClipboardItems);
    on<AddClipboardItem>(_onAddClipboardItem);
    on<DeleteClipboardItem>(_onDeleteClipboardItem);
    on<EditClipboardItem>(_onEditClipboardItem);
    on<FilterClipboardItems>(_onFilterClipboardItems);
    on<ToggleSelectionMode>(_onToggleSelectionMode);
    on<ToggleItemSelection>(_onToggleItemSelection);
    on<DeleteSelectedItems>(_onDeleteSelectedItems);
    on<TogglePinItem>(_onTogglePinItem);
    on<CopyClipboardItem>(_onCopyClipboardItem);
    on<SearchClipboardItems>(_onSearchClipboardItems);
    on<SortClipboardItems>(_onSortClipboardItems);
    on<ClearAllClipboardItems>(_onClearAllClipboardItems);
    on<ClipboardStreamUpdated>(_onClipboardStreamUpdated);
    on<ClipboardStreamErrored>(
      (event, emit) => emit(ClipboardError(event.message)),
    );
  }

  void _startStream() {
    _clipboardSubscription?.cancel();
    _clipboardSubscription = _getClipboardItems(
      limit: _currentLimit,
      sortOrder: _currentSortOrder,
      typeFilter: _currentTypeFilter,
    ).listen(
      (items) => add(ClipboardStreamUpdated(items)),
      onError: (error) => add(ClipboardStreamErrored(error.toString())),
    );
  }

  void _onClipboardStreamUpdated(
    ClipboardStreamUpdated event,
    Emitter<ClipboardState> emit,
  ) {
    final hasMore =
        event.items.length >= _currentLimit && _currentLimit < _maxLimit;
    emit(
      ClipboardLoaded(
        event.items,
        hasMore: hasMore,
        currentLimit: _currentLimit,
        isLoadingMore: false,
        currentFilter: _currentTypeFilter,
        availableTypes: _availableTypes,
        isSelectionMode: _selectionMode,
        selectedIds: _selectedIds,
      ),
    );
  }

  Future<void> _onLoadClipboardItems(
    LoadClipboardItems event,
    Emitter<ClipboardState> emit,
  ) async {
    emit(const ClipboardLoading());
    _performMaintenance(NoParams());
    _currentLimit = _initialLimit;
    _currentSortOrder = SortOrder.newest;
    _currentTypeFilter = null;
    _clearSelection();
    _availableTypes = await _getDistinctTypes();
    _startStream();
  }

  void _clearSelection() {
    _selectionMode = false;
    _selectedIds = const {};
  }

  void _onToggleSelectionMode(
    ToggleSelectionMode event,
    Emitter<ClipboardState> emit,
  ) {
    final current = state;
    if (current is! ClipboardLoaded) return;
    _selectionMode = !_selectionMode;
    if (!_selectionMode) _selectedIds = const {};
    emit(current.copyWith(
      isSelectionMode: _selectionMode,
      selectedIds: _selectedIds,
    ));
  }

  void _onToggleItemSelection(
    ToggleItemSelection event,
    Emitter<ClipboardState> emit,
  ) {
    final current = state;
    if (current is! ClipboardLoaded) return;
    final next = Set<int>.from(_selectedIds);
    if (!next.remove(event.id)) next.add(event.id);
    _selectedIds = next;
    _selectionMode = next.isNotEmpty;
    emit(current.copyWith(
      isSelectionMode: _selectionMode,
      selectedIds: _selectedIds,
    ));
  }

  Future<void> _onDeleteSelectedItems(
    DeleteSelectedItems event,
    Emitter<ClipboardState> emit,
  ) async {
    final ids = _selectedIds.toList();
    _clearSelection();
    if (ids.isEmpty) return;
    final result = await _deleteClipboardItems(ids);
    result.fold(
      (failure) => emit(ClipboardError(failure.message)),
      (_) {}, // stream re-emits the trimmed list with selection cleared
    );
  }

  void _onEditClipboardItem(
    EditClipboardItem event,
    Emitter<ClipboardState> emit,
  ) async {
    final result = await _updateClipboardItem(
      usecase.EditClipParams(id: event.id, content: event.content),
    );
    result.fold(
      (failure) => emit(ClipboardError(failure.message)),
      (_) {},
    );
  }

  Future<void> _onFilterClipboardItems(
    FilterClipboardItems event,
    Emitter<ClipboardState> emit,
  ) async {
    _currentTypeFilter = event.type;
    _currentLimit = _initialLimit;
    _clearSelection();
    // Refresh available types in case the data changed since last load.
    _availableTypes = await _getDistinctTypes();
    _startStream();
  }

  void _onLoadMoreClipboardItems(
    LoadMoreClipboardItems event,
    Emitter<ClipboardState> emit,
  ) {
    final currentState = state;
    if (currentState is! ClipboardLoaded) return;
    if (!currentState.hasMore || currentState.isLoadingMore) return;

    emit(currentState.copyWith(isLoadingMore: true));
    _currentLimit = (_currentLimit + _loadMoreIncrement).clamp(
      _initialLimit,
      _maxLimit,
    );
    _startStream();
  }

  void _onAddClipboardItem(
    AddClipboardItem event,
    Emitter<ClipboardState> emit,
  ) async {
    final result = await _addClipboardItem(event.content);
    result.fold(
      (failure) => emit(ClipboardError(failure.message)),
      (_) {},
    );
  }

  void _onDeleteClipboardItem(
    DeleteClipboardItem event,
    Emitter<ClipboardState> emit,
  ) async {
    final result = await _deleteClipboardItem(event.id);
    result.fold(
      (failure) => emit(ClipboardError(failure.message)),
      (_) {},
    );
  }

  void _onTogglePinItem(
    TogglePinItem event,
    Emitter<ClipboardState> emit,
  ) async {
    final result = await _togglePinItem(event.id);
    result.fold(
      (failure) => emit(ClipboardError(failure.message)),
      (_) {},
    );
  }

  void _onCopyClipboardItem(
    CopyClipboardItem event,
    Emitter<ClipboardState> emit,
  ) async {
    await _incrementCopyCount(event.id);
  }

  void _onSearchClipboardItems(
    SearchClipboardItems event,
    Emitter<ClipboardState> emit,
  ) async {
    if (event.query.trim().isEmpty) {
      add(const LoadClipboardItems());
      return;
    }

    _clipboardSubscription?.cancel();
    _clearSelection();
    emit(const ClipboardLoading());

    final result = await _searchClipboardItems(event.query);
    result.fold(
      (failure) => emit(ClipboardError(failure.message)),
      (results) => emit(ClipboardLoaded(results, hasMore: false, isSearchResult: true)),
    );
  }

  void _onSortClipboardItems(
    SortClipboardItems event,
    Emitter<ClipboardState> emit,
  ) {
    _currentSortOrder = event.order;
    _currentLimit = _initialLimit;
    _clearSelection();
    _startStream();
  }

  void _onClearAllClipboardItems(
    ClearAllClipboardItems event,
    Emitter<ClipboardState> emit,
  ) async {
    final result = await _deleteAllClipboardItems(NoParams());
    result.fold(
      (failure) => emit(ClipboardError(failure.message)),
      (_) {},
    );
  }

  @override
  Future<void> close() {
    _clipboardSubscription?.cancel();
    return super.close();
  }
}
