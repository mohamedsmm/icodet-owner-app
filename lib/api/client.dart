import 'dart:io' show HttpDate;

import 'package:dio/dio.dart';

import 'package:owner/core/config.dart';
import 'package:owner/api/api_error.dart';

/// Wraps Dio, adds the bearer token, keeps the server clock offset and turns
/// every failure into an [ApiError].
class ApiClient {
  ApiClient({String? baseUrl, Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: baseUrl ?? AppConfig.baseUrl,
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 20),
              headers: {'Accept': 'application/json'},
              // Never throw on non-2xx; we map them ourselves.
              validateStatus: (_) => true,
            ));

  final Dio _dio;

  /// Difference between the server clock and this device, in milliseconds.
  /// Used by the approval countdown.
  Duration serverOffset = Duration.zero;

  String? _token;

  void setToken(String? token) => _token = token;

  DateTime get serverNow => DateTime.now().add(serverOffset);

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) =>
      _send('GET', path, query: query, cancelToken: cancelToken);

  Future<Map<String, dynamic>> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
    CancelToken? cancelToken,
  }) =>
      _send('POST', path,
          body: body, query: query, extraHeaders: headers, cancelToken: cancelToken);

  /// A multipart upload. Dio writes the boundary into the content type, so this
  /// path leaves the JSON content type off.
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required FormData form,
    CancelToken? cancelToken,
  }) =>
      _send('POST', path, body: form, cancelToken: cancelToken);

  Future<Map<String, dynamic>> put(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) =>
      _send('PUT', path, body: body, query: query, cancelToken: cancelToken);

  Future<Map<String, dynamic>> delete(
    String path, {
    Object? body,
    CancelToken? cancelToken,
  }) =>
      _send('DELETE', path, body: body, cancelToken: cancelToken);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Map<String, String>? extraHeaders,
    CancelToken? cancelToken,
  }) async {
    Response<dynamic> response;
    try {
      response = await _dio.request<dynamic>(
        path,
        data: body,
        queryParameters: query,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          headers: {
            if (_token != null) 'Authorization': 'Bearer $_token',
            // A multipart body carries its own boundary in the content type.
            if (body is! FormData) 'Content-Type': 'application/json',
            ...?extraHeaders,
          },
        ),
      );
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw ApiError.timeout();
      }
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.unknown) {
        throw ApiError.network();
      }
      throw ApiError(message: e.message ?? 'request failed');
    }

    _readServerClock(response);

    final status = response.statusCode ?? 0;
    final payload = response.data;
    // Some POS endpoints answer with a bare array (`GET /pos/branches`); wrap it
    // so callers keep one return type.
    final map = payload is Map
        ? Map<String, dynamic>.from(payload)
        : payload is List
            ? <String, dynamic>{'data': payload}
            : <String, dynamic>{};

    if (status >= 200 && status < 300) return map;

    throw _mapError(status, map);
  }

  void _readServerClock(Response<dynamic> response) {
    final date = response.headers.value('date');
    if (date == null) return;
    final parsed = HttpDateParser.tryParse(date);
    if (parsed == null) return;
    serverOffset = parsed.difference(DateTime.now());
  }

  ApiError _mapError(int status, Map<String, dynamic> body) {
    final rawMessage = body['message'];
    var message = rawMessage is String ? rawMessage : '';
    String? code;
    Map<String, List<String>>? errors;

    final rawErrors = body['errors'];
    if (rawErrors is Map) {
      errors = <String, List<String>>{};
      rawErrors.forEach((key, value) {
        if (value is List) {
          errors![key.toString()] = value.map((e) => e.toString()).toList();
        }
      });
    }

    // Known machine codes arrive either as the message or inside data.code.
    const knownCodes = {
      'account_suspended',
      'plan_expired',
      'already_decided',
      'expired',
      'approval_not_required',
      'plan_device_limit',
      'biometric_required',
    };
    final data = body['data'];
    if (data is Map && data['code'] is String) {
      code = data['code'] as String;
    }
    if (code == null && knownCodes.contains(message)) code = message;
    if (code == null && errors != null) {
      for (final values in errors.values) {
        for (final v in values) {
          final bare = v.split('.').last;
          if (knownCodes.contains(bare)) code = bare;
        }
      }
    }

    // Localisation keys look like "applicationintegration::messages.x".
    if (message.contains('::')) {
      final tail = message.split('.').last;
      if (tail == 'invalid_credentials') message = 'invalid_credentials';
    }

    return ApiError(
      message: message,
      status: status,
      code: code,
      errors: errors,
    );
  }
}

class HttpDateParser {
  static DateTime? tryParse(String value) {
    try {
      return HttpDate.parse(value);
    } catch (_) {
      return DateTime.tryParse(value);
    }
  }
}
