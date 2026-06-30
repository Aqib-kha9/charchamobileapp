import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

/// Custom exception thrown by [ApiService] when a backend request fails.
///
/// Carries the HTTP status code and a human-readable [message] so the UI can
/// surface meaningful errors to the user.
class ApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, dynamic>? body;

  ApiException({
    this.statusCode,
    required this.message,
    this.body,
  });

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// The single HTTP gateway between the Flutter frontend and the CHARCHA
/// backend.
///
/// Responsibilities:
///   * Builds absolute URLs from [AppConfig.apiBaseUrl].
///   * Attaches the JWT `Authorization: Bearer <token>` header on every
///     request when a token is present (stored in SharedPreferences).
///   * Parses the standard `{ success, message, data }` envelope returned by
///     the backend's [sendSuccess] helper.
///   * Throws [ApiException] on non-2xx responses or network failures so
///     callers can `try/catch` cleanly.
///
/// Token lifecycle is managed here so that [AuthService] can call
/// [setToken] / [clearToken] after login / logout and every other service
/// automatically benefits.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const _kTokenKey = 'charcha_token';

  String? _token;
  String? get token => _token;

  /// Loads the persisted JWT token (if any) from SharedPreferences.
  /// Called once at app startup by [AuthService.init].
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_kTokenKey);
    } catch (e) {
      if (kDebugMode) debugPrint('ApiService.init error: $e');
    }
  }

  /// Persists a new JWT token (called after login/register).
  Future<void> setToken(String token) async {
    _token = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTokenKey, token);
    } catch (e) {
      if (kDebugMode) debugPrint('ApiService.setToken error: $e');
    }
  }

  /// Clears the JWT token (called on logout).
  Future<void> clearToken() async {
    _token = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kTokenKey);
    } catch (e) {
      if (kDebugMode) debugPrint('ApiService.clearToken error: $e');
    }
  }

  // =====================
  // Core request helpers
  // =====================

  Map<String, String> _headers({Map<String, String>? extra}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
      ...?extra,
    };
    return h;
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final url = Uri.parse('$base$cleanPath');
    if (query == null || query.isEmpty) return url;
    return url.replace(queryParameters: query.map((k, v) => MapEntry(k, '$v')));
  }

  /// Decodes the backend envelope `{ success, message, data }` and returns
  /// the `data` payload. Throws [ApiException] on failure.
  dynamic _decode(http.Response response) {
    Map<String, dynamic>? body;
    try {
      body = json.decode(response.body) as Map<String, dynamic>?;
    } catch (_) {
      body = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body != null && body.containsKey('data')) {
        return body['data'];
      }
      return body;
    }

    // Non-2xx — build a meaningful error message.
    final message = (body?['message'] as String?) ??
        body?['error']?.toString() ??
        'Request failed (${response.statusCode})';
    throw ApiException(
      statusCode: response.statusCode,
      message: message,
      body: body,
    );
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await http.get(_uri(path, query), headers: _headers());
      return _decode(response);
    } on http.ClientException catch (e) {
      throw ApiException(message: 'Network error: ${e.message}');
    } on SocketException catch (e) {
      throw ApiException(message: 'Cannot reach server: ${e.message}');
    }
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await http.post(
        _uri(path),
        headers: _headers(),
        body: body != null ? json.encode(body) : null,
      );
      return _decode(response);
    } on http.ClientException catch (e) {
      throw ApiException(message: 'Network error: ${e.message}');
    } on SocketException catch (e) {
      throw ApiException(message: 'Cannot reach server: ${e.message}');
    }
  }

  Future<dynamic> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await http.put(
        _uri(path),
        headers: _headers(),
        body: body != null ? json.encode(body) : null,
      );
      return _decode(response);
    } on http.ClientException catch (e) {
      throw ApiException(message: 'Network error: ${e.message}');
    } on SocketException catch (e) {
      throw ApiException(message: 'Cannot reach server: ${e.message}');
    }
  }

  Future<dynamic> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await http.patch(
        _uri(path),
        headers: _headers(),
        body: body != null ? json.encode(body) : null,
      );
      return _decode(response);
    } on http.ClientException catch (e) {
      throw ApiException(message: 'Network error: ${e.message}');
    } on SocketException catch (e) {
      throw ApiException(message: 'Cannot reach server: ${e.message}');
    }
  }

  /// Sends a multipart/form-data request with a single file field plus
  /// optional text fields. Used for issue creation (image upload) and
  /// resolution evidence upload.
  ///
  /// [fileField] is the form-field name the backend expects
  /// (e.g. `'image'` or `'resolutionImage'`).
  Future<dynamic> multipart(
    String path, {
    required File file,
    required String fileField,
    String? mimeType,
    Map<String, String>? fields,
    String method = 'POST',
  }) async {
    try {
      final request = http.MultipartRequest(method, _uri(path));
      request.headers.addAll({
        'Accept': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      });

      // Determine content-type split.
      final mime = mimeType?.split('/');
      request.files.add(
        await http.MultipartFile.fromPath(
          fileField,
          file.path,
          contentType: mime != null && mime.length == 2
              ? MediaType(mime[0], mime[1])
              : null,
        ),
      );

      if (fields != null) {
        request.fields.addAll(fields);
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return _decode(response);
    } on http.ClientException catch (e) {
      throw ApiException(message: 'Network error: ${e.message}');
    } on SocketException catch (e) {
      throw ApiException(message: 'Cannot reach server: ${e.message}');
    }
  }
}
