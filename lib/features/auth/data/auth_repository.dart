import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_error.dart';
import '../../../core/auth/session.dart';
import '../../../core/providers.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);

class AuthRepository {
  AuthRepository(this._client);

  final ApiClient _client;

  static const _deviceName = 'iCodet Owner';

  /// POST /auth/login. The backend takes email + password; a phone number is
  /// accepted on the phone field, and we retry with the other key when the
  /// server rejects the field itself.
  Future<Session> login({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    final isEmail = trimmed.contains('@');
    final attempts = <Map<String, dynamic>>[
      if (isEmail)
        {'email': trimmed, 'password': password, 'device_name': _deviceName}
      else
        {'phone': trimmed, 'password': password, 'device_name': _deviceName},
      if (isEmail)
        {'phone': trimmed, 'password': password, 'device_name': _deviceName}
      else
        {'email': trimmed, 'password': password, 'device_name': _deviceName},
    ];

    ApiError? fieldError;
    for (final body in attempts) {
      try {
        final response = await _client.post('/auth/login', body: body);
        return await _withProfile(_sessionFromLogin(response));
      } on ApiError catch (e) {
        final retryable = e.status == 422 &&
            e.errors != null &&
            (e.errors!.containsKey('email') || e.errors!.containsKey('phone'));
        if (!retryable) rethrow;
        fieldError = e;
      }
    }
    throw fieldError ?? const ApiError(message: 'invalid_credentials');
  }

  /// Demo session for UI work and for trying the app without credentials.
  Session demoSession() => const Session(
        token: 'demo',
        userName: 'أحمد محمود',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
        branches: [
          Branch(id: 1, name: 'المعادي'),
          Branch(id: 2, name: 'مدينة نصر'),
          Branch(id: 3, name: 'الشيخ زايد'),
        ],
        isDemo: true,
      );

  Future<Session> profile(Session current) async => _withProfile(current);

  Session _sessionFromLogin(Map<String, dynamic> response) {
    final data = _dataMap(response);
    final token = data['access_token'] ?? data['token'];
    if (token is! String || token.isEmpty) {
      throw const ApiError(message: 'login_response_without_token');
    }
    final user = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : <String, dynamic>{};
    final roles = user['roles'];
    final role =
        _roleName(roles is List && roles.isNotEmpty ? roles.first : null);
    final branchId = user['branch_id'];
    return Session(
      token: token,
      userName: (user['name'] ?? '').toString(),
      restaurantName: '',
      role: role,
      branchId: branchId is num ? branchId.toInt() : null,
    );
  }

  /// GET /pos/restaurant and /pos/branches fill in what login does not return.
  Future<Session> _withProfile(Session session) async {
    var next = session;
    try {
      final restaurant = await _client.get('/pos/restaurant');
      final data = _dataMap(restaurant);
      final map = data['restaurant'] is Map
          ? Map<String, dynamic>.from(data['restaurant'] as Map)
          : data;
      final name = map['name'];
      if (name is String && name.isNotEmpty) {
        next = next.copyWith(restaurantName: name);
      }
    } on ApiError {
      // Not fatal: the header falls back to the user name.
    }
    try {
      final branches = await _client.get('/pos/branches');
      final data = _dataMap(branches);
      final raw = data['branches'] ?? data['data'] ?? data;
      if (raw is List) {
        final parsed = raw
            .map(Branch.fromJson)
            .whereType<Branch>()
            .toList(growable: false);
        if (parsed.isNotEmpty) next = next.copyWith(branches: parsed);
      }
    } on ApiError {
      // A branch manager still has their own branch_id.
    }
    return next;
  }

  static Map<String, dynamic> _dataMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return response;
  }

  static String _roleName(Object? raw) {
    final value = raw?.toString() ?? 'Admin';
    final match = RegExp(r'^(.*?)_\d+$').firstMatch(value);
    return match?.group(1) ?? value;
  }
}
