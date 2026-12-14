import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
import 'package:owner/features/settings/ui/restaurant_settings_screen.dart';

class _Api extends SettingsApi {
  _Api() : super(OwnerApi(ApiClient(), null), () => 3);

  @override
  Future<ApiResult<OwnerResult>> restaurant() async => const ApiOk(
        OwnerResult(
          {'name': 'مطعم الريف', 'phone_number': '01000000000'},
          mocked: false,
        ),
      );

  @override
  Future<ApiResult<void>> saveRestaurant(Map<String, dynamic> values) async =>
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

void main() {
  testWidgets('the restaurant screen leaves a clean screen without asking',
      (tester) async {
    final container = ProviderContainer(overrides: [
      settingsApiProvider.overrideWithValue(_Api()),
      authControllerProvider.overrideWith(_Session.new),
    ]);
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/more/settings/restaurant',
      routes: [
        GoRoute(
          path: '/more/settings',
          builder: (context, state) => const Scaffold(body: Text('SETTINGS')),
        ),
        GoRoute(
          path: '/more/settings/restaurant',
          builder: (context, state) => const RestaurantSettingsScreen(),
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

    await tester.tap(find.byIcon(Icons.arrow_forward));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('تجاهل التغييرات؟'), findsNothing);
    expect(find.text('SETTINGS'), findsOneWidget);
  });

  testWidgets('the restaurant screen asks before dropping an unsaved draft',
      (tester) async {
    final container = ProviderContainer(overrides: [
      settingsApiProvider.overrideWithValue(_Api()),
      authControllerProvider.overrideWith(_Session.new),
    ]);
    addTearDown(container.dispose);
    final router = GoRouter(
      initialLocation: '/more/settings/restaurant',
      routes: [
        GoRoute(
          path: '/more/settings',
          builder: (context, state) => const Scaffold(body: Text('SETTINGS')),
        ),
        GoRoute(
          path: '/more/settings/restaurant',
          builder: (context, state) => const RestaurantSettingsScreen(),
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

    await tester.enterText(find.byType(TextField).first, 'اسم تاني');
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.byIcon(Icons.arrow_forward));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('تجاهل التغييرات؟'), findsOneWidget);
    expect(find.text('SETTINGS'), findsNothing);
  });
}
