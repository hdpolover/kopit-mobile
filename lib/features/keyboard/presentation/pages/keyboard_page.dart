import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/di/injection.dart';
import '../../../../features/clipboard/presentation/bloc/clipboard_bloc.dart';
import '../../../../features/clipboard/presentation/bloc/clipboard_event.dart';
import '../../../../features/clipboard/presentation/bloc/clipboard_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class KeyboardPage extends StatelessWidget {
  const KeyboardPage({super.key});
  
  static const platform = MethodChannel('com.hendracodes.kopit/keyboard');

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ClipboardBloc>()..add(const ClipboardEvent.loadClips()),
      child: Scaffold( // Material for theme, but lightweight
        backgroundColor: const Color(0xFF2B2B2B), // Dark keyboard background
        body: Column(
          children: [
            // Header / Toolbar
            Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                color: Color(0xFF1E1E1E),
                border: Border(bottom: BorderSide(color: Colors.black45)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  const Icon(Icons.history, size: 18, color: Colors.blueAccent),
                  const SizedBox(width: 8),
                  const Text(
                    'Clipboard History',
                    style: TextStyle(
                      color: Colors.white70, 
                      fontSize: 13,
                      fontWeight: FontWeight.w500
                    )
                  ),
                  const Spacer(),
                  // Add a "Switch Keyboard" button if possible, but for now simple
                ],
              ),
            ),
            // Clip List
            Expanded(
              child: BlocBuilder<ClipboardBloc, ClipboardState>(
                builder: (context, state) {
                   if (state.isLoading && state.clips.isEmpty) {
                     return const Center(child: SizedBox(
                       width: 20, height: 20, 
                       child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blueAccent)
                     ));
                   }
                   
                   if (state.clips.isEmpty) {
                     return const Center(child: Text(
                       'No clips found', 
                       style: TextStyle(color: Colors.white38, fontSize: 12)
                     ));
                   }
                   
                   return ListView.builder(
                     itemCount: state.clips.length,
                     padding: EdgeInsets.zero,
                     itemBuilder: (context, index) {
                       final clip = state.clips[index];
                       return Material(
                         color: Colors.transparent,
                         child: InkWell(
                           onTap: () {
                             // Send text back to Native Android to insert
                             platform.invokeMethod('commitText', {'text': clip.content});
                           },
                           child: Container(
                             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                             decoration: const BoxDecoration(
                               border: Border(bottom: BorderSide(color: Colors.white10)),
                             ),
                             child: Row(
                               children: [
                                 Expanded(
                                   child: Text(
                                     clip.content,
                                     maxLines: 2,
                                     overflow: TextOverflow.ellipsis,
                                     style: const TextStyle(color: Colors.white, fontSize: 14),
                                   ),
                                 ),
                                 if (clip.isPinned)
                                   const Padding(
                                     padding: EdgeInsets.only(left: 8),
                                     child: Icon(Icons.push_pin, size: 14, color: Colors.orangeAccent),
                                   )
                               ],
                             ),
                           ),
                         ),
                       );
                     },
                   );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
