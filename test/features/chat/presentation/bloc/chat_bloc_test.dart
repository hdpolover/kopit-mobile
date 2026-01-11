import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:kopit/features/chat/domain/repositories/chat_repository.dart';
import 'package:kopit/features/clipboard/domain/repositories/clipboard_repository.dart';
import 'package:kopit/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:kopit/features/chat/presentation/bloc/chat_event.dart';
import 'package:kopit/features/chat/presentation/bloc/chat_state.dart';
import 'package:kopit/features/chat/domain/entities/chat_message.dart';

import 'chat_bloc_test.mocks.dart';

@GenerateMocks([ChatRepository, ClipboardRepository])
void main() {
  late MockChatRepository mockChatRepository;
  late MockClipboardRepository mockClipboardRepository;
  late ChatBloc chatBloc;

  setUp(() {
    mockChatRepository = MockChatRepository();
    mockClipboardRepository = MockClipboardRepository();
    chatBloc = ChatBloc(mockChatRepository, mockClipboardRepository);
  });

  tearDown(() {
    chatBloc.close();
  });

  group('ChatBloc', () {
    test('initial state is ChatInitial', () {
      expect(chatBloc.state, isA<ChatInitial>());
    });

    blocTest<ChatBloc, ChatState>(
      'LoadChatHistory calls startNewSession, ensureWelcomeMessage and emits ChatLoaded',
      build: () {
        when(mockChatRepository.startNewSession()).thenAnswer((_) async {});
        when(mockChatRepository.ensureWelcomeMessage()).thenAnswer((_) async {});
        when(mockChatRepository.getChatHistory()).thenAnswer((_) => Stream.value([
              ChatMessage(
                id: 1,
                content: 'Welcome',
                role: ChatRole.ai,
                timestamp: DateTime.fromMicrosecondsSinceEpoch(0),
              )
            ]));
        return chatBloc;
      },
      act: (bloc) => bloc.add(LoadChatHistory()),
      expect: () => [
        isA<ChatLoading>(),
        isA<ChatLoaded>(),
      ],
      verify: (_) {
        verify(mockChatRepository.startNewSession()).called(1);
        verify(mockChatRepository.ensureWelcomeMessage()).called(1);
        verify(mockChatRepository.getChatHistory()).called(1);
      },
    );

    blocTest<ChatBloc, ChatState>(
      'SendMessage calls repository and handles loading state',
      build: () {
        when(mockChatRepository.sendMessage(any)).thenAnswer((_) async {});
        // We need the bloc to be in ChatLoaded state first to send message
        // However, setting the seed state is hard with BlocTest if logic depends on stream subscription.
        // But _onSendMessage checks if (state is ChatLoaded). 
        // So we probably need to seed it.
        return chatBloc;
      },
      seed: () => const ChatLoaded(messages: [], isTyping: false),
      act: (bloc) => bloc.add(const SendMessage('hello')),
      expect: () => [
        const ChatLoaded(messages: [], isTyping: true),
        const ChatLoaded(messages: [], isTyping: false),
      ],
      verify: (_) {
        verify(mockChatRepository.sendMessage('hello')).called(1);
      },
    );
  });
}
