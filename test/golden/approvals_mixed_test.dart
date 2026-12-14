import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/settings_api.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/settings/ui/approvals_settings_screen.dart';

Map<String, dynamic> _fixture() {
  final raw = jsonDecode(
    File('test/fixtures/approval_limits.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return Map<String, dynamic>.from(raw['data'] as Map);
}

const _settingsPayload = <String, dynamic>{
  'approval_wait_minutes': 5,
  'refund_requires_approval': false,
  'biometric_for_big': true,
  'biometric_threshold_amount': 0,
};

class _Api extends SettingsApi {
  _Api() : super(OwnerApi(ApiClient(), null), () => 1);

  @override
  Future<ApiResult<Map<String, dynamic>>> approvalLimits() async =>
      ApiOk<Map<String, dynamic>>(_fixture());

  @override
  Future<ApiResult<Map<String, dynamic>>> load(String section) async =>
      ApiOk<Map<String, dynamic>>(Map<String, dynamic>.from(_settingsPayload));
}

class _Session extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 't',
        userName: 'محمد عبده',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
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

  testWidgets('approvals with the server payload', (tester) async {
    final container = ProviderContainer(overrides: [
      settingsApiProvider.overrideWithValue(_Api()),
      authControllerProvider.overrideWith(_Session.new),
    ]);
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(390, 1700);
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
          home: const ApprovalsSettingsScreen(),
        ),
      ),
    );
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/approvals_mixed.png'),
    );
  });
}
