import 'package:flutter/material.dart';
import '../../../../core/extensions/context_extensions.dart';

class ClipboardEmptyView extends StatelessWidget {
  final bool isSearchResult;

  const ClipboardEmptyView({super.key, this.isSearchResult = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSearchResult ? Icons.search_off_rounded : Icons.content_paste_off_outlined,
            size: 48,
            color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          Text(
            isSearchResult ? 'No matches found' : 'No clips found',
            style: context.textTheme.bodyLarge?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isSearchResult ? 'Try adjusting your search query' : 'Your clipboard history will appear here',
            style: context.textTheme.bodySmall?.copyWith(
              color: context.colorScheme.onSurfaceVariant.withValues(
                alpha: 0.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
