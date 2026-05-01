import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../clipboard/domain/repositories/clipboard_repository.dart';
import '../../domain/repositories/chat_repository.dart';
import 'chat_event.dart';
import 'chat_state.dart';

@injectable
class ChatBloc extends Bloc<ChatEvent, ChatState> {
  final ChatRepository _chatRepository;
  final ClipboardRepository _clipboardRepository;

  ChatBloc(this._chatRepository, this._clipboardRepository) : super(const ChatInitial()) {
    on<LoadChatHistory>(_onLoadChatHistory);
    on<SendMessage>(_onSendMessage);
    on<ClearChatHistory>(_onClearChatHistory);
    on<CopyClipFromChat>(_onCopyClipFromChat);
  }

  Future<void> _onCopyClipFromChat(
    CopyClipFromChat event,
    Emitter<ChatState> emit,
  ) async {
    try {
      final item = await _clipboardRepository.getClipboardItem(event.clipId);
      if (item != null) {
        await Clipboard.setData(ClipboardData(text: item.content));
        // We could emit a "Copied" state here if we want to show a SnackBar
      }
    } catch (_) {}
  }

  Future<void> _onLoadChatHistory(
    LoadChatHistory event,
    Emitter<ChatState> emit,
  ) async {
    emit(const ChatLoading());
    // Start a new session every time the user enters the chat
    await _chatRepository.startNewSession();
    // Then ensure welcome message exists for this new session
    await _chatRepository.ensureWelcomeMessage();
    
    try {
      await emit.forEach(
        _chatRepository.getChatHistory(),
        onData: (messages) {
          final isTyping = state is ChatLoaded ? (state as ChatLoaded).isTyping : false;
          return ChatLoaded(messages: messages, isTyping: isTyping);
        },
        onError: (e, s) => ChatError(e.toString()),
      );
    } catch (e) {
      emit(ChatError(e.toString()));
    }
  }

  Future<void> _onSendMessage(
    SendMessage event,
    Emitter<ChatState> emit,
  ) async {
    final currentState = state;
    if (currentState is ChatLoaded) {
      // Optimistic update handled by repository stream usually, 
      // but 'isTyping' needs manual handling
      emit(currentState.copyWith(isTyping: true));
      
      try {
        await _chatRepository.sendMessage(event.message);
        // We don't need to manually emit new messages because the stream from LoadChatHistory 
        // will automatically emit the new state when DB updates.
        // We just need to turn off typing.
         emit(currentState.copyWith(isTyping: false));
      } catch (e) {
        emit(currentState.copyWith(isTyping: false));
        // Optionally emit side-effect error
      }
    }
  }

  Future<void> _onClearChatHistory(
    ClearChatHistory event,
    Emitter<ChatState> emit,
  ) async {
    try {
      await _chatRepository.clearHistory();
    } catch (e) {
      // 
    }
  }
}
