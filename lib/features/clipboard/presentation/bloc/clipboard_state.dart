import 'package:equatable/equatable.dart';
import '../../domain/entities/clipboard_item.dart';

abstract class ClipboardState extends Equatable {
  const ClipboardState();

  @override
  List<Object> get props => [];
}

class ClipboardLoading extends ClipboardState {}

class ClipboardLoaded extends ClipboardState {
  final List<ClipboardItem> items;
  final bool hasMore;
  final int currentLimit;

  const ClipboardLoaded(
    this.items, {
    this.hasMore = false,
    this.currentLimit = 10,
  });

  ClipboardLoaded copyWith({
    List<ClipboardItem>? items,
    bool? hasMore,
    int? currentLimit,
  }) {
    return ClipboardLoaded(
      items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      currentLimit: currentLimit ?? this.currentLimit,
    );
  }

  @override
  List<Object> get props => [items, hasMore, currentLimit];
}

class ClipboardError extends ClipboardState {
  final String message;

  const ClipboardError(this.message);

  @override
  List<Object> get props => [message];
}
