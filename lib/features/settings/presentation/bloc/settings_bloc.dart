import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/utils/clipboard_watcher_service.dart';
import 'settings_event.dart';
import 'settings_state.dart';

@injectable
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final SharedPreferences _prefs;
  final ClipboardWatcherService _watcherService;

  static const String _keyAiEnabled = 'settings_ai_enabled';
  static const String _keyAutoDelete = 'settings_auto_delete_days';
  static const String _keyWatcherEnabled = 'settings_clip_watcher_enabled';

  SettingsBloc(this._prefs, this._watcherService) : super(const SettingsState()) {
    on<LoadSettings>(_onLoadSettings);
    on<ToggleAiEnabled>(_onToggleAiEnabled);
    on<SetAutoDeleteDuration>(_onSetAutoDeleteDuration);
    on<ToggleClipboardWatcher>(_onToggleClipboardWatcher);
  }

  void _onLoadSettings(LoadSettings event, Emitter<SettingsState> emit) {
    emit(SettingsState(
      isAiEnabled: _prefs.getBool(_keyAiEnabled) ?? false,
      autoDeleteDays: _prefs.getInt(_keyAutoDelete) ?? 30,
      isClipboardWatcherEnabled: _prefs.getBool(_keyWatcherEnabled) ?? true,
    ));
  }

  void _onToggleAiEnabled(ToggleAiEnabled event, Emitter<SettingsState> emit) async {
    await _prefs.setBool(_keyAiEnabled, event.isEnabled);
    emit(state.copyWith(isAiEnabled: event.isEnabled));
  }

  void _onSetAutoDeleteDuration(SetAutoDeleteDuration event, Emitter<SettingsState> emit) async {
    await _prefs.setInt(_keyAutoDelete, event.days);
    emit(state.copyWith(autoDeleteDays: event.days));
  }

  void _onToggleClipboardWatcher(ToggleClipboardWatcher event, Emitter<SettingsState> emit) async {
    await _prefs.setBool(_keyWatcherEnabled, event.isEnabled);
    _watcherService.updateState(event.isEnabled);
    emit(state.copyWith(isClipboardWatcherEnabled: event.isEnabled));
  }
}
