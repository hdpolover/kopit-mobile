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

          return RefreshIndicator(
            onRefresh: () async {
              context.read<ClipboardBloc>().add(const LoadClipboardItems());
            },
            edgeOffset: topPadding + toolbarHeight,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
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
                if (state is ClipboardLoaded && !state.isSearchResult) ...[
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
