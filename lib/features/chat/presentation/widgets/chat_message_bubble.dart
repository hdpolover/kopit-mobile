import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../domain/entities/chat_message.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/chat_bloc.dart';
import '../bloc/chat_event.dart';
import 'chat_references_sheet.dart';

class ChatMessageBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatMessageBubble({super.key, required this.message});

  List<int> _extractReferencedIds(String content) {
    final regex = RegExp(r'copy://(\d+)');
    final matches = regex.allMatches(content);
    return matches.map((m) => int.parse(m.group(1)!)).toSet().toList();
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    // Determine colors
    // Use slightly different shades to ensure good contrast
    final backgroundColor = isUser ? colorScheme.primary : (theme.brightness == Brightness.light ? Colors.grey[200] : Colors.grey[800]);
    final textColor = isUser ? colorScheme.onPrimary : (theme.brightness == Brightness.light ? Colors.black87 : Colors.white);
    
    final referencedIds = isUser ? <int>[] : _extractReferencedIds(message.content);

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
            bottomRight: isUser ? Radius.zero : const Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectionArea(
              child: MarkdownBody(
                data: message.content,
                selectable: false,
                styleSheet: MarkdownStyleSheet(
                  a: TextStyle(color: isUser ? Colors.white : Colors.blueAccent, decoration: TextDecoration.underline),
                  p: TextStyle(color: textColor),
                listBullet: TextStyle(color: textColor),
                strong: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                em: TextStyle(color: textColor, fontStyle: FontStyle.italic),
                blockquote: TextStyle(color: textColor.withOpacity(0.8)),
                code: TextStyle(
                  backgroundColor: isUser ? Colors.white.withOpacity(0.2) : Colors.black.withOpacity(0.05),
                  color: textColor,
                  fontFamily: 'monospace',
                  fontSize: 13,
                ),
                codeblockDecoration: BoxDecoration(
                   color: isUser ? Colors.black.withOpacity(0.1) : (theme.brightness == Brightness.light ? Colors.white : Colors.black26),
                   borderRadius: BorderRadius.circular(8),
                   border: Border.all(color: Colors.grey.withOpacity(0.3)),
                ),
              ),
              onTapLink: (text, href, title) {
                if (href != null && href.startsWith('copy://')) {
                  final idString = href.replaceFirst('copy://', '');
                  final id = int.tryParse(idString);
                  if (id != null) {
                    context.read<ChatBloc>().add(CopyClipFromChat(id));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Item copied to clipboard!')),
                    );
                  }
                }
              },
            ),
            ),
            if (referencedIds.isNotEmpty) ...[
               const SizedBox(height: 12),
               Divider(height: 1, color: textColor.withOpacity(0.2)),
               const SizedBox(height: 8),
               InkWell(
                 onTap: () {
                   showModalBottomSheet(
                     context: context,
                     isScrollControlled: true,
                     useSafeArea: true,
                     backgroundColor: Colors.transparent,
                     builder: (context) => ChatReferencesSheet(clipIds: referencedIds),
                   );
                 },
                 child: Row(
                   mainAxisSize: MainAxisSize.min,
                   children: [
                     Icon(Icons.list_alt, size: 16, color: textColor.withOpacity(0.8)),
                     const SizedBox(width: 6),
                     Text(
                       'View ${referencedIds.length} referenced items',
                       style: TextStyle(
                         color: textColor.withOpacity(0.9),
                         fontSize: 12,
                         fontWeight: FontWeight.w600,
                       ),
                     ),
                     const SizedBox(width: 4),
                     Icon(Icons.arrow_forward_ios, size: 10, color: textColor.withOpacity(0.6)),
                   ],
                 ),
               ),
            ],
            if (!isUser && referencedIds.isEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: message.content));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Message copied to clipboard')),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: textColor.withOpacity(0.6),
                    ),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
