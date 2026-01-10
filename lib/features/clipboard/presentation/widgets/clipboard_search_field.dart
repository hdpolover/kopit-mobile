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
      height: 40,
      child: TextField(
        controller: widget.controller,
        autofocus: true,
        style: context.textTheme.bodyMedium?.copyWith(
          color: context.colorScheme.onSurface,
        ),
        textAlignVertical: TextAlignVertical.center,
        decoration: InputDecoration(
          isDense: true,
          hintText: 'Search clips...',
          hintStyle: context.textTheme.bodyMedium?.copyWith(
            color: context.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
          filled: true,
          fillColor: context.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(
              color: context.colorScheme.primary.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 20,
            color: context.colorScheme.onSurfaceVariant,
          ),
          suffixIcon: ValueListenableBuilder<bool>(
            valueListenable: _showClear,
            builder: (context, show, child) {
              if (!show) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.cancel, size: 18),
                color: context.colorScheme.onSurfaceVariant,
                splashRadius: 20,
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
