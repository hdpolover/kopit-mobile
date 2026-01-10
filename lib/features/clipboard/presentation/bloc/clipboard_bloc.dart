import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../domain/entities/clipboard_item.dart';
import '../../domain/repositories/clipboard_repository.dart';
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
  final ClipboardRepository _repository;
  StreamSubscription? _clipboardSubscription;
  static const int _initialLimit = 10;
  static const int _maxLimit = 50;
  static const int _loadMoreIncrement = 10;
  int _currentLimit = _initialLimit;

  ClipboardBloc(this._repository) : super(ClipboardLoading()) {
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
      ),
    );
  }

  void _onLoadClipboardItems(
    LoadClipboardItems event,
    Emitter<ClipboardState> emit,
  ) {
    emit(ClipboardLoading());
    _currentLimit = _initialLimit;
    _clipboardSubscription?.cancel();
    // Start with 10 items, max 50
    _clipboardSubscription = _repository
        .getClipboardItems(limit: _currentLimit)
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
    if (!currentState.hasMore) return;

    // Increase limit by increment, but cap at max
    _currentLimit = (_currentLimit + _loadMoreIncrement).clamp(
      _initialLimit,
      _maxLimit,
    );

    // Cancel and restart with new limit
    _clipboardSubscription?.cancel();
    _clipboardSubscription = _repository
        .getClipboardItems(limit: _currentLimit)
        .listen(
          (items) => add(_ClipboardUpdated(items)),
          onError: (error) => add(_ClipboardErrorEvent(error.toString())),
        );
  }

  void _onAddClipboardItem(
    AddClipboardItem event,
    Emitter<ClipboardState> emit,
  ) async {
    try {
      await _repository.addClipboardItem(event.content);
    } catch (e) {
      emit(ClipboardError(e.toString()));
    }
  }

  void _onDeleteClipboardItem(
    DeleteClipboardItem event,
    Emitter<ClipboardState> emit,
  ) async {
    try {
      await _repository.deleteClipboardItem(event.id);
    } catch (e) {
      emit(ClipboardError(e.toString()));
    }
  }

  void _onTogglePinItem(
    TogglePinItem event,
    Emitter<ClipboardState> emit,
  ) async {
    try {
      await _repository.togglePin(event.id);
    } catch (e) {
      emit(ClipboardError(e.toString()));
    }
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

    try {
      final results = await _repository.searchClipboardItems(event.query);
      // Search results are already limited to 50 and don't support pagination
      emit(ClipboardLoaded(results, hasMore: false, isSearchResult: true));
    } catch (e) {
      emit(ClipboardError(e.toString()));
    }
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
      ),
    );
  }

  void _onClearAllClipboardItems(
    ClearAllClipboardItems event,
    Emitter<ClipboardState> emit,
  ) async {
    try {
      await _repository.deleteAllClipboardItems();
    } catch (e) {
      emit(ClipboardError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _clipboardSubscription?.cancel();
    return super.close();
  }
}
