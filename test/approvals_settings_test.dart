import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/approval_limits.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/settings_api.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/core/ui/widgets.dart';
import 'package:owner/features/settings/ui/approvals_settings_screen.dart';

Map<String, dynamic> _fixture() {
  final raw = jsonDecode(
    File('test/fixtures/approval_limits.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return Map<String, dynamic>.from(raw['data'] as Map);
}

const _settingsPayload = <String, dynamic>{
  'discount_threshold_percent': null,
  'approval_wait_minutes': 5,
  'refund_requires_approval': false,
  'biometric_for_big': false,
  'biometric_threshold_amount': null,
};

class _Api extends SettingsApi {
  _Api({this.limitsFailure = false, this.emptyRoles = false})
      : super(OwnerApi(ApiClient(), null), () => 1);

  final bool limitsFailure;
  final bool emptyRoles;
  final Map<String, dynamic> settings = _settingsPayload;
  Map<String, dynamic>? savedLimits;
  Map<String, dynamic>? savedSettings;

  @override
  Future<ApiResult<Map<String, dynamic>>> approvalLimits() async {
    if (limitsFailure) {
      return ApiFailure<Map<String, dynamic>>(
        const ApiError(message: 'down', status: 500),
        'down',
      );
    }
    if (emptyRoles) {
      return ApiOk<Map<String, dynamic>>({
        'branch_id': 1,
        'operations': _fixture()['operations'],
        'roles': <Map<String, dynamic>>[],
      });
    }
    return ApiOk<Map<String, dynamic>>(_fixture());
  }

  @override
  Future<ApiResult<void>> saveApprovalLimits(Map<String, dynamic> body) async {
    savedLimits = body;
    return const ApiOk<void>(null);
  }

  @override
  Future<ApiResult<Map<String, dynamic>>> load(String section) async =>
      ApiOk<Map<String, dynamic>>(Map<String, dynamic>.from(settings));

  @override
  Future<ApiResult<void>> save(
    String section,
    Map<String, dynamic> values,
  ) async {
    savedSettings = values;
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
      );
}

Future<void> _pump(WidgetTester tester, SettingsApi api) async {
  tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (call) async => null);
  final container = ProviderContainer(overrides: [
    settingsApiProvider.overrideWithValue(api),
    authControllerProvider.overrideWith(_Session.new),
  ]);
  addTearDown(container.dispose);
  tester.view.physicalSize = const Size(390, 1600);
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
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('the limits payload', () {
    test('keeps no-limit apart from zero and from a number', () {
      final model = ApprovalLimits.fromJson(_fixture());

      final head =
          model.roles.firstWhere((role) => role.name.startsWith('Branch'));
      expect(head.limits['discount']!.effective, isNull);
      expect(head.limits['discount']!.configured, isFalse);

      final cashier =
          model.roles.firstWhere((role) => role.name.startsWith('Cashier'));
      expect(cashier.limits['discount']!.effective, 5);
      expect(cashier.limits['discount']!.restaurant.value, 10);

      final manager = model.roles
          .firstWhere((role) => role.name.startsWith('Restaurant Manager'));
      expect(manager.limits['void_item']!.configured, isTrue);
      expect(manager.limits['void_item']!.effective, isNull);
    });

    test('sends the rows that exist plus the ones the owner touched, and '
        'nothing else', () {
      final model = ApprovalLimits.fromJson(_fixture());

      // Nothing touched: only the rows the server already holds travel, so a
      // save cannot silently turn an untouched role into «no limit».
      final untouched = model.toSaveBody();
      final untouchedRows =
          (untouched['limits'] as List).cast<Map<String, dynamic>>();
      expect(untouched['branch_id'], 1);
      // Cashier: discount branch+restaurant, void_item restaurant. Manager:
      // discount restaurant, void_item restaurant, refund restaurant.
      expect(untouchedRows, hasLength(6));
      expect(
        untouchedRows.every((row) => row['role_id'] != 1479),
        isTrue,
        reason: 'the untouched role has no rows at all',
      );

      // A row the owner touched travels even when he empties it.
      final touched = model.toSaveBody(
        touched: {ApprovalLimits.rowKey(1479, 'discount', LimitScope.branch)},
      );
      final touchedRows =
          (touched['limits'] as List).cast<Map<String, dynamic>>();
      expect(touchedRows, hasLength(7));
      final newRow = touchedRows.firstWhere((row) => row['role_id'] == 1479);
      expect(newRow['value'], isNull);
      expect(newRow['scope'], 'branch');

      // A row he resets to the default is dropped from the body.
      final deleted = model.toSaveBody(
        deleted: {ApprovalLimits.rowKey(1477, 'discount', LimitScope.branch)},
      );
      final deletedRows =
          (deleted['limits'] as List).cast<Map<String, dynamic>>();
      expect(deletedRows, hasLength(5));
      expect(
        deletedRows.any((row) =>
            row['role_id'] == 1477 &&
            row['operation'] == 'discount' &&
            row['scope'] == 'branch'),
        isFalse,
      );
    });
  });

  testWidgets('a failed endpoint says the limits could not load, with retry',
      (tester) async {
    await _pump(tester, _Api(limitsFailure: true));

    expect(find.text('تعذر تحميل الموافقات'), findsOneWidget);
    expect(find.text('مفيش أدوار لسه'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    // The retry button is the honest way out, not an empty screen.
    expect(find.text('إعادة المحاولة'), findsWidgets);
  });

  testWidgets('no roles at all says so instead of a blank screen',
      (tester) async {
    await _pump(tester, _Api(emptyRoles: true));

    expect(find.text('مفيش أدوار لسه'), findsOneWidget);
    expect(find.text('تعذر تحميل الموافقات'), findsNothing);
    // No role table at all, and no role names from the fixture.
    expect(find.text('حدود الأدوار'), findsNothing);
    expect(find.textContaining('_payload_demo'), findsNothing);
  });

  testWidgets('a cell shows the number in force, not the branch value',
      (tester) async {
    await _pump(tester, _Api());

    // Restaurant Manager is capped at 25% by the restaurant row only: the cell
    // must read 25, not «بلا حد».
    expect(find.text('25'), findsOneWidget);
    expect(find.text('من المطعم'), findsNWidgets(3));
    // Cashier's discount is 5 at the branch: that is what applies there.
    expect(find.text('5'), findsWidgets);
    // Only the roles with nothing set are covered by the warning.
    expect(
      find.text(
        'الدور ده مكشوف: مفيش أي حد متظبط، فكل العمليات بتعدي من غير موافقة.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('an empty cell and a typed zero read differently',
      (tester) async {
    await _pump(tester, _Api());

    expect(find.text('موافقة دايماً'), findsNothing);
    await tester.enterText(find.byType(TextField).first, '0');
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('موافقة دايماً'), findsOneWidget);
  });

  testWidgets('the scope picker writes the restaurant row, not the branch',
      (tester) async {
    final api = _Api();
    await _pump(tester, api);

    // Second role is the Cashier: switch it to «كل الفروع».
    await tester.tap(find.text('كل الفروع').at(1));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // The restaurant discount is 10; editing it must not touch the branch 5.
    await tester.enterText(find.byType(TextField).at(3), '15');
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.text('حفظ'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final rows =
        (api.savedLimits!['limits'] as List).cast<Map<String, dynamic>>();
    final cashierDiscount = rows
        .where((row) => row['role_id'] == 1477 && row['operation'] == 'discount');
    expect(
      cashierDiscount.firstWhere((row) => row['scope'] == 'restaurant')['value'],
      15,
    );
    expect(
      cashierDiscount.firstWhere((row) => row['scope'] == 'branch')['value'],
      5,
    );
    // Nothing in the settings card changed, so that endpoint is not called.
    expect(api.savedSettings, isNull);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('resetting a cell drops its row instead of sending null',
      (tester) async {
    final api = _Api();
    await _pump(tester, api);

    // Cashier's branch discount is 5: it offers the reset action.
    expect(find.text('إرجاع للافتراضي'), findsWidgets);
    await tester.tap(find.text('إرجاع للافتراضي').first);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.text('حفظ'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final rows =
        (api.savedLimits!['limits'] as List).cast<Map<String, dynamic>>();
    expect(
      rows.any((row) =>
          row['role_id'] == 1477 &&
          row['operation'] == 'discount' &&
          row['scope'] == 'branch'),
      isFalse,
    );
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a biometric switch over no amount reads as off', (tester) async {
    await _pump(tester, _Api());

    final biometric = tester
        .widgetList<AppSwitch>(find.byType(AppSwitch))
        .last;
    expect(biometric.value, isFalse);
    expect(find.text('مقفول'), findsOneWidget);
  });

  testWidgets('opening the biometric switch makes its amount real',
      (tester) async {
    final api = _Api();
    await _pump(tester, api);

    await tester.tap(find.byType(AppSwitch).last);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('500'), findsWidgets);

    await tester.tap(find.text('حفظ'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(api.savedSettings!['biometric_for_big'], isTrue);
    expect(api.savedSettings!['biometric_threshold_amount'], 500);
    // The null the server sent is never echoed back.
    expect(api.savedSettings!.values.contains(null), isFalse);
    await tester.pump(const Duration(seconds: 4));
  });
}
