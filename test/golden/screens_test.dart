@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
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
import 'package:owner/features/approvals/ui/approvals_screen.dart';
import 'package:owner/features/auth/ui/login_screen.dart';
import 'package:owner/features/reports/controllers/report_sections_controller.dart';
import 'package:owner/features/devices/domain/pair_payload.dart';
import 'package:owner/features/devices/ui/devices_screen.dart';
import 'package:owner/features/devices/ui/pair_scan_screen.dart';
import 'package:owner/features/license/ui/license_screen.dart';
import 'package:owner/features/menu/ui/menu_screen.dart';
import 'package:owner/features/reports/ui/reports_screen.dart';
import 'package:owner/features/settings/ui/settings_screen.dart';
import 'package:owner/features/settings/ui/restaurant_settings_screen.dart';
import 'package:owner/features/settings/ui/settings_section_screen.dart';
import 'package:owner/features/shifts/ui/shifts_screen.dart';
import 'package:owner/features/staff/ui/staff_screen.dart';
import 'package:owner/features/home/ui/home_screen.dart';
import 'package:owner/features/shell/ui/more_screen.dart';

class _ItemsSection extends SelectedSection {
  @override
  String build() => 'items';
}

class _StaffSection extends SelectedSection {
  @override
  String build() => 'staff';
}

class _HoursSection extends SelectedSection {
  @override
  String build() => 'hours';
}

class _DemoAuthController extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 'demo',
        userName: 'أحمد محمود',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
        branchId: 1,
        branches: [
          Branch(id: 1, name: 'المعادي'),
          Branch(id: 2, name: 'مدينة نصر'),
          Branch(id: 3, name: 'الشيخ زايد'),
        ],
        isDemo: true,
      );
}

late OfflineCache cache;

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
  // Material icons live in the SDK; without them goldens show empty boxes.
  final icons = File(
      '/downloads/sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await iconLoader.load();
  }
}

Widget _wrap(
  Widget child, {
  required bool dark,
  bool signedIn = true,
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: [
      offlineCacheProvider.overrideWithValue(cache),
      if (signedIn) authControllerProvider.overrideWith(_DemoAuthController.new),
      ...overrides,
    ],
    child: Builder(
      builder: (context) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: AppL10n.localizationsDelegates,
          theme: buildTheme(dark ? AppPalette.dark : AppPalette.light),
          home: child,
        );
      },
    ),
  );
}

void main() {
  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('owner_golden');
    Hive.init(dir.path);
    cache = await OfflineCache.open();
    await _loadFonts();
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    required bool dark,
    bool signedIn = true,
    List<Override> overrides = const [],
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _wrap(screen, dark: dark, signedIn: signedIn, overrides: overrides),
    );
    // Fixed pumps: the live dot and skeletons animate forever.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('login light', (tester) async {
    await pumpScreen(tester, const LoginScreen(), dark: false, signedIn: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/login_light.png'),
    );
  });

  testWidgets('login dark', (tester) async {
    await pumpScreen(tester, const LoginScreen(), dark: true, signedIn: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/login_dark.png'),
    );
  });

  testWidgets('home light', (tester) async {
    await pumpScreen(tester, const HomeScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_light.png'),
    );
  });

  testWidgets('home dark', (tester) async {
    await pumpScreen(tester, const HomeScreen(), dark: true);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_dark.png'),
    );
  });

  testWidgets('approvals light', (tester) async {
    await pumpScreen(tester, const ApprovalsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/approvals_light.png'),
    );
  });

  testWidgets('reports light', (tester) async {
    await pumpScreen(tester, const ReportsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_light.png'),
    );
  });

  testWidgets('reports items light', (tester) async {
    await pumpScreen(
      tester,
      const ReportsScreen(),
      dark: false,
      overrides: [
        selectedSectionProvider.overrideWith(_ItemsSection.new),
      ],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_items_light.png'),
    );
  });

  testWidgets('reports staff light', (tester) async {
    await pumpScreen(
      tester,
      const ReportsScreen(),
      dark: false,
      overrides: [selectedSectionProvider.overrideWith(_StaffSection.new)],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_staff_light.png'),
    );
  });

  testWidgets('reports hours light', (tester) async {
    await pumpScreen(
      tester,
      const ReportsScreen(),
      dark: false,
      overrides: [selectedSectionProvider.overrideWith(_HoursSection.new)],
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/reports_hours_light.png'),
    );
  });

  testWidgets('menu light', (tester) async {
    await pumpScreen(tester, const MenuScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/menu_light.png'),
    );
  });

  testWidgets('shifts light', (tester) async {
    await pumpScreen(tester, const ShiftsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/shifts_light.png'),
    );
  });

  testWidgets('staff light', (tester) async {
    await pumpScreen(tester, const StaffScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/staff_light.png'),
    );
  });

  testWidgets('devices light', (tester) async {
    await pumpScreen(tester, const DevicesScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/devices_light.png'),
    );
  });

  testWidgets('settings light', (tester) async {
    await pumpScreen(tester, const SettingsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/settings_light.png'),
    );
  });

  testWidgets('settings approvals light', (tester) async {
    await pumpScreen(
      tester,
      const SettingsSectionScreen(section: 'approvals'),
      dark: false,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/settings_approvals_light.png'),
    );
  });

  testWidgets('license light', (tester) async {
    await pumpScreen(tester, const LicenseScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/license_light.png'),
    );
  });

  testWidgets('restaurant settings light', (tester) async {
    await pumpScreen(tester, const RestaurantSettingsScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/restaurant_settings_light.png'),
    );
    await tester.tap(find.text('الضرائب'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/restaurant_tax_light.png'),
    );
    await tester.tap(find.text('الإيصال'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/restaurant_receipt_light.png'),
    );
    await tester.tap(find.text('الفروع'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/restaurant_branches_light.png'),
    );
    await tester.tap(find.text('تعديل').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/branch_edit_light.png'),
    );
  });

  testWidgets('pair device sheet light', (tester) async {
    await pumpScreen(
      tester,
      const Scaffold(
        body: PairDeviceSheet(
          payload: PairPayload(requestUuid: 'r1', challenge: 'AB12CD34'),
        ),
      ),
      dark: false,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pair_device_light.png'),
    );
  });

  testWidgets('more light', (tester) async {
    await pumpScreen(tester, const MoreScreen(), dark: false);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/more_light.png'),
    );
  });
}
