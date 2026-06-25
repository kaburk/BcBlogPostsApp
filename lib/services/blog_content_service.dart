import 'package:bc_blog_posts_app/models/blog_content_option.dart';
import 'package:bc_blog_posts_app/services/basercms_api_client.dart';

class BlogContentService {
  final BaserCmsApiClient _apiClient = BaserCmsApiClient();

  Future<List<BlogContentOption>> fetchBlogContents() async {
    final data = await _apiClient.getAdmin(
      '/bc-blog/blog_contents',
      query: const {
        'order': 'id',
        'direction': 'asc',
      },
    );

    final rawList = (data['blogContents'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    final options = <BlogContentOption>[];
    for (final item in rawList) {
      final option = await _map(item);
      if (option.id > 0) {
        options.add(option);
      }
    }
    return options;
  }

  Future<BlogContentOption> _map(Map<String, dynamic> item) async {
    final normalized = _normalize(item);
    final id = _firstInt(
          normalized,
          const [
            ['id'],
            ['blog_content_id'],
          ],
        ) ??
        0;
    var resolved = _buildLabel(item);
    if (resolved != null) {
      return BlogContentOption(id: id, label: resolved);
    }

    final detailed = await _fetchBlogContentDetail(id);
    resolved = _buildLabel(detailed);
    final label = resolved ?? 'ブログ$id';

    return BlogContentOption(id: id, label: label);
  }

  Future<Map<String, dynamic>> _fetchBlogContentDetail(int id) async {
    try {
      final data = await _apiClient.getAdmin('/bc-blog/blog_contents/$id');
      if (data['blogContent'] is Map<String, dynamic>) {
        return data['blogContent'] as Map<String, dynamic>;
      }
      return data;
    } catch (_) {
      return const <String, dynamic>{};
    }
  }

  String? _buildLabel(Map<String, dynamic> source) {
    final normalized = _normalize(source);
    final siteName = _firstText(
      normalized,
      const [
        ['content', 'site', 'display_name'],
        ['content', 'site', 'title'],
        ['content', 'site', 'name'],
        ['site', 'display_name'],
        ['site', 'title'],
        ['site', 'name'],
      ],
    );

    final blogName = _firstText(
      normalized,
      const [
        ['content', 'title'],
        ['title'],
        ['name'],
      ],
    );

    if (siteName != null && blogName != null) {
      return '$siteName / $blogName';
    }
    return blogName ?? siteName;
  }

  Map<String, dynamic> _normalize(Map<String, dynamic> source) {
    if (source['blogContent'] is Map<String, dynamic>) {
      return source['blogContent'] as Map<String, dynamic>;
    }
    return source;
  }

  String? _firstText(Map<String, dynamic> source, List<List<String>> paths) {
    for (final path in paths) {
      final value = _readPath(source, path);
      final text = _compact(value);
      if (text != null) {
        return text;
      }
    }
    return null;
  }

  int? _firstInt(Map<String, dynamic> source, List<List<String>> paths) {
    for (final path in paths) {
      final value = _readPath(source, path);
      if (value is num) {
        return value.toInt();
      }
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }

  dynamic _readPath(Map<String, dynamic> source, List<String> path) {
    dynamic current = source;
    for (final key in path) {
      if (current is Map<String, dynamic> && current[key] != null) {
        current = current[key];
      } else {
        return null;
      }
    }
    return current;
  }

  String? _compact(dynamic value) {
    if (value == null) {
      return null;
    }
    final normalized = value.toString().replaceAll(RegExp(r'<[^>]*>'), '').trim();
    if (normalized.isEmpty) {
      return null;
    }
    return normalized;
  }
}
