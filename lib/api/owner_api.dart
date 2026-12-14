import 'package:dio/dio.dart' show FormData;

import 'package:owner/api/models/session.dart';
import 'package:owner/core/config.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/mocks/mock_owner_api.dart';

class OwnerResult {
  const OwnerResult(this.data, {required this.mocked});

  final Map<String, dynamic> data;

  /// True when the payload came from the local mock, so the UI can say so.
  final bool mocked;
}

/// Single switch point between the real owner endpoints and the mock.
class OwnerApi {
  OwnerApi(this._client, this._session);

  final ApiClient _client;
  final Session? _session;

  bool get _useMock =>
      AppConfig.allowMockData &&
      (AppConfig.forceMockOwnerApi || (_session?.isDemo ?? false));

  Future<OwnerResult> get(
    String path, {
    Map<String, dynamic>? query,
    bool allowMock = true,
  }) async {
    if (_useMock) {
      if (!allowMock) {
        throw const ApiError(message: 'demo_read_only', code: 'demo_read_only');
      }
      return _mock(path, query);
    }
    try {
      final body = await _client.get(path, query: query);
      return OwnerResult(_unwrap(body), mocked: false);
    } on ApiError catch (e) {
      // The route is not deployed yet: fall back to the mock, clearly flagged.
      if (allowMock && e.isNotFound && AppConfig.mockOnMissingRoute) {
        final mock = MockOwnerApi.handle(path, query);
        if (mock != null) return OwnerResult(mock, mocked: true);
      }
      rethrow;
    }
  }

  Future<OwnerResult> put(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    if (_useMock) {
      final mock = MockOwnerApi.handle(path, null);
      if (mock != null) return OwnerResult(mock, mocked: true);
      throw const ApiError(message: 'demo_read_only', code: 'demo_read_only');
    }
    final response = await _client.put(path, body: body, query: query);
    return OwnerResult(_unwrap(response), mocked: false);
  }

  Future<OwnerResult> delete(String path) async {
    if (_useMock) {
      final mock = MockOwnerApi.handle(path, null);
      if (mock != null) return OwnerResult(mock, mocked: true);
      throw const ApiError(message: 'demo_read_only', code: 'demo_read_only');
    }
    final response = await _client.delete(path);
    return OwnerResult(_unwrap(response), mocked: false);
  }

  Future<OwnerResult> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) async {
    if (_useMock) {
      final mock = MockOwnerApi.handle(path, query);
      if (mock != null) return OwnerResult(mock, mocked: true);
      throw const ApiError(message: 'demo_read_only', code: 'demo_read_only');
    }
    final response =
        await _client.post(path, body: body, query: query, headers: headers);
    return OwnerResult(_unwrap(response), mocked: false);
  }

  /// A multipart upload. Demo accounts cannot write, so it refuses the way the
  /// other writes do.
  Future<OwnerResult> postMultipart(
    String path, {
    required FormData form,
  }) async {
    if (_useMock) {
      throw const ApiError(message: 'demo_read_only', code: 'demo_read_only');
    }
    final response = await _client.postMultipart(path, form: form);
    return OwnerResult(_unwrap(response), mocked: false);
  }

  OwnerResult _mock(String path, Map<String, dynamic>? query) {
    final mock = MockOwnerApi.handle(path, query);
    if (mock == null) {
      throw ApiError(
        message: 'no_mock_for_$path',
        kind: ApiErrorKind.parse,
        status: 404,
      );
    }
    return OwnerResult(mock, mocked: true);
  }

  static Map<String, dynamic> _unwrap(Map<String, dynamic> body) {
    final data = body['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return body;
  }
}
