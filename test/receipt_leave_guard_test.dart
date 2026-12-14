import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/settings_api.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/features/settings/ui/receipt_settings_screen.dart';

const _payload = <String, dynamic>{
  'show_tax': true,
  'footer_text': '',
  'receipt_extras': {
    'savings': true,
    'coupon': {'code': 'WELCOME10', 'percent': 10, 'days': 30},
    'daily_lines': <String>[],
    'signature': '',
  },
};

class _Api extends SettingsApi {
  _Api() : super(OwnerApi(ApiClient(), null), () => 3);

  @override
  Future<ApiResult<OwnerResult>> receiptSettings() async =>
      const ApiOk(OwnerResult(_payload, mocked: false));

  @override
  Future<ApiResult<void>> saveReceiptSettings(Map<String, dynamic> values) async =>
      const ApiOk<void>(null);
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

class _Cache implements OfflineCache {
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

Future<void> _pump(WidgetTester tester) async {
  final container = ProviderContainer(overrides: [
    offlineCacheProvider.overrideWithValue(_Cache()),
    settingsApiProvider.overrideWithValue(_Api()),
    authControllerProvider.overrideWith(_Session.new),
  ]);
  addTearDown(container.dispose);
  final router = GoRouter(
    initialLocation: '/more/settings/receipt',
    routes: [
      GoRoute(
        path: '/more/settings',
        builder: (context, state) => const Scaffold(body: Text('SETTINGS')),
      ),
      GoRoute(
        path: '/more/settings/receipt',
        builder: (context, state) => const ReceiptSettingsScreen(),
      ),
    ],
  );
  addTearDown(router.dispose);
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: AppL10n.supportedLocales,
        localizationsDelegates: AppL10n.localizationsDelegates,
        theme: buildTheme(AppPalette.light),
        routerConfig: router,
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _makeDirty(WidgetTester tester) async {
  await tester.dragUntilVisible(
    find.text('كود الكوبون'),
    find.byType(ListView),
    const Offset(0, -260),
  );
  await tester.pump(const Duration(milliseconds: 200));
  await tester.enterText(find.byType(TextField).first, 'SAVE20');
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('leaving with unsaved edits asks before throwing them away',
      (tester) async {
    await _pump(tester);
    await _makeDirty(tester);

    await tester.tap(find.byIcon(Icons.arrow_forward));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('تجاهل التغييرات؟'), findsOneWidget);
    expect(find.text('SETTINGS'), findsNothing);

    // Keeping the edits leaves the owner on the screen with the draft intact.
    await tester.tap(find.text('إلغاء'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('SETTINGS'), findsNothing);
    expect(find.text('SAVE20'), findsOneWidget);
  });

  testWidgets('leaving a clean screen goes straight out', (tester) async {
    await _pump(tester);

    await tester.tap(find.byIcon(Icons.arrow_forward));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('تجاهل التغييرات؟'), findsNothing);
    expect(find.text('SETTINGS'), findsOneWidget);
  });
}
