import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../clipboard/presentation/widgets/clipboard_delete_all_dialog.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // SettingsBloc is provided at the App level, so we just use the view
    return const SettingsView();
  }
}

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, state) {
          return ListView(
            children: [
              _buildSectionHeader(context, 'General'),
              SwitchListTile(
                title: const Text('Clipboard Watcher'),
                subtitle: const Text('Automatically save copied text to Kopit'),
                value: state.isClipboardWatcherEnabled,
                onChanged: (value) {
                  context
                      .read<SettingsBloc>()
                      .add(ToggleClipboardWatcher(value));
                },
              ),
              ListTile(
                title: const Text('Auto-delete old clips'),
                subtitle: Text(_getAutoDeleteLabel(state.autoDeleteDays)),
                trailing: DropdownButton<int>(
                  value: state.autoDeleteDays,
                  underline: const SizedBox(),
                  onChanged: (int? newValue) {
                    if (newValue != null) {
                      context
                          .read<SettingsBloc>()
                          .add(SetAutoDeleteDuration(newValue));
                    }
                  },
                  items: const [
                    DropdownMenuItem(value: 30, child: Text('30 Days')),
                    DropdownMenuItem(value: 90, child: Text('90 Days')),
                    DropdownMenuItem(value: 365, child: Text('1 Year')),
                    DropdownMenuItem(value: 0, child: Text('Never')),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_alt_outlined),
                title: const Text('Quick-paste keyboard'),
                subtitle: const Text(
                  'Paste saved clips into any app via the Kopit keyboard',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/keyboard-setup'),
              ),
              const Divider(),
              _buildSectionHeader(context, 'AI & Intelligence'),
              SwitchListTile(
                title: const Text('Enable AI Features'),
                subtitle: const Text(
                  'Allow Kopit to analyze and summarize your clips using Smart AI',
                ),
                value: state.isAiEnabled,
                onChanged: (value) {
                  context.read<SettingsBloc>().add(ToggleAiEnabled(value));
                },
              ),
              if (state.isAiEnabled)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Text(
                    'Note: Your data is processed securely. Disabling this will turn off auto-summarization and chat features.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              const Divider(),
              _buildSectionHeader(context, 'Data Management'),
              ListTile(
                leading: Icon(Icons.delete_forever, color: Theme.of(context).colorScheme.error),
                title: Text(
                  'Delete All Clips', 
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                subtitle: const Text('Permanently remove all clipboard history'),
                onTap: () {
                   // Ensure we have a context with ClipboardBloc. 
                   // Since SettingsPage usually pushed, it might NOT have access to ClipboardBloc 
                   // if it was provided lower down. BUT App.dart provides SettingsBloc globally.
                   // ClipboardBloc is typically provided at the ClipboardPage level.
                   // We need to verify where ClipboardBloc is provided.
                   // If it's not available here, we might need to rely on DI or pass a callback.
                   
                   // Assuming we might not have ClipboardBloc here, let's use GetIt to grab it temporarily or 
                   // fix the provider structure. 
                   // Actually, in `app.dart`, separate providers are used. 
                   // So `context.read<ClipboardBloc>()` might fail if SettingsPage is not child of ClipboardPage.
                   
                   // Best practice: The Dialog uses `context.read<ClipboardBloc>()`.
                   // We should simply fix the Dialog or ensure Bloc is available.
                   // For now, let's look at `app.dart` again.
                   _showDeleteDialog(context);
                },
              ),
            ],
          );
        },
      ),
    );
  }
  
  void _showDeleteDialog(BuildContext context) {
     ClipboardDeleteAllDialog.show(context);
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).primaryColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _getAutoDeleteLabel(int days) {
    if (days == 0) return 'Never';
    if (days == 365) return 'After 1 year';
    return 'After $days days';
  }
}
