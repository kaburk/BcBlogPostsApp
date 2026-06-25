import 'package:bc_blog_posts_app/models/post.dart';
import 'package:bc_blog_posts_app/models/post_status.dart';
import 'package:bc_blog_posts_app/services/post_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final postServiceProvider = Provider<PostService>((ref) => PostService());

final postFilterProvider = StateProvider<PostStatus?>((ref) => null);

final postListProvider = FutureProvider<List<Post>>((ref) {
  final service = ref.read(postServiceProvider);
  final filter = ref.watch(postFilterProvider);
  return service.fetchPosts(filter: filter);
});
