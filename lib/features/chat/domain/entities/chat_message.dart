import 'package:equatable/equatable.dart';

enum ChatRole { user, ai }

class ChatMessage extends Equatable {
  final int id;
  final ChatRole role;
  final String content;
  final DateTime timestamp;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [id, role, content, timestamp];
}
