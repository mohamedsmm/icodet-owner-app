import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/devices_api.dart';
import 'package:owner/api/license_api.dart';
import 'package:owner/api/models/license.dart';
import 'package:owner/api/models/pos_device.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/devices/ui/devices_screen.dart';

/// What the owner sees right after deleting every device.
class _Api extends DevicesApi {
  _Api() : super(OwnerApi(ApiClient(), null));

  @override
  Future<ApiResult<DevicesResult>> list({String status = 'all'}) async =>
      const ApiOk<DevicesResult>(
        DevicesResult(
          devices: <PosDevice>[],
          plan: PlanUsage(used: 0, limit: 2),
          mocked: false,
        ),
      );
}

/// The live account: one device, and a package with no device limit.
class _License extends LicenseApi {
  _License() : super(OwnerApi(ApiClient(), null));

  @override
  Future<ApiResult<LicenseLoaded>> load({
    required String networkMessage,
    required String genericMessage,
    Map<String, String> codes = const {},
  }) async =>
      const ApiOk<LicenseLoaded>(LicenseLoaded(
        License(
          state: 'active',
          lockedReason: null,
          restaurantStatus: 'active',
          package: 'basic',
          packageType: 'monthly',
          expiresAt: null,
          graceDays: 0,
          posEnabled: true,
          mode: 'online',
          renewalUrlHint: '',
          branches: 2,
          devices: 1,
          devicesLimit: null,
          staff: 5,
        ),
        mocked: false,
      ));
}

class _Session extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 't',
        userName: 'محمد عبده',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
        branchId: 3,
        branches: [Branch(id: 3, name: 'الفرع الرئيسي')],
      );
}

Future<void> _loadFonts() async {
  final loader = FontLoader('IBMPlexSansArabic');
  for (final file in [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]) {
    loader.addFont(
        Future.value(ByteData.sublistView(File(file).readAsBytesSync())));
  }
  await loader.load();
  final icons = File(
      '/downloads/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await iconLoader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('devices screen with nothing paired', (tester) async {
    final container = ProviderContainer(overrides: [
      devicesApiProvider.overrideWithValue(_Api()),
      licenseApiProvider.overrideWithValue(_License()),
      authControllerProvider.overrideWith(_Session.new),
    ]);
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: AppL10n.localizationsDelegates,
          theme: buildTheme(AppPalette.light),
          home: const DevicesScreen(),
        ),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/devices_empty.png'),
    );
  });
}
