import 'dart:convert';

import 'package:bc_blog_posts_app/models/post_status.dart';

class PostDraft {
  const PostDraft({
    required this.title,
    required this.content,
    required this.status,
    required this.savedAt,
  });

  final String title;
  final String content;
  final PostStatus status;
  final DateTime savedAt;

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'status': status.name,
      'savedAt': savedAt.toIso8601String(),
    };
  }

  String toJson() => jsonEncode(toMap());

  factory PostDraft.fromMap(Map<String, dynamic> map) {
    final statusName = map['status'] as String? ?? PostStatus.draft.name;
    final status = PostStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => PostStatus.draft,
    );

    return PostDraft(
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      status: status,
      savedAt: DateTime.tryParse(map['savedAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  factory PostDraft.fromJson(String source) {
    return PostDraft.fromMap(jsonDecode(source) as Map<String, dynamic>);
  }
}
