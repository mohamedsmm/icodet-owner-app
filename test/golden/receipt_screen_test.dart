@Tags(['golden'])
library;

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
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/settings/ui/receipt_settings_screen.dart';

const _payload = <String, dynamic>{
  'show_restaurant_name': true,
  'show_branch_name': true,
  'show_branch_address': true,
  'show_vat_number': true,
  'show_tax': true,
  'show_order_type': true,
  'show_table_number': true,
  'show_total_guest': true,
  'show_payment_details': true,
  'footer_text': 'شكراً لزيارتكم — نتشرف بخدمتكم تاني',
  'receipt_languages': ['ar'],
  'receipt_extras': {
    'greeting': true,
    'savings': true,
    'best_seller': true,
    'pickup_stub': true,
    'qr': 'menu',
    'signature': 'إدارة المطعم',
    'daily_lines': ['عرض الغداء من 1 لـ 4', 'اطلب أونلاين على icodet.net'],
    'coupon': {'code': 'WELCOME10', 'percent': 10, 'days': 30, 'min_order': 150},
    'loyalty': {'goal': 8, 'reward': 'قهوة مجانية'},
  },
  'profile': {
    'restaurant_name': 'مطعم الريف',
    'branch_name': 'الفرع الرئيسي',
    'branch_address': 'شارع الجمهورية، السويس',
    'phone': '01000000000',
    'vat_number': '123-456-789',
    'cr_number': '99887',
  },
};

class _FakeSettingsApi extends SettingsApi {
  _FakeSettingsApi() : super(OwnerApi(ApiClient(), null), () => 3);

  @override
  Future<ApiResult<OwnerResult>> receiptSettings() async =>
      ApiOk(OwnerResult(Map<String, dynamic>.from(_payload), mocked: false));

  @override
  Future<ApiResult<void>> saveReceiptSettings(Map<String, dynamic> values) async =>
      const ApiOk<void>(null);
}

class _OwnerSession extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 't',
        userName: 'محمد عبده',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
      );
}

class _MemoryCache implements OfflineCache {
  final Map<String, CachedEntry> _entries = {};

  @override
  CachedEntry? read(String key) => _entries[key];

  @override
  Future<void> write(String key, Map<String, dynamic> json, DateTime at) async {
    _entries[key] = CachedEntry(json: json, fetchedAt: at);
  }

  @override
  Future<void> clear() async => _entries.clear();
}

Future<void> _loadFonts() async {
  final loader = FontLoader('IBMPlexSansArabic');
  for (final file in [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]) {
    loader.addFont(Future.value(ByteData.sublistView(File(file).readAsBytesSync())));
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

  Future<void> pump(WidgetTester tester) async {
    final container = ProviderContainer(overrides: [
      offlineCacheProvider.overrideWithValue(_MemoryCache()),
      settingsApiProvider.overrideWithValue(_FakeSettingsApi()),
      authControllerProvider.overrideWith(_OwnerSession.new),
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
          home: const ReceiptSettingsScreen(),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('receipt settings with the live preview', (tester) async {
    await pump(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/receipt_settings_top.png'),
    );
  });

  testWidgets('receipt settings upload buttons', (tester) async {
    await pump(tester);
    await tester.dragUntilVisible(
      find.text('ارفع صورة كود الدفع'),
      find.byType(ListView),
      const Offset(0, -260),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/receipt_settings_uploads.png'),
    );
  });

  testWidgets('receipt settings messages group', (tester) async {
    await pump(tester);
    await tester.dragUntilVisible(
      find.text('الرسائل'),
      find.byType(ListView),
      const Offset(0, -260),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/receipt_settings_messages.png'),
    );
  });
}
