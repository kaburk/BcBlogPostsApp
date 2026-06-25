import 'package:bc_blog_posts_app/providers/auth_provider.dart';
import 'package:bc_blog_posts_app/models/post_status.dart';
import 'package:bc_blog_posts_app/providers/post_provider.dart';
import 'package:bc_blog_posts_app/widgets/status_filter_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class PostListScreen extends ConsumerWidget {
  const PostListScreen({super.key});

  String _stripLegacyImageSummary(String content) {
    return content.replaceFirst(
      RegExp(r'(?:\n\n)?\[画像添付: \d+枚\]\s*$'),
      '',
    );
  }

  String _summarizeContent(String content) {
    final withoutLegacy = _stripLegacyImageSummary(content);
    final withoutHtml = withoutLegacy
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');

    final normalized = withoutHtml.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) {
      return '';
    }

    const maxLength = 120;
    if (normalized.length <= maxLength) {
      return normalized;
    }
    return '${normalized.substring(0, maxLength)}...';
  }

  Color _statusBackgroundColor(BuildContext context, PostStatus status) {
    final scheme = Theme.of(context).colorScheme;
    return switch (status) {
      PostStatus.draft => Colors.amber.withValues(alpha: 0.18),
      PostStatus.published => Colors.green.withValues(alpha: 0.18),
      PostStatus.scheduled => scheme.primary.withValues(alpha: 0.18),
    };
  }

  Color _statusTextColor(BuildContext context, PostStatus status) {
    return switch (status) {
      PostStatus.draft => Colors.amber.shade900,
      PostStatus.published => Colors.green.shade800,
      PostStatus.scheduled => Theme.of(context).colorScheme.primary,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(postListProvider);
    final selectedFilter = ref.watch(postFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('投稿一覧'),
        actions: [
          IconButton(
            tooltip: '設定',
            onPressed: () async {
              final result = await context.push('/settings');
              if (result == true) {
                ref.invalidate(postListProvider);
              }
            },
            icon: const Icon(Icons.settings),
          ),
          IconButton(
            tooltip: 'ログアウト',
            onPressed: () async {
              await ref.read(authStateProvider.notifier).logout();
              if (context.mounted) {
                context.go('/login');
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await context.push('/posts/new');
          if (result == true) {
            ref.invalidate(postListProvider);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('新規投稿'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusFilterChips(
              current: selectedFilter,
              onChanged: (next) {
                ref.read(postFilterProvider.notifier).state = next;
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: postsAsync.when(
                data: (posts) {
                  if (posts.isEmpty) {
                    return const Center(child: Text('投稿がありません'));
                  }

                  return ListView.separated(
                    itemCount: posts.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final post = posts[index];
                      final content = _summarizeContent(post.content);
                      return ListTile(
                        onTap: () async {
                          final result = await context.push('/posts/new', extra: post);
                          if (result == true) {
                            ref.invalidate(postListProvider);
                          }
                        },
                        title: Text(post.title),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (content.isNotEmpty)
                              Text(
                                content,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (post.images.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(top: content.isNotEmpty ? 4 : 0),
                                child: Text(
                                  '[画像添付: ${post.images.length}枚]',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                          ],
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _statusBackgroundColor(context, post.status),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                post.status.label,
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: _statusTextColor(context, post.status),
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                            Text(
                              '${post.updatedAt.month}/${post.updatedAt.day} ${post.updatedAt.hour}:${post.updatedAt.minute.toString().padLeft(2, '0')}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(child: Text('読み込み失敗: $error')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
