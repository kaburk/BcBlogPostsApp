import 'dart:convert';

import 'package:bc_blog_posts_app/models/attached_image.dart';
import 'package:bc_blog_posts_app/models/post.dart';
import 'package:bc_blog_posts_app/models/post_status.dart';
import 'package:bc_blog_posts_app/services/auth_service.dart';
import 'package:bc_blog_posts_app/services/app_settings_service.dart';
import 'package:bc_blog_posts_app/services/basercms_api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PostService {
  static const _defaultBlogContentId = 1;

  final BaserCmsApiClient _apiClient = BaserCmsApiClient();
  final Map<String, List<AttachedImage>> _imageCache = {};

  Future<List<Post>> fetchPosts({PostStatus? filter}) async {
    final selectedBlogContentId = await _selectedBlogContentId();

    final query = <String, String>{
      'order': 'modified',
      'direction': 'desc',
      'blog_content_id': '$selectedBlogContentId',
      'status': 'all',
    };

    if (filter == PostStatus.published) {
      query['status'] = 'publish';
    }

    final data = await _apiClient.getAdmin('/bc-blog/blog_posts', query: query);
    final blogPosts = (data['blogPosts'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    return blogPosts.map(_mapPost).where((post) {
      if (filter == null || filter == PostStatus.published) {
        return true;
      }
      return post.status == filter;
    }).toList();
  }

  Future<void> createPost({
    required String title,
    required String content,
    required PostStatus status,
    List<AttachedImage> images = const [],
  }) async {
    final normalizedImages = _normalizeEyeCatchImages(images);
    final selectedBlogContentId = await _selectedBlogContentId();
    final userId = await _currentUserId();
    if (userId == null || userId <= 0) {
      throw const ApiException('ログインユーザーIDを取得できません。再ログインしてください');
    }

    final payload = <String, dynamic>{
      'blog_content_id': selectedBlogContentId,
      'user_id': userId,
      'posted': DateTime.now().toIso8601String(),
      'title': title.trim().isEmpty ? '(無題)' : title.trim(),
      'content': content.trim(),
      'detail': content.trim(),
      'status': _toApiStatus(status),
    };

    Map<String, dynamic> data;
    try {
      final localEyeCatch = _firstLocalImage(normalizedImages);
      if (localEyeCatch != null) {
        data = await _apiClient.postAdminMultipart(
          '/bc-blog/blog_posts',
          fields: _toMultipartFields(payload),
          fileField: 'eye_catch',
          fileBytes: localEyeCatch.bytes,
          fileName: _fileNameForUpload(localEyeCatch),
        );
      } else {
        final serverEyeCatch = _firstServerPath(normalizedImages);
        if (serverEyeCatch != null) {
          payload['eye_catch'] = serverEyeCatch;
        }
        data = await _apiClient.postAdmin('/bc-blog/blog_posts', body: payload);
      }
    } on ApiException catch (e) {
      throw ApiException(
        '${e.message} / blog_content_id=$selectedBlogContentId',
        statusCode: e.statusCode,
      );
    }
    final id = _extractBlogPostId(data);
    if (id != null) {
      _imageCache[id] = List<AttachedImage>.from(
        normalizedImages ?? const <AttachedImage>[],
      );
    }
  }

  Future<int> _selectedBlogContentId() async {
    final prefs = await SharedPreferences.getInstance();
    final selected = prefs.getInt(AppSettingsService.selectedBlogContentIdKey);
    if (selected == null || selected <= 0) {
      return _defaultBlogContentId;
    }
    return selected;
  }

  Future<int?> _currentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(AuthService.userIdKey);
    if (saved != null && saved > 0) {
      return saved;
    }

    final token = prefs.getString(BaserCmsApiClient.authTokenKey);
    final fromJwt = _userIdFromJwt(token);
    if (fromJwt != null && fromJwt > 0) {
      await prefs.setInt(AuthService.userIdKey, fromJwt);
      return fromJwt;
    }

    try {
      final data = await _apiClient.getAdmin('/baser-core/users/view');
      final resolved = _findInt(data, 'id');
      if (resolved != null && resolved > 0) {
        await prefs.setInt(AuthService.userIdKey, resolved);
        return resolved;
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  int? _userIdFromJwt(String? token) {
    if (token == null || token.isEmpty) {
      return null;
    }
    final parts = token.split('.');
    if (parts.length < 2) {
      return null;
    }

    try {
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final sub = decoded['sub'];
      if (sub is num) {
        return sub.toInt();
      }
      if (sub is String) {
        final direct = int.tryParse(sub);
        if (direct != null) {
          return direct;
        }
        final match = RegExp(r'(\d+)$').firstMatch(sub);
        if (match != null) {
          return int.tryParse(match.group(1)!);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  int? _findInt(Map<String, dynamic> source, String key) {
    final value = source[key];
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) {
        return parsed;
      }
    }

    for (final nested in source.values) {
      if (nested is Map<String, dynamic>) {
        final found = _findInt(nested, key);
        if (found != null) {
          return found;
        }
      }
    }

    return null;
  }

  Future<void> updatePost({
    required String id,
    required int blogContentId,
    required String title,
    required String content,
    required PostStatus status,
    List<AttachedImage>? images,
  }) async {
    final normalizedImages = _normalizeEyeCatchImages(images);
    final payload = <String, dynamic>{
      'blog_content_id': blogContentId,
      'title': title.trim().isEmpty ? '(無題)' : title.trim(),
      'content': content.trim(),
      'detail': content.trim(),
      'status': _toApiStatus(status),
    };

    final localEyeCatch = _firstLocalImage(normalizedImages);
    final serverEyeCatch = _firstServerPath(normalizedImages);
    if (localEyeCatch != null) {
      await _apiClient.patchAdminMultipart(
        '/bc-blog/blog_posts/$id',
        fields: _toMultipartFields(payload),
        fileField: 'eye_catch',
        fileBytes: localEyeCatch.bytes,
        fileName: _fileNameForUpload(localEyeCatch),
      );
    } else {
      payload['eye_catch'] = serverEyeCatch ?? '';
      await _apiClient.patchAdmin('/bc-blog/blog_posts/$id', body: payload);
    }

    if (normalizedImages != null) {
      _imageCache[id] = List<AttachedImage>.from(normalizedImages);
    }
  }

  Post _mapPost(Map<String, dynamic> item) {
    final id = '${item['id']}';
    final blogContentId = (item['blog_content_id'] as num?)?.toInt() ??
        _defaultBlogContentId;
    final title = (item['title'] as String?)?.trim();
    final content = ((item['detail'] as String?)?.trim().isNotEmpty ?? false)
        ? (item['detail'] as String).trim()
        : (item['content'] as String? ?? '').trim();
    final eyeCatch = (item['eye_catch'] as String?)?.trim();
    final apiImages = (eyeCatch != null && eyeCatch.isNotEmpty)
        ? <AttachedImage>[
            AttachedImage(
              id: 'server-$id',
              name: eyeCatch.split('/').last,
              originalBytes: 0,
              compressedBytes: 0,
              serverPath: eyeCatch,
            ),
          ]
        : const <AttachedImage>[];

    final status = _toPostStatus(item);
    final updatedAt = _parseDate(
          item['modified'] as String?,
        ) ??
        _parseDate(item['created'] as String?) ??
        _parseDate(item['posted'] as String?) ??
        DateTime.now();

    return Post(
      id: id,
      blogContentId: blogContentId,
      title: (title == null || title.isEmpty) ? '(無題)' : title,
      content: content,
      status: status,
      updatedAt: updatedAt,
      images: List<AttachedImage>.from(
        (_imageCache[id]?.isNotEmpty ?? false) ? _imageCache[id]! : apiImages,
      ),
    );
  }

  bool _toApiStatus(PostStatus status) {
    return status != PostStatus.draft;
  }

  PostStatus _toPostStatus(Map<String, dynamic> item) {
    final rawStatus = item['status'];
    final isPublished = rawStatus == true || rawStatus == 1;

    if (!isPublished) {
      return PostStatus.draft;
    }

    final publishBegin = _parseDate(item['publish_begin'] as String?);
    if (publishBegin != null && publishBegin.isAfter(DateTime.now())) {
      return PostStatus.scheduled;
    }

    return PostStatus.published;
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return DateTime.tryParse(value)?.toLocal();
  }

  String? _extractBlogPostId(Map<String, dynamic> data) {
    final blogPost = data['blogPost'];
    if (blogPost is Map<String, dynamic> && blogPost['id'] != null) {
      return '${blogPost['id']}';
    }
    return null;
  }

  Map<String, String> _toMultipartFields(Map<String, dynamic> payload) {
    final fields = <String, String>{};
    payload.forEach((key, value) {
      if (value == null) {
        return;
      }
      if (value is bool) {
        fields[key] = value ? '1' : '0';
      } else {
        fields[key] = value.toString();
      }
    });
    return fields;
  }

  AttachedImage? _firstLocalImage(List<AttachedImage>? images) {
    if (images == null) {
      return null;
    }
    for (final image in images) {
      if (image.bytes != null) {
        return image;
      }
    }
    return null;
  }

  String? _firstServerPath(List<AttachedImage>? images) {
    if (images == null) {
      return null;
    }
    for (final image in images) {
      final path = image.serverPath;
      if (path != null && path.isNotEmpty) {
        return path;
      }
    }
    return null;
  }

  String _fileNameForUpload(AttachedImage image) {
    final name = image.name.trim();
    if (name.isEmpty) {
      return '${image.id}.webp';
    }
    if (name.contains('.')) {
      return name;
    }
    return '$name.webp';
  }

  List<AttachedImage>? _normalizeEyeCatchImages(List<AttachedImage>? images) {
    if (images == null) {
      return null;
    }
    if (images.isEmpty) {
      return const <AttachedImage>[];
    }

    for (final image in images) {
      if (image.isLocal) {
        return <AttachedImage>[image];
      }
    }

    return <AttachedImage>[images.first];
  }
}
