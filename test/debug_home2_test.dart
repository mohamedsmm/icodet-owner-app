import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/auth/session.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/home/controllers/overview_controller.dart';
import 'package:owner/features/home/ui/home_screen.dart';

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
  testWidgets('home pumps with data', (tester) async {
    final dir = Directory.systemTemp.createTempSync('dbg2');
    Hive.init(dir.path);
    final cache = await OfflineCache.open();
    final container = ProviderContainer(overrides: [
      offlineCacheProvider.overrideWithValue(cache),
      authControllerProvider.overrideWith(_DemoAuth.new),
    ]);
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppL10n.supportedLocales,
        localizationsDelegates: AppL10n.localizationsDelegates,
        theme: buildTheme(AppPalette.light),
        home: const HomeScreen(),
      ),
    ));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    final state = container.read(overviewControllerProvider);
    // ignore: avoid_print
    print('STATE: ${state.runtimeType} err=${state.error}');
    final ex = tester.takeException();
    // ignore: avoid_print
    print('EXCEPTION: $ex');
  });
}
