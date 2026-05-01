import 'package:equatable/equatable.dart';

sealed class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object> get props => [];
}

class LoadSettings extends SettingsEvent {
  const LoadSettings();
}

class ToggleAiEnabled extends SettingsEvent {
  final bool isEnabled;

  const ToggleAiEnabled(this.isEnabled);

  @override
  List<Object> get props => [isEnabled];
}

class SetAutoDeleteDuration extends SettingsEvent {
  final int days;

  const SetAutoDeleteDuration(this.days);

  @override
  List<Object> get props => [days];
}

class ToggleClipboardWatcher extends SettingsEvent {
  final bool isEnabled;

  const ToggleClipboardWatcher(this.isEnabled);

  @override
  List<Object> get props => [isEnabled];
}
