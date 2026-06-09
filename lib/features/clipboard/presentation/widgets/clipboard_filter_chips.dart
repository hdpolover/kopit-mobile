import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/enums/clip_type.dart';
import '../bloc/clipboard_bloc.dart';
import '../bloc/clipboard_event.dart';

/// Horizontal type-filter chips shown above the clipboard list. "All" clears
/// the filter; each other chip filters the list by a single stored clip type.
class ClipboardFilterChips extends StatelessWidget {
  final List<String> availableTypes;
  final String? currentFilter;

  const ClipboardFilterChips({
    super.key,
    required this.availableTypes,
    required this.currentFilter,
  });

  @override
  Widget build(BuildContext context) {
    // Nothing meaningful to filter by when every clip shares one type.
    if (availableTypes.length < 2) return const SizedBox.shrink();

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          _chip(context, label: 'All', type: null),
          for (final type in availableTypes)
            _chip(context, label: ClipType.fromString(type).name, type: type),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required String? type,
  }) {
    final selected = currentFilter == type;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) {
          if (selected && type != null) return; // tapping active chip is a no-op
          context.read<ClipboardBloc>().add(FilterClipboardItems(type));
        },
      ),
    );
  }
}
