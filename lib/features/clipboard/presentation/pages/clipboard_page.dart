import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/share_intent_handler.dart';
import '../../../../core/utils/clipboard_watcher_service.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_loader.dart';
import '../bloc/clipboard_bloc.dart';
import '../bloc/clipboard_event.dart';
import '../bloc/clipboard_state.dart';
import '../../../keyboard/presentation/widgets/keyboard_setup_banner.dart';
import '../widgets/clipboard_drawer.dart';
import '../widgets/clipboard_empty_view.dart';
import '../widgets/clipboard_filter_chips.dart';
import '../widgets/clipboard_list.dart';
import '../widgets/clipboard_search_field.dart';
import '../widgets/clipboard_sort_menu.dart';

class ClipboardPage extends StatelessWidget {
  const ClipboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => getIt<ClipboardBloc>()..add(LoadClipboardItems()),
      child: const ClipboardView(),
    );
  }
}

class ClipboardView extends StatefulWidget {
  const ClipboardView({super.key});

  @override
  State<ClipboardView> createState() => _ClipboardViewState();
}

class _ClipboardViewState extends State<ClipboardView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    getIt<ShareIntentHandler>().initialize(context);
    getIt<ClipboardWatcherService>().initialize(context);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    getIt<ShareIntentHandler>().dispose();
    getIt<ClipboardWatcherService>().dispose();
    super.dispose();
  }

  void _confirmBulkDelete(BuildContext context, int count) {
    final bloc = context.read<ClipboardBloc>();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete $count clip${count == 1 ? '' : 's'}?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              bloc.add(const DeleteSelectedItems());
              Navigator.pop(dialogContext);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const ClipboardDrawer(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/chat');
        },
        child: const Icon(Icons.auto_awesome),
      ),
      body: BlocBuilder<ClipboardBloc, ClipboardState>(
        builder: (context, state) {
          final double topPadding = MediaQuery.of(context).padding.top;
          const double toolbarHeight = 64;
          final bool selectionMode =
              state is ClipboardLoaded && state.isSelectionMode;
          final int selectedCount =
              state is ClipboardLoaded ? state.selectedIds.length : 0;

          return RefreshIndicator(
            onRefresh: () async {
              context.read<ClipboardBloc>().add(const LoadClipboardItems());
            },
            edgeOffset: topPadding + toolbarHeight,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (selectionMode)
                  SliverAppBar(
                    pinned: true,
                    toolbarHeight: toolbarHeight,
                    leading: IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Cancel',
                      onPressed: () => context
                          .read<ClipboardBloc>()
                          .add(const ToggleSelectionMode()),
                    ),
                    title: Text('$selectedCount selected'),
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Delete selected',
                        onPressed: selectedCount == 0
                            ? null
                            : () => _confirmBulkDelete(context, selectedCount),
                      ),
                      const SizedBox(width: 8),
                    ],
                  )
                else
                  SliverAppBar(
                    pinned: true,
                    floating: false,
                    snap: false,
                    toolbarHeight: toolbarHeight, // Increase height for M3 style comfort
                    title: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 2), // Visual adjustment
                            child: ClipboardSearchField(
                              key: const ValueKey('search_field'),
                              controller: _searchController,
                            ),
                          ),
                        ),
                         const SizedBox(width: 8),
                      ],
                    ),
                    actions: [
                       const ClipboardSortMenu(),
                       const SizedBox(width: 8), // Right padding for actions
                    ],
                  ),
                if (state is ClipboardLoaded &&
                    !state.isSearchResult &&
                    !state.isSelectionMode) ...[
                  const SliverToBoxAdapter(child: KeyboardSetupBanner()),
                  SliverToBoxAdapter(
                    child: ClipboardFilterChips(
                      availableTypes: state.availableTypes,
                      currentFilter: state.currentFilter,
                    ),
                  ),
                ],
                switch (state) {
                  ClipboardLoading() =>
                    const SliverFillRemaining(child: Center(child: AppLoader())),
                  ClipboardLoaded() when state.items.isEmpty =>
                    SliverFillRemaining(
                      child: ClipboardEmptyView(isSearchResult: state.isSearchResult),
                    ),
                  ClipboardLoaded() => ClipboardList(
                      items: state.items,
                      hasMore: state.hasMore,
                      isLoadingMore: state.isLoadingMore,
                      isSelectionMode: state.isSelectionMode,
                      selectedIds: state.selectedIds,
                    ),
                  ClipboardError() => SliverFillRemaining(
                      child: Center(
                        child: AppErrorView(
                          message: state.message,
                          onRetry: () => context
                              .read<ClipboardBloc>()
                              .add(const LoadClipboardItems()),
                        ),
                      ),
                    ),
                },
              ],
            ),
          );
        },
      ),
    );
  }
}
