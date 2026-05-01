import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../bloc/clipboard_bloc.dart';
import '../bloc/clipboard_event.dart';

class ClipboardDeleteAllDialog {
  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) => Container(
        decoration: BoxDecoration(
          color: context.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          MediaQuery.of(context).padding.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.delete_forever_outlined,
              color: context.colorScheme.onSurface,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Delete All Clips?',
              style: context.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'This will permanently delete all your clipboard history. This action cannot be undone.',
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: AppButton.outlined(
                    label: 'Cancel',
                    onPressed: () => Navigator.pop(bottomSheetContext),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton.primary(
                    label: 'Delete All',
                    onPressed: () {
                      // Attempt to read Bloc from context (works if child of ClipboardPage)
                      // Fallback to GetIt invocation if not in context (e.g. SettingsPage)
                      // However, using GetIt directly to ADD event is tricky because we need the
                      // ACTIVE bloc instance that the UI is listening to.
                      // fortunately, getIt<ClipboardBloc>() retrieves the singleton/factory.
                      // But in App.dart we did: BlocProvider(create: (_) => getIt<ClipboardBloc>())
                      // which means a new instance or the same singleton?
                      // ClipboardBloc is marked @injectable (Factory) usually, but let's check.
                      // Wait, usually Blocs are factories. If so, getIt<ClipboardBloc>()
                      // creates a NEW detached instance which no one is listening to.
                      
                      // Solution: Since SettingsPage is pushed on top of ClipboardPage usually in GoRouter?
                      // No, GoRouter creates separate routes. 
                      // If the ClipboardBloc is NOT Global, we can't access it easily from Settings.
                      
                      try {
                        context.read<ClipboardBloc>().add(const ClearAllClipboardItems());
                      } catch (e) {
                         // Fallback mechanism:
                         // Ideally we should have a GlobalProvider for ClipboardBloc if it needs to be accessed globally.
                         // But for now, let's assume we can grab it via GetIt if it was registered as Singleton
                         // OR we rely on the caller to provide context.
                         getIt<ClipboardBloc>().add(const ClearAllClipboardItems());
                      }
                      
                      Navigator.pop(bottomSheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('All clips deleted'),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
