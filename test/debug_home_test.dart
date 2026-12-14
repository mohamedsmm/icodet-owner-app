import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/auth/session.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/features/home/controllers/overview_controller.dart';

class _DemoAuth extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 'demo',
        userName: 'أحمد',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
        branches: [Branch(id: 1, name: 'المعادي')],
        isDemo: true,
      );
}

void main() {
  test('overview loads in demo mode', () async {
    final dir = Directory.systemTemp.createTempSync('dbg');
    Hive.init(dir.path);
    final cache = await OfflineCache.open();
    final container = ProviderContainer(overrides: [
      offlineCacheProvider.overrideWithValue(cache),
      authControllerProvider.overrideWith(_DemoAuth.new),
    ]);
    addTearDown(container.dispose);
    try {
      final state = await container.read(overviewControllerProvider.future);
      // ignore: avoid_print
      print('OK sales=${state.overview.sales.formatted} mocked=${state.mocked}');
    } catch (e, st) {
      // ignore: avoid_print
      print('FAILED: $e\n$st');
      rethrow;
    }
  });
}
