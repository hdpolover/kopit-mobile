import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/ime_setup_service.dart';

/// A one-time nudge on the clipboard list pointing users at the keyboard setup.
/// Hides itself once the keyboard is enabled or the user dismisses it.
class KeyboardSetupBanner extends StatefulWidget {
  const KeyboardSetupBanner({super.key});

  static const prefKey = 'keyboard_banner_dismissed';

  @override
  State<KeyboardSetupBanner> createState() => _KeyboardSetupBannerState();
}

class _KeyboardSetupBannerState extends State<KeyboardSetupBanner>
    with WidgetsBindingObserver {
  final ImeSetupService _service = getIt<ImeSetupService>();
  final SharedPreferences _prefs = getIt<SharedPreferences>();

  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _evaluate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _evaluate();
  }

  Future<void> _evaluate() async {
    if (_prefs.getBool(KeyboardSetupBanner.prefKey) ?? false) {
      if (_visible && mounted) setState(() => _visible = false);
      return;
    }
    final enabled = await _service.isImeEnabled();
    if (!mounted) return;
    setState(() => _visible = !enabled);
  }

  void _dismiss() {
    _prefs.setBool(KeyboardSetupBanner.prefKey, true);
    setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        color: context.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/keyboard-setup'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Icon(Icons.keyboard_alt_outlined,
                    color: context.colorScheme.onPrimaryContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Set up quick-paste keyboard',
                        style: context.textTheme.titleSmall?.copyWith(
                          color: context.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Paste saved clips into any app',
                        style: context.textTheme.bodySmall?.copyWith(
                          color: context.colorScheme.onPrimaryContainer
                              .withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  icon: Icon(Icons.close,
                      size: 18,
                      color: context.colorScheme.onPrimaryContainer),
                  onPressed: _dismiss,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
