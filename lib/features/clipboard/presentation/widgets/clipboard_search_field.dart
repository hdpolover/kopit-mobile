import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../bloc/clipboard_bloc.dart';
import '../bloc/clipboard_event.dart';

class ClipboardSearchField extends StatefulWidget {
  final TextEditingController controller;

  const ClipboardSearchField({super.key, required this.controller});

  @override
  State<ClipboardSearchField> createState() => _ClipboardSearchFieldState();
}

class _ClipboardSearchFieldState extends State<ClipboardSearchField> {
  late final ValueNotifier<bool> _showClear;

  @override
  void initState() {
    super.initState();
    _showClear = ValueNotifier(widget.controller.text.isNotEmpty);
    widget.controller.addListener(_updateClearState);
  }

  void _updateClearState() {
    _showClear.value = widget.controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateClearState);
    _showClear.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48, // Material 3 Standard Height
      child: TextField(
        controller: widget.controller,
        autofocus: false,
        style: context.textTheme.bodyLarge?.copyWith( // Larger text
          color: context.colorScheme.onSurface,
        ),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search your clips',
          hintStyle: context.textTheme.bodyLarge?.copyWith(
            color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
          filled: true,
          // Use Surface Container High for better contrast/elevation feel without shadow
          fillColor: context.colorScheme.surfaceContainerHighest, 
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24), // Stadium shape
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide(
              color: context.colorScheme.primary,
              width: 1.0,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20), // More padding
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 24, // Standard icon size
            color: context.colorScheme.onSurfaceVariant,
          ),
          suffixIcon: ValueListenableBuilder<bool>(
            valueListenable: _showClear,
            builder: (context, show, child) {
              if (!show) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.close, size: 20), // 'close' is more standard than 'cancel'
                color: context.colorScheme.onSurfaceVariant,
                splashRadius: 24,
                onPressed: () {
                  widget.controller.clear();
                  context.read<ClipboardBloc>().add(const SearchClipboardItems(''));
                },
              );
            },
          ),
        ),
        onChanged: (query) {
          context.read<ClipboardBloc>().add(SearchClipboardItems(query));
        },
      ),
    );
  }
}
