import 'package:equatable/equatable.dart';
import 'package:kopit/features/clipboard/domain/entities/clipboard_item.dart';

sealed class ClipboardState extends Equatable {
  const ClipboardState();

  @override
  List<Object?> get props => [];
}

class ClipboardLoading extends ClipboardState {
  const ClipboardLoading();
}

class ClipboardLoaded extends ClipboardState {
  final List<ClipboardItem> items;
  final bool hasMore;
  final int currentLimit;
  final bool isSearchResult;
  final bool isLoadingMore;

  /// The active type filter, or null for "All".
  final String? currentFilter;

  /// Distinct clip types present in storage, for building filter chips.
  final List<String> availableTypes;

  const ClipboardLoaded(
    this.items, {
    this.hasMore = false,
    this.currentLimit = 20,
    this.isSearchResult = false,
    this.isLoadingMore = false,
    this.currentFilter,
    this.availableTypes = const [],
  });

  ClipboardLoaded copyWith({
    List<ClipboardItem>? items,
    bool? hasMore,
    int? currentLimit,
    bool? isSearchResult,
    bool? isLoadingMore,
    String? currentFilter,
    List<String>? availableTypes,
  }) {
    return ClipboardLoaded(
      items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      currentLimit: currentLimit ?? this.currentLimit,
      isSearchResult: isSearchResult ?? this.isSearchResult,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      currentFilter: currentFilter ?? this.currentFilter,
      availableTypes: availableTypes ?? this.availableTypes,
    );
  }

  @override
  List<Object?> get props => [
        items,
        hasMore,
        currentLimit,
        isSearchResult,
        isLoadingMore,
        currentFilter,
        availableTypes,
      ];
}

class ClipboardError extends ClipboardState {
  final String message;

  const ClipboardError(this.message);

  @override
  List<Object> get props => [message];
}
