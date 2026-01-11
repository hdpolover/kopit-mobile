import 'package:equatable/equatable.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object> get props => [];
}

class LoadChatHistory extends ChatEvent {}

class SendMessage extends ChatEvent {
  final String message;

  const SendMessage(this.message);

  @override
  List<Object> get props => [message];
}

class CopyClipFromChat extends ChatEvent {
  final int clipId;

  const CopyClipFromChat(this.clipId);

  @override
  List<Object> get props => [clipId];
}

class ClearChatHistory extends ChatEvent {}
