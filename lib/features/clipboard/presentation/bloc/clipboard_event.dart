import 'package:equatable/equatable.dart';
import 'package:kopit/core/enums/sort_order.dart';
import 'package:kopit/features/clipboard/domain/entities/clipboard_item.dart';

export 'package:kopit/core/enums/sort_order.dart';

sealed class ClipboardEvent extends Equatable {
  const ClipboardEvent();

  @override
  List<Object?> get props => [];
}

class LoadClipboardItems extends ClipboardEvent {
  const LoadClipboardItems();
}

class AddClipboardItem extends ClipboardEvent {
  final String content;

  const AddClipboardItem(this.content);

  @override
  List<Object> get props => [content];
}

class DeleteClipboardItem extends ClipboardEvent {
  final int id;

  const DeleteClipboardItem(this.id);

  @override
  List<Object> get props => [id];
}

class EditClipboardItem extends ClipboardEvent {
  final int id;
  final String content;

  const EditClipboardItem(this.id, this.content);

  @override
  List<Object> get props => [id, content];
}

class FilterClipboardItems extends ClipboardEvent {
  /// The clip type to filter by, or null for "All".
  final String? type;

  const FilterClipboardItems(this.type);

  @override
  List<Object?> get props => [type];
}

/// Enters/exits multi-select mode. Exiting clears the selection.
class ToggleSelectionMode extends ClipboardEvent {
  const ToggleSelectionMode();
}

/// Toggles one clip's membership in the selection (and enters selection mode).
class ToggleItemSelection extends ClipboardEvent {
  final int id;

  const ToggleItemSelection(this.id);

  @override
  List<Object> get props => [id];
}

/// Deletes every currently selected clip, then exits selection mode.
class DeleteSelectedItems extends ClipboardEvent {
  const DeleteSelectedItems();
}

class TogglePinItem extends ClipboardEvent {
  final int id;

  const TogglePinItem(this.id);

  @override
  List<Object> get props => [id];
}

class CopyClipboardItem extends ClipboardEvent {
  final int id;

  const CopyClipboardItem(this.id);

  @override
  List<Object> get props => [id];
}

class SearchClipboardItems extends ClipboardEvent {
  final String query;

  const SearchClipboardItems(this.query);

  @override
  List<Object> get props => [query];
}

class ClearAllClipboardItems extends ClipboardEvent {
  const ClearAllClipboardItems();
}

class LoadMoreClipboardItems extends ClipboardEvent {
  const LoadMoreClipboardItems();
}

class SortClipboardItems extends ClipboardEvent {
  final SortOrder order;

  const SortClipboardItems(this.order);

  @override
  List<Object> get props => [order];
}

// Internal stream-callback events dispatched by ClipboardBloc only.
class ClipboardStreamUpdated extends ClipboardEvent {
  final List<ClipboardItem> items;

  const ClipboardStreamUpdated(this.items);

  @override
  List<Object> get props => [items];
}

class ClipboardStreamErrored extends ClipboardEvent {
  final String message;

  const ClipboardStreamErrored(this.message);

  @override
  List<Object> get props => [message];
}
