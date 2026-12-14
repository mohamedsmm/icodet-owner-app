import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/auth_api.dart';
import 'package:owner/api/api_error.dart';
import '../providers.dart';
import 'package:owner/api/models/session.dart';

/// Owns sign-in, sign-out and the restored session.
class AuthController extends AsyncNotifier<Session?> {
  @override
  Future<Session?> build() async {
    final stored = await ref.read(sessionStoreProvider).read();
    ref.read(apiClientProvider).setToken(stored?.token);
    if (stored != null && !stored.isDemo) {
      // Refresh the profile quietly; a failure keeps the stored session.
      Future<void>.microtask(refreshProfile).catchError((Object _) {});
    }
    return stored;
  }

  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    final session = await ref.read(authApiProvider).login(
          identifier: identifier,
          password: password,
        );
    await _persist(session);
  }

  Future<void> loginDemo() async {
    final session = ref.read(authApiProvider).demoSession();
    await _persist(session);
  }

  Future<void> logout() async {
    final session = state.value;
    if (session != null && !session.isDemo) {
      try {
        await ref.read(apiClientProvider).post('/auth/logout');
      } on ApiError {
        // Signing out locally must work even when the server call fails.
      }
    }
    await ref.read(sessionStoreProvider).clear();
    await ref.read(offlineCacheProvider).clear();
    ref.read(apiClientProvider).setToken(null);
    state = const AsyncData(null);
  }

  Future<void> refreshProfile() async {
    final current = state.value;
    if (current == null || current.isDemo) return;
    try {
      final fresh = await ref.read(authApiProvider).profile(current);
      await _persist(fresh);
    } on ApiError {
      // Keep the stored profile.
    }
  }

  Future<void> _persist(Session session) async {
    ref.read(apiClientProvider).setToken(session.token);
    await ref.read(sessionStoreProvider).write(session);
    state = AsyncData(session);
  }
}
