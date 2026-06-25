import 'dart:convert';

import 'package:bc_blog_posts_app/models/user_session.dart';
import 'package:bc_blog_posts_app/services/basercms_api_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const _tokenKey = 'auth_token';
  static const _refreshTokenKey = 'auth_refresh_token';
  static const _nameKey = 'auth_name';
  static const userIdKey = 'auth_user_id';

  final BaserCmsApiClient _apiClient = BaserCmsApiClient();

  Future<UserSession?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final name = prefs.getString(_nameKey);
    if (token == null || token.isEmpty || name == null || name.isEmpty) {
      return null;
    }
    return UserSession(userName: name, token: token);
  }

  Future<UserSession> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      throw const AuthException('メールアドレスとパスワードを入力してください');
    }

    Map<String, dynamic> data;
    try {
      data = await _apiClient.postAdmin(
        '/baser-core/users/login',
        requiresAuth: false,
        body: {
          'email': email.trim(),
          'password': password,
        },
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        throw const AuthException('メールアドレスまたはパスワードが正しくありません');
      }
      rethrow;
    }

    final accessToken = _findString(data, 'access_token');
    final refreshToken = _findString(data, 'refresh_token');

    if (accessToken == null || accessToken.isEmpty) {
      throw const AuthException('ログインに失敗しました。トークンを取得できません');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await prefs.setString(_refreshTokenKey, refreshToken);
    }
    await prefs.setString(_nameKey, email.split('@').first);

    final userId = await _resolveCurrentUserId(data, accessToken);
    if (userId != null && userId > 0) {
      await prefs.setInt(userIdKey, userId);
    }

    final session = UserSession(
      userName: email.split('@').first,
      token: accessToken,
    );

    return session;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_nameKey);
    await prefs.remove(userIdKey);
  }

  Future<int?> _resolveCurrentUserId(
    Map<String, dynamic> loginData,
    String accessToken,
  ) async {
    final fromLogin = _findInt(loginData, 'id');
    if (fromLogin != null && fromLogin > 0) {
      return fromLogin;
    }

    final fromJwt = _userIdFromJwt(accessToken);
    if (fromJwt != null && fromJwt > 0) {
      return fromJwt;
    }

    try {
      final data = await _apiClient.getAdmin('/baser-core/users/view');
      final fromView = _findInt(data, 'id');
      if (fromView != null && fromView > 0) {
        return fromView;
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  int? _userIdFromJwt(String token) {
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

  String? _findString(Map<String, dynamic> source, String key) {
    if (source[key] is String) {
      return source[key] as String;
    }

    for (final value in source.values) {
      if (value is Map<String, dynamic>) {
        final found = _findString(value, key);
        if (found != null) {
          return found;
        }
      }
    }

    return null;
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
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
