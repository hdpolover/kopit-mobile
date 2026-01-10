import 'package:equatable/equatable.dart';

import '../../domain/entities/chat_message.dart';

abstract class ChatState extends Equatable {
  const ChatState();

  @override
  List<Object> get props => [];
}

class ChatInitial extends ChatState {}

class ChatLoading extends ChatState {}

class ChatLoaded extends ChatState {
  final List<ChatMessage> messages;
  final bool isTyping; // UI indicator that AI is processing

  const ChatLoaded({this.messages = const [], this.isTyping = false});

  @override
  List<Object> get props => [messages, isTyping];
  
  ChatLoaded copyWith({
      List<ChatMessage>? messages,
      bool? isTyping,
  }) {
      return ChatLoaded(
          messages: messages ?? this.messages,
          isTyping: isTyping ?? this.isTyping,
      );
  }
}

class ChatError extends ChatState {
  final String message;

  const ChatError(this.message);

  @override
  List<Object> get props => [message];
}
