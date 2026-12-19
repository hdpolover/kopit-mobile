import 'package:equatable/equatable.dart';

class SettingsState extends Equatable {
  final bool isAiEnabled;
  final int autoDeleteDays; // 0 means never
  final bool isClipboardWatcherEnabled;

  const SettingsState({
    this.isAiEnabled = false,
    this.autoDeleteDays = 30,
    this.isClipboardWatcherEnabled = true,
  });

  SettingsState copyWith({
    bool? isAiEnabled,
    int? autoDeleteDays,
    bool? isClipboardWatcherEnabled,
  }) {
    return SettingsState(
      isAiEnabled: isAiEnabled ?? this.isAiEnabled,
      autoDeleteDays: autoDeleteDays ?? this.autoDeleteDays,
      isClipboardWatcherEnabled: isClipboardWatcherEnabled ?? this.isClipboardWatcherEnabled,
    );
  }

  @override
  List<Object> get props => [isAiEnabled, autoDeleteDays, isClipboardWatcherEnabled];
}
