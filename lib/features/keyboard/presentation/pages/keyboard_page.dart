import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../../../features/clipboard/presentation/bloc/clipboard_bloc.dart';
import '../../../../features/clipboard/presentation/bloc/clipboard_event.dart';
import '../../../../features/clipboard/presentation/bloc/clipboard_state.dart';

class KeyboardPage extends StatelessWidget {
  const KeyboardPage({super.key});
  
  static const platform = MethodChannel('com.hendracodes.kopit/keyboard');

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ClipboardBloc>()..add(LoadClipboardItems()),
      child: const KeyboardView(),
    );
  }
}

class KeyboardView extends StatefulWidget {
  const KeyboardView({super.key});

  @override
  State<KeyboardView> createState() => _KeyboardViewState();
}

class _KeyboardViewState extends State<KeyboardView> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    context.read<ClipboardBloc>().add(SearchClipboardItems(query));
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<ClipboardBloc>().add(SearchClipboardItems(''));
    setState(() {
      _isSearchVisible = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: const Color(0xFF2B2B2B),
        body: Column(
          children: [
            // Header
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF1E1E1E),
                border: Border(bottom: BorderSide(color: Colors.white10)),
              ),
              child: _isSearchVisible 
                ? Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          cursorColor: Colors.blueAccent,
                          decoration: const InputDecoration(
                            hintText: 'Search clips...',
                            hintStyle: TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          onChanged: _onSearchChanged,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18, color: Colors.white54),
                        onPressed: _clearSearch,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      const Icon(Icons.paste, size: 18, color: Colors.blueAccent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Clipboard History',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.search, size: 18, color: Colors.white54),
                        onPressed: () {
                          setState(() {
                            _isSearchVisible = true;
                          });
                        },
                      ),
                      IconButton(
                        tooltip: 'Switch keyboard',
                        icon: const Icon(Icons.keyboard_outlined, size: 18, color: Colors.white54),
                        onPressed: () {
                          KeyboardPage.platform.invokeMethod('switchKeyboard');
                        },
                      ),
                    ],
                  ),
            ),
            
            // List
            Expanded(
              child: BlocBuilder<ClipboardBloc, ClipboardState>(
                builder: (context, state) {
                   if (state is ClipboardLoading) {
                     return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                   }
                   
                   if (state is ClipboardError) {
                     return Center(child: Text('Error: ${state.message}', style: const TextStyle(color: Colors.red)));
                   }

                   if (state is ClipboardLoaded) {
                     if (state.items.isEmpty) {
                        return const Center(child: Text('No clips found', style: TextStyle(color: Colors.white38)));
                     }

                     return ListView.separated(
                       itemCount: state.items.length,
                       separatorBuilder: (c, i) => const Divider(height: 1, color: Colors.white10),
                       itemBuilder: (context, index) {
                         final clip = state.items[index];
                         final isSensitive = clip.isSensitive;
                         
                         return Material(
                           color: Colors.transparent,
                           child: InkWell(
                             onTap: () {
                               // If sensitive, maybe ask for confirmation or just commit (keyboard usually assumes auth user)
                               // Since it's a keyboard, tapping usually implies intent to paste.
                               KeyboardPage.platform.invokeMethod('commitText', {'text': clip.content});
                             },
                             child: Container(
                               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                               child: Row(
                                 children: [
                                   Expanded(
                                     child: Column(
                                       crossAxisAlignment: CrossAxisAlignment.start,
                                       children: [
                                         if (isSensitive)
                                            Row(
                                              children: [
                                                const Icon(Icons.lock, size: 10, color: Colors.redAccent),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '•••• •••• ••••',
                                                  style: TextStyle(
                                                    color: Colors.white.withValues(alpha: 0.5),
                                                    fontSize: 14,
                                                    letterSpacing: 2,
                                                    fontWeight: FontWeight.w900
                                                  ),
                                                ),
                                              ],
                                            )
                                         else
                                            Text(
                                              clip.content.replaceAll('\n', ' '),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(color: Colors.white, fontSize: 14),
                                            ),
                                            
                                         if (!isSensitive && clip.summary != null)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 2),
                                              child: Text(
                                                clip.summary!,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 10, fontStyle: FontStyle.italic),
                                              ),
                                            ),
                                       ],
                                     ),
                                   ),
                                   if (clip.isPinned)
                                     const Icon(Icons.push_pin, size: 12, color: Colors.orangeAccent)
                                 ],
                               ),
                             ),
                           ),
                         );
                       },
                     );
                   }
                   
                   return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
    );
  }
}
