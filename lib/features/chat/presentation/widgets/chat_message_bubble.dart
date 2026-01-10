import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../domain/entities/chat_message.dart';

class ChatMessageBubble extends StatelessWidget {
  final ChatMessage message;

  const ChatMessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    
    // Determine colors
    // Use slightly different shades to ensure good contrast
    final backgroundColor = isUser ? colorScheme.primary : (theme.brightness == Brightness.light ? Colors.grey[200] : Colors.grey[800]);
    final textColor = isUser ? colorScheme.onPrimary : (theme.brightness == Brightness.light ? Colors.black87 : Colors.white);
    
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
            MarkdownBody(
              data: message.content,
              selectable: true,
              styleSheet: MarkdownStyleSheet(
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
              onTapText: () {
                // Optional: Toggle minimal UI or date on tap
              },
            ),
            if (!isUser) ...[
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
