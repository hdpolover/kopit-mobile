import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../domain/entities/clipboard_item.dart';
import '../../domain/usecases/add_clipboard_item.dart' as usecase;
import '../../domain/usecases/delete_all_clipboard_items.dart' as usecase;
import '../../domain/usecases/delete_clipboard_item.dart' as usecase;
import '../../domain/usecases/get_clipboard_items.dart' as usecase;
import '../../domain/usecases/perform_maintenance.dart' as usecase;
import '../../domain/usecases/search_clipboard_items.dart' as usecase;
import '../../domain/usecases/toggle_pin_item.dart' as usecase;
import '../../../../core/usecases/usecase.dart';
import 'clipboard_event.dart';
import 'clipboard_state.dart';

// Internal events
class _ClipboardUpdated extends ClipboardEvent {
  final List<ClipboardItem> items;
  const _ClipboardUpdated(this.items);
  @override
  List<Object> get props => [items];
}

class _ClipboardErrorEvent extends ClipboardEvent {
  final String message;
  const _ClipboardErrorEvent(this.message);
  @override
  List<Object> get props => [message];
}

@injectable
class ClipboardBloc extends Bloc<ClipboardEvent, ClipboardState> {
  final usecase.GetClipboardItems _getClipboardItems;
  final usecase.AddClipboardItem _addClipboardItem;
  final usecase.DeleteClipboardItem _deleteClipboardItem;
  final usecase.TogglePinItem _togglePinItem;
  final usecase.SearchClipboardItems _searchClipboardItems;
  final usecase.DeleteAllClipboardItems _deleteAllClipboardItems;
  final usecase.PerformMaintenance _performMaintenance;
  
  StreamSubscription? _clipboardSubscription;
  static const int _initialLimit = 20;
  static const int _maxLimit = 1000;
  static const int _loadMoreIncrement = 20;
  int _currentLimit = _initialLimit;

  ClipboardBloc(
    this._getClipboardItems,
    this._addClipboardItem,
    this._deleteClipboardItem,
    this._togglePinItem,
    this._searchClipboardItems,
    this._deleteAllClipboardItems,
    this._performMaintenance,
  ) : super(ClipboardLoading()) {
    on<LoadClipboardItems>(_onLoadClipboardItems);
    on<LoadMoreClipboardItems>(_onLoadMoreClipboardItems);
    on<AddClipboardItem>(_onAddClipboardItem);
    on<DeleteClipboardItem>(_onDeleteClipboardItem);
    on<TogglePinItem>(_onTogglePinItem);
    on<SearchClipboardItems>(_onSearchClipboardItems);
    on<SortClipboardItems>(_onSortClipboardItems);
    on<ClearAllClipboardItems>(_onClearAllClipboardItems);

    // Internal handlers
    on<_ClipboardUpdated>(_onClipboardUpdated);
    on<_ClipboardErrorEvent>(
      (event, emit) => emit(ClipboardError(event.message)),
    );
  }

  void _onClipboardUpdated(
    _ClipboardUpdated event,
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
      ),
    );
  }

  void _onLoadClipboardItems(
    LoadClipboardItems event,
    Emitter<ClipboardState> emit,
  ) {
    emit(ClipboardLoading());
    // Perform maintenance in background
    _performMaintenance(NoParams());

    _currentLimit = _initialLimit;
    _clipboardSubscription?.cancel();
    // Start with 10 items, max 50
    _clipboardSubscription = _getClipboardItems(limit: _currentLimit)
        .listen(
          (items) => add(_ClipboardUpdated(items)),
          onError: (error) => add(_ClipboardErrorEvent(error.toString())),
        );
  }

  void _onLoadMoreClipboardItems(
    LoadMoreClipboardItems event,
    Emitter<ClipboardState> emit,
  ) async {
    final currentState = state;
    if (currentState is! ClipboardLoaded) return;
    if (!currentState.hasMore || currentState.isLoadingMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    // Increase limit by increment, but cap at max
    _currentLimit = (_currentLimit + _loadMoreIncrement).clamp(
      _initialLimit,
      _maxLimit,
    );

    // Cancel and restart with new limit
    _clipboardSubscription?.cancel();
    _clipboardSubscription = _getClipboardItems(limit: _currentLimit)
        .listen(
          (items) => add(_ClipboardUpdated(items)),
          onError: (error) => add(_ClipboardErrorEvent(error.toString())),
        );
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

  void _onSearchClipboardItems(
    SearchClipboardItems event,
    Emitter<ClipboardState> emit,
  ) async {
    if (event.query.trim().isEmpty) {
      add(LoadClipboardItems());
      return;
    }

    _clipboardSubscription?.cancel();
    emit(ClipboardLoading());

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
    final currentState = state;
    if (currentState is! ClipboardLoaded) return;

    final items = List<ClipboardItem>.from(currentState.items);

    switch (event.order) {
      case SortOrder.newest:
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case SortOrder.oldest:
        items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case SortOrder.alphabetical:
        items.sort(
          (a, b) => a.content.toLowerCase().compareTo(b.content.toLowerCase()),
        );
        break;
    }

    emit(
      ClipboardLoaded(
        items,
        hasMore: currentState.hasMore,
        currentLimit: currentState.currentLimit,
        isSearchResult: currentState.isSearchResult,
        isLoadingMore: currentState.isLoadingMore,
      ),
    );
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
