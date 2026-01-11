import 'dart:async';
import 'package:clipboard_watcher/clipboard_watcher.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/clipboard/presentation/bloc/clipboard_bloc.dart';
import '../../features/clipboard/presentation/bloc/clipboard_event.dart';

@singleton
class ClipboardWatcherService with ClipboardListener {
  final SharedPreferences _prefs;
  BuildContext? _context;
  String? _lastAppCopiedText;
  Timer? _debounceTimer;
  final Set<String> _recentAppCopies = {}; // Better duplicate tracking

  ClipboardWatcherService(this._prefs);

  void initialize(BuildContext context) {
    _context = context;
    if (_prefs.getBool('settings_clip_watcher_enabled') ?? true) {
      clipboardWatcher.addListener(this);
      clipboardWatcher.start();
    }
  }

  // Allow dynamic toggling
  void updateState(bool isEnabled) {
    if (isEnabled) {
      clipboardWatcher.addListener(this);
      clipboardWatcher.start();
    } else {
      clipboardWatcher.removeListener(this);
      clipboardWatcher.stop();
    }
  }

  void dispose() {
    _debounceTimer?.cancel();
    clipboardWatcher.removeListener(this);
    clipboardWatcher.stop();
    _context = null;
    _recentAppCopies.clear();
  }

  /// Copies text to the system clipboard and marks it as an app-generated copy
  Future<void> copyToClipboard(String text) async {
    _lastAppCopiedText = text;
    _recentAppCopies.add(text);
    
    // Clean up old copies after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      _recentAppCopies.remove(text);
    });
    
    await Clipboard.setData(ClipboardData(text: text));
  }

  @override
  void onClipboardChanged() async {
    // Debounce rapid changes
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _processClipboard();
    });
  }
  
  Future<void> _processClipboard() async {
    if (_context == null || !_context!.mounted) return;

    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();

    if (text == null || text.isEmpty) return;
    
    // Check if this was copied by the app
    if (text == _lastAppCopiedText || _recentAppCopies.contains(text)) {
      _lastAppCopiedText = null;
      return;
    }

    // Limit content size
    if (text.length > 10000) {
      if (_context!.mounted) {
        ScaffoldMessenger.of(_context!).showSnackBar(
          const SnackBar(
            content: Text('Content too large (max 10,000 characters)'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    if (_context!.mounted) {
      _context!.read<ClipboardBloc>().add(AddClipboardItem(text));
      
      ScaffoldMessenger.of(_context!).showSnackBar(
        const SnackBar(
          content: Text('New clip saved!'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }
}
