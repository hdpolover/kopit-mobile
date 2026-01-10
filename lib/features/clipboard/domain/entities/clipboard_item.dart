import 'package:equatable/equatable.dart';

class ClipboardItem extends Equatable {
  final int id;
  final String content;
  final DateTime createdAt;
  final bool isPinned;
  final String? category;
  
  // New AI & Analytics Fields
  final String type; // 'text', 'url', 'email', 'phone', etc.
  final bool isSensitive;
  final String? summary;
  final int copyCount;

  const ClipboardItem({
    required this.id,
    required this.content,
    required this.createdAt,
    this.isPinned = false,
    this.category,
    this.type = 'text',
    this.isSensitive = false,
    this.summary,
    this.copyCount = 0,
  });

  @override
  List<Object?> get props => [
        id,
        content,
        createdAt,
        isPinned,
        category,
        type,
        isSensitive,
        summary,
        copyCount,
      ];
    
  ClipboardItem copyWith({
    int? id,
    String? content,
    DateTime? createdAt,
    bool? isPinned,
    String? category,
    String? type,
    bool? isSensitive,
    String? summary,
    int? copyCount,
  }) {
    return ClipboardItem(
      id: id ?? this.id,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      isPinned: isPinned ?? this.isPinned,
      category: category ?? this.category,
      type: type ?? this.type,
      isSensitive: isSensitive ?? this.isSensitive,
      summary: summary ?? this.summary,
      copyCount: copyCount ?? this.copyCount,
    );
  }
}
