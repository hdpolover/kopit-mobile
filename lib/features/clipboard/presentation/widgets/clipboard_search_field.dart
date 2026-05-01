import 'dart:async';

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
  Timer? _debounce;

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
    _debounce?.cancel();
    widget.controller.removeListener(_updateClearState);
    _showClear.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        context.read<ClipboardBloc>().add(SearchClipboardItems(query));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: TextField(
        controller: widget.controller,
        autofocus: false,
        style: context.textTheme.bodyLarge?.copyWith(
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
          fillColor: context.colorScheme.surfaceContainerHighest,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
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
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 24,
            color: context.colorScheme.onSurfaceVariant,
          ),
          suffixIcon: ValueListenableBuilder<bool>(
            valueListenable: _showClear,
            builder: (context, show, child) {
              if (!show) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.close, size: 20),
                color: context.colorScheme.onSurfaceVariant,
                splashRadius: 24,
                onPressed: () {
                  widget.controller.clear();
                  _debounce?.cancel();
                  context
                      .read<ClipboardBloc>()
                      .add(const SearchClipboardItems(''));
                },
              );
            },
          ),
        ),
        onChanged: _onSearchChanged,
      ),
    );
  }
}
