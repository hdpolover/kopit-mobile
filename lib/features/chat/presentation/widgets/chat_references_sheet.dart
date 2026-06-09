import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../clipboard/domain/entities/clipboard_item.dart';
import '../../../clipboard/domain/repositories/clipboard_repository.dart';
import '../../../clipboard/presentation/widgets/clipboard_item_widget.dart';

class ChatReferencesSheet extends StatefulWidget {
  final List<int> clipIds;

  const ChatReferencesSheet({super.key, required this.clipIds});

  @override
  State<ChatReferencesSheet> createState() => _ChatReferencesSheetState();
}

class _ChatReferencesSheetState extends State<ChatReferencesSheet> {
  List<ClipboardItem>? _items;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final repo = getIt<ClipboardRepository>();
      final List<ClipboardItem> items = [];
      for (final id in widget.clipIds) {
        final item = await repo.getClipboardItem(id);
        if (item != null) {
          items.add(item);
        }
      }
      if (mounted) {
        setState(() {
          _items = items;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _togglePin(ClipboardItem item) async {
    try {
      final repo = getIt<ClipboardRepository>();
      await repo.togglePin(item.id);
      
      if (mounted && _items != null) {
        setState(() {
          final index = _items!.indexWhere((i) => i.id == item.id);
          if (index != -1) {
            _items![index] = item.copyWith(isPinned: !item.isPinned);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating pin: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: context.colorScheme.outlineVariant.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.link, color: context.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Mentioned Clips',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '${widget.clipIds.length} items',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(),

          // List
          Flexible(
            child: Builder(
              builder: (context) {
                if (_isLoading) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(),
                  ));
                }

                if (_error != null) {
                   return Center(child: Text('Error: $_error'));
                }

                if (_items == null || _items!.isEmpty) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Text('No clips found.'),
                  ));
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 32),
                  itemCount: _items!.length,
                  itemBuilder: (context, index) {
                    final item = _items![index];
                    return ClipboardItemWidget(
                      item: item,
                      onTap: () {}, // Detail view not needed here usually
                      onLongPress: () {},
                      onPinToggle: () => _togglePin(item),
                      onCopy: () {
                        Clipboard.setData(ClipboardData(text: item.content));
                        if(context.mounted) {
                          Navigator.pop(context); // Close sheet? optional
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Copied to clipboard')),
                          );
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
