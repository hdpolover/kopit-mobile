import 'package:flutter/material.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/ime_setup_service.dart';

/// Guided onboarding to enable and activate Kopit's quick-paste keyboard.
/// Enabling a keyboard can only happen in system settings, so this screen
/// links the user there and reflects live status when they return.
class KeyboardSetupPage extends StatefulWidget {
  const KeyboardSetupPage({super.key, this.service});

  /// Injectable for tests; falls back to the DI singleton in production.
  final ImeSetupService? service;

  @override
  State<KeyboardSetupPage> createState() => _KeyboardSetupPageState();
}

class _KeyboardSetupPageState extends State<KeyboardSetupPage>
    with WidgetsBindingObserver {
  late final ImeSetupService _service =
      widget.service ?? getIt<ImeSetupService>();

  bool _enabled = false;
  bool _selected = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check after the user returns from system settings / the picker.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final enabled = await _service.isImeEnabled();
    final selected = await _service.isImeSelected();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _selected = selected;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = _enabled && _selected;
    return Scaffold(
      appBar: AppBar(title: const Text('Quick-paste keyboard')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          _Header(done: done),
          const SizedBox(height: 28),
          _StepCard(
            index: 1,
            done: _enabled,
            loading: _loading,
            title: 'Enable the keyboard',
            description:
                'Turn on “Clipboard Manager Keyboard” in your on-screen '
                'keyboards list.',
            actionLabel: _enabled ? 'Enabled' : 'Open keyboard settings',
            onAction: _enabled ? null : _service.openImeSettings,
          ),
          const SizedBox(height: 12),
          _StepCard(
            index: 2,
            done: _selected,
            loading: _loading,
            enabled: _enabled,
            title: 'Switch to it',
            description:
                'Pick Kopit from the keyboard switcher whenever you want to '
                'paste a saved clip into any app.',
            actionLabel: _selected ? 'Active' : 'Choose keyboard',
            onAction:
                (!_enabled || _selected) ? null : _service.showImePicker,
          ),
          const SizedBox(height: 24),
          const _PrivacyNote(),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.done});
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: context.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(
            done ? Icons.check_circle : Icons.keyboard_alt_outlined,
            size: 38,
            color: context.colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          done ? 'You’re all set' : 'Paste clips anywhere',
          style: context.textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          done
              ? 'Kopit is ready. Open the keyboard switcher in any app to reach '
                  'your clipboard history.'
              : 'Android blocks apps from reading the clipboard in the '
                  'background. Kopit’s keyboard lets you paste any saved clip '
                  'into any app — two quick steps to turn it on.',
          style: context.textTheme.bodyMedium
              ?.copyWith(color: context.colorScheme.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.index,
    required this.done,
    required this.loading,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
    this.enabled = true,
  });

  final int index;
  final bool done;
  final bool loading;
  final bool enabled;
  final String title;
  final String description;
  final String actionLabel;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    final muted = !enabled && !done;
    return Opacity(
      opacity: muted ? 0.55 : 1,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: done
                ? context.colorScheme.primary
                : context.colorScheme.outlineVariant,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _StepBadge(index: index, done: done, loading: loading),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: context.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: context.textTheme.bodySmall
                    ?.copyWith(color: context.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  onPressed: onAction == null ? null : () => onAction!(),
                  child: Text(actionLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({
    required this.index,
    required this.done,
    required this.loading,
  });
  final int index;
  final bool done;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (done) {
      return Icon(Icons.check_circle, color: context.colorScheme.primary);
    }
    if (loading) {
      return const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    return CircleAvatar(
      radius: 12,
      backgroundColor: context.colorScheme.secondaryContainer,
      child: Text(
        '$index',
        style: context.textTheme.labelMedium?.copyWith(
          color: context.colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _PrivacyNote extends StatelessWidget {
  const _PrivacyNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.lock_outline,
            size: 16, color: context.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Your clips stay on this device. The keyboard reads only your saved '
            'history — it never logs what you type elsewhere.',
            style: context.textTheme.bodySmall
                ?.copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
