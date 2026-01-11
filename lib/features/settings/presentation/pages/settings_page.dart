import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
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
              const Divider(),
              _buildSectionHeader(context, 'AI & Intelligence'),
              SwitchListTile(
                title: const Text('Enable AI Features'),
                subtitle: const Text(
                  'Allow Kopit to analyze and summarize your clips using Gemini AI',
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
            ],
          );
        },
      ),
    );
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
