import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Bridges the native `ime_setup` MethodChannel that powers the keyboard
/// onboarding flow: querying whether Kopit's keyboard is enabled/active and
/// opening the relevant system screens.
@lazySingleton
class ImeSetupService {
  static const MethodChannel channel =
      MethodChannel('com.hendracodes.kopit/ime_setup');

  const ImeSetupService();

  /// Whether the user has enabled Kopit's keyboard in system settings.
  Future<bool> isImeEnabled() => _boolCall('isImeEnabled');

  /// Whether Kopit's keyboard is the currently active input method.
  Future<bool> isImeSelected() => _boolCall('isImeSelected');

  /// Opens the system "on-screen keyboards" settings screen.
  Future<void> openImeSettings() => _voidCall('openImeSettings');

  /// Shows the system keyboard picker so the user can switch to Kopit.
  Future<void> showImePicker() => _voidCall('showImePicker');

  Future<bool> _boolCall(String method) async {
    try {
      return await channel.invokeMethod<bool>(method) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> _voidCall(String method) async {
    try {
      await channel.invokeMethod<void>(method);
    } on PlatformException {
      // Best-effort: surface nothing if the platform call fails.
    } on MissingPluginException {
      // No native handler (e.g. tests / non-Android): no-op.
    }
  }
}
