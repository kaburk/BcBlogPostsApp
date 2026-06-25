import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BaserCmsApiClient {
    Future<Map<String, dynamic>> postAdminMultipart(
      String path, {
      Map<String, String>? fields,
      String? fileField,
      Uint8List? fileBytes,
      String? fileName,
      bool requiresAuth = true,
    }) async {
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      final uris = await _buildCandidateUris(path: path, admin: true);
      return _requestWithFallback(
        uris: uris,
        method: 'POST',
        requestBody: {
          ...?fields,
          if (fileField != null && fileName != null) fileField: '<binary:$fileName>',
        },
        send: (uri) => _sendMultipartWithLocalTlsFallback(
          uri: uri,
          method: 'POST',
            headers: Map<String, String>.from(headers)..remove('Content-Type'),
          fields: fields,
          fileField: fileField,
          fileBytes: fileBytes,
          fileName: fileName,
        ),
      );
    }

    Future<Map<String, dynamic>> patchAdminMultipart(
      String path, {
      Map<String, String>? fields,
      String? fileField,
      Uint8List? fileBytes,
      String? fileName,
      bool requiresAuth = true,
    }) async {
      final headers = await _buildHeaders(requiresAuth: requiresAuth);
      final uris = await _buildCandidateUris(path: path, admin: true);
        final maskedRequestBody = <String, dynamic>{
          ...?fields,
          if (fileField != null && fileName != null) fileField: '<binary:$fileName>',
        };

        try {
          return await _requestWithFallback(
            uris: uris,
            method: 'PATCH',
            requestBody: maskedRequestBody,
            send: (uri) => _sendMultipartWithLocalTlsFallback(
              uri: uri,
              method: 'PATCH',
              headers: Map<String, String>.from(headers)..remove('Content-Type'),
              fields: fields,
              fileField: fileField,
              fileBytes: fileBytes,
              fileName: fileName,
            ),
          );
        } on ApiException catch (e) {
          if (!_shouldRetryMultipartPatchAsPost(e)) {
            rethrow;
          }

          final overrideFields = <String, String>{
            ...?fields,
            '_method': 'PATCH',
          };

          return _requestWithFallback(
            uris: uris,
            method: 'POST',
            requestBody: {
              ...maskedRequestBody,
              '_method': 'PATCH',
            },
            send: (uri) => _sendMultipartWithLocalTlsFallback(
              uri: uri,
              method: 'POST',
              headers: Map<String, String>.from(headers)
                ..remove('Content-Type')
                ..putIfAbsent('X-HTTP-Method-Override', () => 'PATCH'),
              fields: overrideFields,
              fileField: fileField,
              fileBytes: fileBytes,
              fileName: fileName,
            ),
          );
        }
    }

  static const settingsBaseUrlKey = 'settings_base_url';
  static const authTokenKey = 'auth_token';

  Future<Map<String, dynamic>> getAdmin(
    String path, {
    Map<String, String>? query,
    bool requiresAuth = true,
  }) async {
    final headers = await _buildHeaders(requiresAuth: requiresAuth);
    final uris = await _buildCandidateUris(path: path, query: query, admin: true);
    return _requestWithFallback(
      uris: uris,
      method: 'GET',
      send: (uri) => _sendWithLocalTlsFallback(
        uri: uri,
        send: (client, target) => client.get(target, headers: headers),
      ),
    );
  }

  Future<Map<String, dynamic>> postAdmin(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    final headers = await _buildHeaders(requiresAuth: requiresAuth);
    final uris = await _buildCandidateUris(path: path, admin: true);
    return _requestWithFallback(
      uris: uris,
      method: 'POST',
      requestBody: body,
      send: (uri) => _sendWithLocalTlsFallback(
        uri: uri,
        send: (client, target) => client.post(
          target,
          headers: headers,
          body: jsonEncode(body ?? <String, dynamic>{}),
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> patchAdmin(
    String path, {
    required Map<String, dynamic> body,
    bool requiresAuth = true,
  }) async {
    final headers = await _buildHeaders(requiresAuth: requiresAuth);
    final uris = await _buildCandidateUris(path: path, admin: true);
    return _requestWithFallback(
      uris: uris,
      method: 'PATCH',
      requestBody: body,
      send: (uri) => _sendWithLocalTlsFallback(
        uri: uri,
        send: (client, target) => client.patch(
          target,
          headers: headers,
          body: jsonEncode(body),
        ),
      ),
    );
  }

  Future<List<Uri>> _buildCandidateUris({
    required String path,
    required bool admin,
    Map<String, String>? query,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final rawBaseUrl = prefs.getString(settingsBaseUrlKey)?.trim() ?? '';
    if (rawBaseUrl.isEmpty) {
      throw const ApiException('設定画面で baserCMS API URL を設定してください');
    }

    final baseUri = Uri.parse(rawBaseUrl);
    final roots = _composeApiRoots(baseUri.path);
    final area = admin ? '/admin' : '';
    final suffix = path.startsWith('/') ? path : '/$path';

    return roots
        .map(
          (root) => baseUri.replace(
            path: '$root$area$suffix.json',
            queryParameters: query,
          ),
        )
        .toList(growable: false);
  }

  List<String> _composeApiRoots(String rawBasePath) {
    var basePath = rawBasePath.trim();

    if (basePath.endsWith('/')) {
      basePath = basePath.substring(0, basePath.length - 1);
    }

    if (basePath.endsWith('/api') || basePath.contains('/api/')) {
      return [basePath];
    }

    final roots = <String>[
      '$basePath/api',
      '$basePath/baser/api',
    ];

    return roots.toSet().toList(growable: false);
  }

  Future<Map<String, String>> _buildHeaders({required bool requiresAuth}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (!requiresAuth) {
      return headers;
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(authTokenKey);
    if (token == null || token.isEmpty) {
      throw const ApiException('アクセストークンが見つかりません。再ログインしてください');
    }

    headers['Authorization'] = token;
    return headers;
  }

  Future<Map<String, dynamic>> _requestWithFallback({
    required List<Uri> uris,
    required String method,
    Map<String, dynamic>? requestBody,
    required Future<http.Response> Function(Uri uri) send,
  }) async {
    ApiException? lastApiException;

    for (var i = 0; i < uris.length; i++) {
      final uri = uris[i];
      try {
        _debugRequest(method, uri, requestBody);
        final response = await send(uri);
        _debugResponse(method, uri, response);
        return _decode(response);
      } on ApiException catch (e) {
        lastApiException = e;
        final isLast = i == uris.length - 1;
        final shouldTryNext = !isLast && e.statusCode == 404;
        if (!shouldTryNext) {
          rethrow;
        }
      } on http.ClientException catch (e) {
        throw ApiException('接続エラー: ${e.message}');
      } on HandshakeException {
        throw const ApiException(
          'TLS証明書の検証に失敗しました。ローカル開発では自己署名証明書を信頼するか、設定URLを http に変更してください。',
        );
      } on FormatException {
        throw const ApiException('サーバー応答の形式が不正です。URLとAPI設定を確認してください');
      }
    }

    throw lastApiException ?? const ApiException('API通信に失敗しました');
  }

  void _debugRequest(String method, Uri uri, Map<String, dynamic>? body) {
    if (!kDebugMode) {
      return;
    }
    final bodyText = body == null ? '' : ' body=${jsonEncode(body)}';
    debugPrint('[API][$method] $uri$bodyText');
  }

  void _debugResponse(String method, Uri uri, http.Response response) {
    if (!kDebugMode) {
      return;
    }
    final snippet = response.body.length > 300
        ? '${response.body.substring(0, 300)}...'
        : response.body;
    debugPrint('[API][$method][${response.statusCode}] $uri resp=$snippet');
  }

  Map<String, dynamic> _decode(http.Response response) {
    final decoded = _tryDecodeJsonMap(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded == null) {
        throw ApiException(
          'サーバー応答の形式が不正です。URLとAPI設定を確認してください (status: ${response.statusCode})',
          statusCode: response.statusCode,
        );
      }
      return decoded;
    }

    final message = (decoded?['message'] as String?) ?? 'API通信に失敗しました';
    final details = _extractErrorDetails(decoded);
    final composedMessage = details == null || details.isEmpty
        ? message
        : '$message / $details';
    throw ApiException(
      '$composedMessage (status: ${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  String? _extractErrorDetails(Map<String, dynamic>? decoded) {
    if (decoded == null) {
      return null;
    }

    final errors = decoded['errors'];
    if (errors is List) {
      final texts = errors
          .map((value) => value?.toString().trim() ?? '')
          .where((value) => value.isNotEmpty)
          .toList(growable: false);
      if (texts.isNotEmpty) {
        return texts.join(' / ');
      }
    }

    if (errors is Map<String, dynamic>) {
      final texts = <String>[];
      errors.forEach((key, value) {
        if (value is List) {
          for (final item in value) {
            final text = item?.toString().trim() ?? '';
            if (text.isNotEmpty) {
              texts.add('$key: $text');
            }
          }
        } else {
          final text = value?.toString().trim() ?? '';
          if (text.isNotEmpty) {
            texts.add('$key: $text');
          }
        }
      });
      if (texts.isNotEmpty) {
        return texts.join(' / ');
      }
    }

    return null;
  }

  Map<String, dynamic>? _tryDecodeJsonMap(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  Future<http.Response> _sendWithLocalTlsFallback({
    required Uri uri,
    required Future<http.Response> Function(http.Client client, Uri target) send,
  }) async {
    final client = http.Client();
    try {
      return await send(client, uri);
    } on HandshakeException {
      if (!_canUseInsecureLocalTls(uri)) {
        rethrow;
      }

      final insecureHttpClient = HttpClient()
        ..badCertificateCallback = (cert, host, port) {
          final validHost = _isLocalHost(host);
          return validHost;
        };
      final insecureClient = IOClient(insecureHttpClient);
      try {
        return await send(insecureClient, uri);
      } finally {
        insecureClient.close();
      }
    } finally {
      client.close();
    }
  }

  Future<http.Response> _sendMultipartWithLocalTlsFallback({
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    Map<String, String>? fields,
    String? fileField,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final client = http.Client();
    try {
      return await _sendMultipart(
        client: client,
        uri: uri,
        method: method,
        headers: headers,
        fields: fields,
        fileField: fileField,
        fileBytes: fileBytes,
        fileName: fileName,
      );
    } on HandshakeException {
      if (!_canUseInsecureLocalTls(uri)) {
        rethrow;
      }

      final insecureHttpClient = HttpClient()
        ..badCertificateCallback = (cert, host, port) => _isLocalHost(host);
      final insecureClient = IOClient(insecureHttpClient);
      try {
        return await _sendMultipart(
          client: insecureClient,
          uri: uri,
          method: method,
          headers: headers,
          fields: fields,
          fileField: fileField,
          fileBytes: fileBytes,
          fileName: fileName,
        );
      } finally {
        insecureClient.close();
      }
    } finally {
      client.close();
    }
  }

  Future<http.Response> _sendMultipart({
    required http.Client client,
    required Uri uri,
    required String method,
    required Map<String, String> headers,
    Map<String, String>? fields,
    String? fileField,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final request = http.MultipartRequest(method, uri);
    request.headers.addAll(headers);
    if (fields != null) {
      request.fields.addAll(fields);
    }

    if (fileField != null && fileBytes != null && fileName != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: fileName,
        ),
      );
    }

    final streamed = await client.send(request);
    return http.Response.fromStream(streamed);
  }

  bool _canUseInsecureLocalTls(Uri uri) {
    return kDebugMode && uri.scheme == 'https' && _isLocalHost(uri.host);
  }

  bool _isLocalHost(String host) {
    final normalized = host.trim().toLowerCase();
    return normalized == 'localhost' ||
        normalized == '127.0.0.1' ||
        normalized == '10.0.2.2';
  }

  bool _shouldRetryMultipartPatchAsPost(ApiException error) {
    final status = error.statusCode;
    if (status == null || status < 400) {
      return false;
    }

    final message = error.message.toLowerCase();
    return message.contains('ブログコンテンツidが指定されていません') ||
        message.contains('blog_content_id') ||
        message.contains('データベース処理中にエラー');
  }
}

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
