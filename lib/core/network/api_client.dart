import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'api_config.dart';
import 'api_exception.dart';
import 'session_store.dart';

class ApiResponse {
  const ApiResponse({
    required this.data,
    required this.message,
    required this.statusCode,
  });

  final dynamic data;
  final String message;
  final int statusCode;
}

/// Centralized HTTP client for the Lunch Box Vizag Partner API.
/// Handles Bearer auth, response envelope parsing, and single auto-refresh on 401.
class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  final http.Client _http = http.Client();
  Future<bool>? _refreshInFlight;

  /// Invoked when a 401 cannot be recovered by token refresh.
  VoidCallback? onSessionExpired;

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final base = Uri.parse('${ApiConfig.baseUrl}$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return base;
    }
    return base.replace(queryParameters: queryParameters);
  }

  Map<String, String> _headers({required bool auth, bool jsonContent = true}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (jsonContent) 'Content-Type': 'application/json',
    };
    if (auth) {
      final token = SessionStore.instance.accessToken;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<ApiResponse> get(
    String path, {
    Map<String, String>? query,
    bool auth = true,
  }) {
    return _request(
      method: 'GET',
      path: path,
      query: query,
      auth: auth,
    );
  }

  Future<ApiResponse> post(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) {
    return _request(
      method: 'POST',
      path: path,
      body: body,
      auth: auth,
    );
  }

  Future<ApiResponse> put(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) {
    return _request(
      method: 'PUT',
      path: path,
      body: body,
      auth: auth,
    );
  }

  Future<ApiResponse> patch(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) {
    return _request(
      method: 'PATCH',
      path: path,
      body: body,
      auth: auth,
    );
  }

  Future<ApiResponse> delete(
    String path, {
    bool auth = true,
  }) {
    return _request(
      method: 'DELETE',
      path: path,
      auth: auth,
    );
  }

  Future<ApiResponse> uploadAvatar(File file) async {
    return _sendMultipartWithRetry(file: file, allowRefresh: true);
  }

  Future<ApiResponse> _sendMultipartWithRetry({
    required File file,
    required bool allowRefresh,
  }) async {
    await SessionStore.instance.load();
    try {
      final req = http.MultipartRequest('POST', _uri('/partner/profile/avatar'));
      req.headers.addAll(_headers(auth: true, jsonContent: false));

      final ext = file.path.split('.').last.toLowerCase();
      final mediaType = switch (ext) {
        'png' => MediaType('image', 'png'),
        'webp' => MediaType('image', 'webp'),
        _ => MediaType('image', 'jpeg'),
      };

      req.files.add(
        await http.MultipartFile.fromPath(
          'avatar',
          file.path,
          contentType: mediaType,
        ),
      );

      final streamed = await req.send().timeout(ApiConfig.timeout);
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 401 && allowRefresh) {
        final refreshed = await _tryRefreshToken();
        if (refreshed) {
          return await _sendMultipartWithRetry(file: file, allowRefresh: false);
        }
        await SessionStore.instance.clear();
        onSessionExpired?.call();
      }

      return _parseResponse(response);
    } on TimeoutException {
      throw const ApiException(
        'Upload timed out. Please check your connection and try again.',
        errorCode: ApiException.timeoutErrorCode,
      );
    } on SocketException {
      throw const ApiException(
        'No internet connection. Please check your network.',
        errorCode: ApiException.networkErrorCode,
      );
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Unable to upload photo right now. Please try again.',
      );
    }
  }

  Future<ApiResponse> _request({
    required String method,
    required String path,
    Map<String, String>? query,
    Map<String, dynamic>? body,
    required bool auth,
    bool allowRefresh = true,
  }) async {
    await SessionStore.instance.load();
    final uri = _uri(path, query);
    final headers = _headers(auth: auth);
    final encodedBody = body != null ? jsonEncode(body) : null;

    http.Response response;
    try {
      response = await switch (method) {
        'GET' => _http.get(uri, headers: headers).timeout(ApiConfig.timeout),
        'POST' => _http
            .post(uri, headers: headers, body: encodedBody)
            .timeout(ApiConfig.timeout),
        'PUT' => _http
            .put(uri, headers: headers, body: encodedBody)
            .timeout(ApiConfig.timeout),
        'PATCH' => _http
            .patch(uri, headers: headers, body: encodedBody)
            .timeout(ApiConfig.timeout),
        'DELETE' =>
          _http.delete(uri, headers: headers).timeout(ApiConfig.timeout),
        _ => throw const ApiException('Unsupported HTTP method'),
      };
    } on TimeoutException {
      throw const ApiException(
        'Request timed out. Please check your connection and try again.',
        errorCode: ApiException.timeoutErrorCode,
      );
    } on SocketException {
      throw const ApiException(
        'No internet connection. Please check your network.',
        errorCode: ApiException.networkErrorCode,
      );
    } on http.ClientException {
      throw const ApiException(
        'Unable to reach server. Please check your connection.',
        errorCode: ApiException.networkErrorCode,
      );
    }

    if (response.statusCode == 401 && auth && allowRefresh) {
      final refreshed = await _tryRefreshToken();
      if (refreshed) {
        return _request(
          method: method,
          path: path,
          query: query,
          body: body,
          auth: auth,
          allowRefresh: false,
        );
      }
      await SessionStore.instance.clear();
      onSessionExpired?.call();
    }

    return _parseResponse(response);
  }

  Future<bool> _tryRefreshToken() {
    if (_refreshInFlight != null) return _refreshInFlight!;
    _refreshInFlight = _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    return _refreshInFlight!;
  }

  Future<bool> _performRefresh() async {
    final refreshToken = SessionStore.instance.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final response = await _http
          .post(
            _uri('/partner/auth/refresh'),
            headers: _headers(auth: false),
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(ApiConfig.timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
        return false;
      }
      final data = decoded['data'];
      if (data is! Map<String, dynamic>) return false;
      final newAccess = data['accessToken']?.toString();
      final newRefresh = data['refreshToken']?.toString();
      if (newAccess == null ||
          newAccess.isEmpty ||
          newRefresh == null ||
          newRefresh.isEmpty) {
        return false;
      }
      await SessionStore.instance.updateTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  ApiResponse _parseResponse(http.Response response) {
    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      try {
        final raw = jsonDecode(response.body);
        if (raw is Map<String, dynamic>) {
          decoded = raw;
        }
      } catch (_) {}
    }

    final isHttpOk = response.statusCode >= 200 && response.statusCode < 300;
    final success = decoded?['success'] == true;

    if (isHttpOk && (decoded == null || success)) {
      return ApiResponse(
        data: decoded?['data'],
        message: decoded?['message']?.toString() ?? 'Operation successful',
        statusCode: response.statusCode,
      );
    }

    final message = decoded?['message']?.toString() ??
        (response.statusCode == 401
            ? 'Session expired. Please sign in again.'
            : 'Request failed (${response.statusCode}). Please try again.');
    final errorCode = decoded?['errorCode']?.toString();
    throw ApiException(
      message,
      errorCode: errorCode,
      statusCode: response.statusCode,
    );
  }
}
