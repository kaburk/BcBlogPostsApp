import 'package:bc_blog_posts_app/models/attached_image.dart';
import 'package:bc_blog_posts_app/models/post_status.dart';

class Post {
  const Post({
    required this.id,
    required this.blogContentId,
    required this.title,
    required this.content,
    required this.status,
    required this.updatedAt,
    this.images = const [],
  });

  final String id;
  final int blogContentId;
  final String title;
  final String content;
  final PostStatus status;
  final DateTime updatedAt;
  final List<AttachedImage> images;

  Post copyWith({
    String? id,
    int? blogContentId,
    String? title,
    String? content,
    PostStatus? status,
    DateTime? updatedAt,
    List<AttachedImage>? images,
  }) {
    return Post(
      id: id ?? this.id,
      blogContentId: blogContentId ?? this.blogContentId,
      title: title ?? this.title,
      content: content ?? this.content,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
      images: images ?? this.images,
    );
  }
}
