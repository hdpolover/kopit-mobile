import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../domain/entities/clipboard_item.dart';

class ClipboardItemWidget extends StatefulWidget {
  final ClipboardItem item;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onPinToggle;
  final VoidCallback onCopy;
  final bool selectionMode;
  final bool isSelected;

  const ClipboardItemWidget({
    super.key,
    required this.item,
    required this.onTap,
    required this.onLongPress,
    required this.onPinToggle,
    required this.onCopy,
    this.selectionMode = false,
    this.isSelected = false,
  });

  @override
  State<ClipboardItemWidget> createState() => _ClipboardItemWidgetState();
}

class _ClipboardItemWidgetState extends State<ClipboardItemWidget> {
  bool _isObscured = false;

  @override
  void initState() {
    super.initState();
    _isObscured = widget.item.isSensitive;
  }

  // Update state if new item comes (e.g. reused widget)
  @override
  void didUpdateWidget(ClipboardItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item.id != oldWidget.item.id) {
       _isObscured = widget.item.isSensitive;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.hardEdge,
      elevation: 0,
      color: widget.isSelected
          ? context.colorScheme.primaryContainer.withValues(alpha: 0.4)
          : null,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2), // Tighter vertical margin
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: widget.isSelected
              ? context.colorScheme.primary
              : context.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: widget.isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: (!widget.selectionMode && _isObscured)
            ? () {
                setState(() {
                  _isObscured = false;
                });
              }
            : widget.onTap,
        onLongPress: widget.onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(10), // Tighter padding
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Content Area
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.selectionMode) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 10, top: 2),
                      child: Icon(
                        widget.isSelected
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color: widget.isSelected
                            ? context.colorScheme.primary
                            : context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildContent(),
                        if (!_isObscured && widget.item.summary != null && widget.item.summary!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.auto_awesome, size: 12, color: context.colorScheme.primary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    widget.item.summary!,
                                    style: context.textTheme.bodySmall?.copyWith(
                                      color: context.colorScheme.onSurfaceVariant,
                                      fontStyle: FontStyle.italic,
                                      fontSize: 11,
                                      height: 1.2
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (widget.item.isSensitive)
                    IconButton(
                      icon: Icon(
                        _isObscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        size: 20,
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                         setState(() {
                           _isObscured = !_isObscured;
                         });
                      },
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                ],
              ),
              const SizedBox(height: 6),

              // 2. Dense Footer (Metadata & Actions)
              Row(
                children: [
                  if (widget.item.type != 'text') ...[
                    _buildBadge(
                      context, 
                      widget.item.type.toUpperCase(), 
                      context.colorScheme.secondaryContainer, 
                      context.colorScheme.onSecondaryContainer
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (widget.item.isSensitive) ...[
                     _buildBadge(
                      context, 
                      'SENSITIVE',
                      Colors.red.withValues(alpha: 0.1),
                      Colors.red,
                      icon: Icons.lock_outline,
                    ),
                    const SizedBox(width: 6),
                  ],
                  // Timestamp
                  Icon(
                    Icons.access_time,
                    size: 10,
                    color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    timeago.format(widget.item.createdAt.toLocal()),
                    style: context.textTheme.labelSmall?.copyWith(
                      color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      fontSize: 10,
                    ),
                  ),
                  
                  const Spacer(),

                  // Compact Actions
                  if (!_isObscured && _hasSmartAction(widget.item.type)) ...[
                    _buildCompactAction(
                      context, 
                       _getSmartActionIcon(widget.item.type),
                       () => _performSmartAction(context),
                       color: context.colorScheme.primary
                    ),
                    const SizedBox(width: 2),
                  ],

                  _buildCompactAction(
                    context, 
                    Icons.copy_all_outlined, 
                    widget.onCopy
                  ),
                  const SizedBox(width: 2),
                  _buildCompactAction(
                    context, 
                    widget.item.isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                    widget.onPinToggle,
                    color: widget.item.isPinned ? context.colorScheme.primary : null
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(BuildContext context, String label, Color bg, Color fg, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if(icon != null) ...[
             Icon(icon, size: 8, color: fg),
             const SizedBox(width: 2),
          ],
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              color: fg,
              fontSize: 8,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactAction(BuildContext context, IconData icon, VoidCallback onTap, {Color? color}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(
          icon,
          size: 18,
          color: color ?? context.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
  Widget _buildContent() {
    if (_isObscured) {
      return Text(
        '•••• •••• •••• ••••', // 4 groups of dots
        style: context.textTheme.bodyMedium?.copyWith(
          height: 1.4,
          color: context.colorScheme.onSurface.withValues(alpha: 0.5),
          letterSpacing: 2,
          fontWeight: FontWeight.w900,
        ),
      );
    }
    
    return Text(
      widget.item.content,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: context.textTheme.bodyMedium?.copyWith(
        height: 1.4,
        color: context.colorScheme.onSurface,
        fontFamily: widget.item.type == 'code' || widget.item.type == 'otp' 
            ? 'monospace' 
            : null,
      ),
    );
  }


  static const _smartActionTypes = {'url', 'email', 'phone', 'address'};

  bool _hasSmartAction(String type) {
    return _smartActionTypes.contains(type);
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


  Future<void> _performSmartAction(BuildContext context) async {
    final String content = widget.item.content.trim();
    Uri? uri;

    try {
      switch (widget.item.type) {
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
