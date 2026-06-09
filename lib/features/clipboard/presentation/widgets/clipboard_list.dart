import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/clipboard_watcher_service.dart';
import '../../domain/entities/clipboard_item.dart';
import '../bloc/clipboard_bloc.dart';
import '../bloc/clipboard_event.dart';
import 'clipboard_details_sheet.dart';
import 'clipboard_item_widget.dart';

class ClipboardList extends StatelessWidget {
  final List<ClipboardItem> items;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isSelectionMode;
  final Set<int> selectedIds;

  const ClipboardList({
    super.key,
    required this.items,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.isSelectionMode = false,
    this.selectedIds = const {},
  });

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          // Show loader at the end to trigger loading more
          if (index == items.length) {
            if (!isLoadingMore) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                 context.read<ClipboardBloc>().add(const LoadMoreClipboardItems());
              });
            }
            return const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: SizedBox(
                  width: 24, 
                  height: 24, 
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ),
            );
          }

          final item = items[index];
          return RepaintBoundary(
            child: Dismissible(
              key: ValueKey('clip_${item.id}_${item.isPinned}'),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                padding: const EdgeInsets.only(right: 20.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.delete_outline,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              onDismissed: (direction) {
                context.read<ClipboardBloc>().add(DeleteClipboardItem(item.id));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Item deleted'),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
              child: ClipboardItemWidget(
                item: item,
                selectionMode: isSelectionMode,
                isSelected: selectedIds.contains(item.id),
                onTap: () {
                  if (isSelectionMode) {
                    context
                        .read<ClipboardBloc>()
                        .add(ToggleItemSelection(item.id));
                  } else {
                    _showDetails(context, item);
                  }
                },
                onCopy: () => _handleCopy(context, item),
                onLongPress: () {
                  context.read<ClipboardBloc>().add(ToggleItemSelection(item.id));
                },
                onPinToggle: () {
                  context.read<ClipboardBloc>().add(TogglePinItem(item.id));
                },
              ),
            ),
          );
        },
        childCount: items.length + (hasMore ? 1 : 0),
        addAutomaticKeepAlives: false, // Performance: Don't keep off-screen items alive
        addRepaintBoundaries: false, // Performance: We manually added RepaintBoundary above
      ),
    );
  }

  void _handleCopy(BuildContext context, ClipboardItem item) {
    getIt<ClipboardWatcherService>().copyToClipboard(item.content);
    context.read<ClipboardBloc>().add(CopyClipboardItem(item.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Copied to clipboard'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _showDetails(BuildContext context, ClipboardItem item) {
    // Capture the Bloc from the parent context
    final clipboardBloc = context.read<ClipboardBloc>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      useSafeArea: true,
      builder: (bottomSheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        snap: true,
        snapSizes: const [0.6, 0.9],
        builder: (context, scrollController) => ClipboardDetailsSheet(
          item: item,
          scrollController: scrollController,
          onCopy: () {
            _handleCopy(context, item);
            Navigator.pop(bottomSheetContext);
          },
          onDelete: () {
            clipboardBloc.add(DeleteClipboardItem(item.id));
            Navigator.pop(bottomSheetContext);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Item deleted'),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          },
          onPinToggle: () {
            clipboardBloc.add(TogglePinItem(item.id));
            Navigator.pop(bottomSheetContext);
          },
          onEdit: () {
            Navigator.pop(bottomSheetContext);
            _showEditDialog(context, item, clipboardBloc);
          },
        ),
      ),
    );
  }

  void _showEditDialog(
    BuildContext context,
    ClipboardItem item,
    ClipboardBloc bloc,
  ) {
    final controller = TextEditingController(text: item.content);
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit clip'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: null,
            minLines: 3,
            maxLength: 10000,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Clip content',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final text = controller.text.trim();
                if (text.isEmpty) {
                  Navigator.pop(dialogContext);
                  return;
                }
                if (text != item.content) {
                  bloc.add(EditClipboardItem(item.id, text));
                }
                Navigator.pop(dialogContext);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    ).then((_) => controller.dispose());
  }
}
