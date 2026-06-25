import 'package:bc_blog_posts_app/models/blog_content_option.dart';
import 'package:bc_blog_posts_app/providers/auth_provider.dart';
import 'package:bc_blog_posts_app/services/blog_content_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final blogContentServiceProvider =
    Provider<BlogContentService>((ref) => BlogContentService());

final blogContentListProvider = FutureProvider<List<BlogContentOption>>((ref) async {
  final authState = ref.watch(authStateProvider);
  final isLoggedIn = authState.valueOrNull != null;
  if (!isLoggedIn) {
    return const [];
  }

  final service = ref.read(blogContentServiceProvider);
  return service.fetchBlogContents();
});
