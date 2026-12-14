import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/staff_api.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/staff/ui/staff_screen.dart';

class _Api extends StaffApi {
  _Api() : super(OwnerApi(ApiClient(), null));

  Map<String, Object?>? created;

  @override
  Future<ApiResult<StaffResult>> list() async =>
      const ApiOk<StaffResult>(StaffResult(staff: [], mocked: false));

  @override
  Future<ApiResult<List<StaffRole>>> roles() async =>
      const ApiOk<List<StaffRole>>(<StaffRole>[
        StaffRole(id: 2, name: 'Cashier'),
      ]);

  @override
  Future<ApiResult<void>> create({
    required String name,
    required String email,
    required String phone,
    required String password,
    required int roleId,
    required int branchId,
    String? posPin,
  }) async {
    created = {
      'name': name,
      'email': email,
      'role_id': roleId,
      'branch_id': branchId,
      'pos_pin': posPin,
    };
    return const ApiOk<void>(null);
  }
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

void main() {
  testWidgets('the add sheet hands over a filled name after it closes',
      (tester) async {
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
    final api = _Api();
    final container = ProviderContainer(overrides: [
      staffApiProvider.overrideWithValue(api),
      authControllerProvider.overrideWith(_Session.new),
    ]);
    addTearDown(container.dispose);
    tester.view.physicalSize = const Size(390, 1400);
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
          home: const StaffScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'محمود سيد');
    await tester.enterText(find.byType(TextFormField).at(1), 'm@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), '01000000000');
    await tester.enterText(find.byType(TextFormField).at(3), 'password1');
    await tester.enterText(find.byType(TextFormField).at(4), '1234');
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ'));
    // The sheet closes with an animation; the body must survive it.
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(api.created, isNotNull);
    expect(api.created!['name'], 'محمود سيد');
    expect(api.created!['email'], 'm@example.com');
    expect(api.created!['role_id'], 2);
    expect(api.created!['branch_id'], 3);
    expect(api.created!['pos_pin'], '1234');
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
