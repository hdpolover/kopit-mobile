import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../domain/entities/clipboard_item.dart';

class ClipboardItemWidget extends StatelessWidget {
  final ClipboardItem item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onPinToggle;
  final VoidCallback onCopy;

  const ClipboardItemWidget({
    super.key,
    required this.item,
    required this.onTap,
    required this.onLongPress,
    required this.onPinToggle,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: context.colorScheme.outlineVariant.withOpacity(0.5),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Type Badge & Content
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.type != 'text') ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.type.toUpperCase(),
                              style: context.textTheme.labelSmall?.copyWith(
                                color: context.colorScheme.onSecondaryContainer,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          item.content,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodyMedium?.copyWith(
                            height: 1.4,
                            color: context.colorScheme.onSurface,
                            fontFamily: item.type == 'code' || item.type == 'otp' 
                                ? 'monospace' 
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Divider
              Divider(height: 1, color: context.colorScheme.outlineVariant.withOpacity(0.3)),
              const SizedBox(height: 8),

              // Metadata & Actions
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 12,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    timeago.format(item.createdAt.toLocal()),
                    style: context.textTheme.labelSmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                  const Spacer(),

                  // Smart Actions
                  if (_hasSmartAction(item.type)) ...[
                    IconButton(
                      icon: Icon(
                        _getSmartActionIcon(item.type),
                        size: 18,
                        color: context.colorScheme.primary,
                      ),
                      onPressed: () => _performSmartAction(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      tooltip: _getSmartActionLabel(item.type),
                    ),
                    const SizedBox(width: 4),
                  ],

                  // Copy Action
                  IconButton(
                    icon: Icon(
                      Icons.copy_all_outlined,
                      size: 18,
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                    onPressed: onCopy,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    tooltip: 'Copy',
                  ),

                  // Pin Action
                  IconButton(
                    icon: Icon(
                      item.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                      size: 18,
                      color: item.isPinned
                          ? context.colorScheme.primary
                          : context.colorScheme.onSurfaceVariant,
                    ),
                    onPressed: onPinToggle,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    tooltip: item.isPinned ? 'Unpin' : 'Pin',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _hasSmartAction(String type) {
    return ['url', 'email', 'phone', 'address'].contains(type);
  }

  IconData _getSmartActionIcon(String type) {
    switch (type) {
      case 'url':
        return Icons.open_in_new;
      case 'email':
        return Icons.email_outlined;
      case 'phone':
        return Icons.phone_outlined;
      case 'address':
        return Icons.map_outlined;
      default:
        return Icons.arrow_outward;
    }
  }

  String _getSmartActionLabel(String type) {
    switch (type) {
      case 'url':
        return 'Open Link';
      case 'email':
        return 'Send Email';
      case 'phone':
        return 'Call';
      case 'address':
        return 'Open Maps';
      default:
        return 'Open';
    }
  }

  Future<void> _performSmartAction(BuildContext context) async {
    final String content = item.content.trim();
    Uri? uri;

    try {
      switch (item.type) {
        case 'url':
          uri = Uri.parse(content.startsWith('http') ? content : 'https://$content');
          break;
        case 'email':
          uri = Uri(scheme: 'mailto', path: content);
          break;
        case 'phone':
          uri = Uri(scheme: 'tel', path: content.replaceAll(RegExp(r'[^\d+]'), ''));
          break;
        case 'address':
          uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(content)}');
          break;
      }

      if (uri != null) {
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
           if (context.mounted) {
             ScaffoldMessenger.of(context).showSnackBar(
               const SnackBar(content: Text('Could not perform this action')),
             );
           }
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}
