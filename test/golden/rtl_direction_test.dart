@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/alerts/ui/alerts_screen.dart';
import 'package:owner/features/approvals/ui/approvals_screen.dart';
import 'package:owner/features/devices/ui/devices_screen.dart';
import 'package:owner/features/home/ui/home_screen.dart';
import 'package:owner/features/license/ui/license_screen.dart';
import 'package:owner/features/menu/ui/menu_screen.dart';
import 'package:owner/features/reports/ui/reports_screen.dart';
import 'package:owner/features/settings/ui/settings_screen.dart';
import 'package:owner/features/shell/ui/more_screen.dart';
import 'package:owner/features/shifts/ui/shifts_screen.dart';
import 'package:owner/features/staff/ui/staff_screen.dart';

/// Icons that carry a direction. In Arabic "forward" points left and "back"
/// points right, so each one is declared with an explicit LTR direction and
/// must never be mirrored by the layout.
final Set<IconData> _directional = <IconData>{
  Icons.arrow_forward,
  Icons.arrow_back,
  Icons.chevron_left,
  Icons.chevron_right,
  Icons.navigate_next,
  Icons.navigate_before,
  Icons.keyboard_arrow_left,
  Icons.keyboard_arrow_right,
  Icons.arrow_forward_ios,
  Icons.arrow_back_ios,
};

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
  ]) {
    loader.addFont(Future.value(
        ByteData.sublistView(File(file).readAsBytesSync())));
  }
  await loader.load();
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        offlineCacheProvider.overrideWithValue(cache),
        authControllerProvider.overrideWith(_DemoAuthController.new),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: AppL10n.supportedLocales,
        localizationsDelegates: AppL10n.localizationsDelegates,
        theme: buildTheme(AppPalette.light),
        home: screen,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void main() {
  setUpAll(() async {
    final dir = Directory.systemTemp.createTempSync('owner_rtl');
    Hive.init(dir.path);
    cache = await OfflineCache.open();
    await _loadFonts();
  });

  final screens = <String, Widget>{
    'اليوم': const HomeScreen(),
    'الموافقات': const ApprovalsScreen(),
    'التقارير': const ReportsScreen(),
    'المنيو': const MenuScreen(),
    'المزيد': const MoreScreen(),
    'الإعدادات': const SettingsScreen(),
    'الشيفتات': const ShiftsScreen(),
    'الموظفين': const StaffScreen(),
    'الأجهزة': const DevicesScreen(),
    'الاشتراك': const LicenseScreen(),
    'الإشعارات': const AlertsScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets('directional icons are not mirrored on ${entry.key}',
        (tester) async {
      await _pump(tester, entry.value);
      for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
        if (!_directional.contains(icon.icon)) continue;
        expect(
          icon.textDirection,
          TextDirection.ltr,
          reason: '${entry.key}: ${icon.icon} must declare '
              'textDirection: TextDirection.ltr so RTL never mirrors it',
        );
      }
    });
  }
}
