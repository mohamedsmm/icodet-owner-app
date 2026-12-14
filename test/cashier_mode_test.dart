import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/shell/ui/more_screen.dart';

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

class _Session extends AuthController {
  _Session(this.role);

  final String role;

  @override
  Future<Session?> build() async => Session(
        token: 't',
        userName: 'محمود',
        restaurantName: 'مطعم الريف',
        role: role,
        branchId: 3,
      );
}

void main() {
  Future<void> pump(WidgetTester tester, String role) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineCacheProvider.overrideWithValue(_MemoryCache()),
          authControllerProvider.overrideWith(() => _Session(role)),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: AppL10n.localizationsDelegates,
          theme: buildTheme(AppPalette.light),
          home: const MoreScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('a cashier sees only the call bridge in «المزيد»', (tester) async {
    await pump(tester, 'Cashier');
    expect(find.text('المكالمات'), findsOneWidget);
    expect(find.text('جسر المكالمات'), findsOneWidget);
    expect(find.text('الشيفتات والخزنة'), findsNothing);
    expect(find.text('الموظفين'), findsNothing);
    expect(find.text('الأجهزة'), findsNothing);
    expect(find.text('الإشعارات'), findsNothing);
    expect(find.text('الإعدادات'), findsNothing);
    expect(find.text('الاشتراك'), findsNothing);
  });

  testWidgets('the owner still sees the whole menu', (tester) async {
    await pump(tester, 'Admin');
    expect(find.text('الشيفتات والخزنة'), findsOneWidget);
    expect(find.text('الموظفين'), findsOneWidget);
    expect(find.text('الأجهزة'), findsOneWidget);
    expect(find.text('الإشعارات'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('الاشتراك'), findsOneWidget);
    expect(find.text('جسر المكالمات'), findsOneWidget);
  });
}
