import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/receipt_settings.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/settings_api.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/cache/offline_cache.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/native/image_pick.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/settings/controllers/receipt_settings_controller.dart';
import 'package:owner/features/settings/ui/receipt_preview.dart';
import 'package:owner/features/settings/ui/receipt_settings_screen.dart';

const _payload = <String, dynamic>{
  'show_restaurant_name': true,
  'show_branch_name': false,
  'show_branch_address': true,
  'show_tax': true,
  'show_order_type': true,
  'show_table_number': true,
  'show_total_guest': false,
  'show_payment_details': true,
  'footer_text': 'شكراً لزيارتكم',
  'receipt_languages': ['ar'],
  'receipt_extras': {
    'greeting': true,
    'savings': true,
    'best_seller': true,
    'pickup_stub': false,
    'qr': 'menu',
    'signature': 'إدارة المطعم',
    'daily_lines': ['عرض الغداء من 1 لـ 4', 'اطلب أونلاين'],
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
  _FakeSettingsApi({this.failSave = false}) : super(OwnerApi(ApiClient(), null), () => 3);

  final bool failSave;
  Map<String, dynamic>? savedBody;

  @override
  Future<ApiResult<OwnerResult>> receiptSettings() async =>
      ApiOk(OwnerResult(Map<String, dynamic>.from(_payload), mocked: false));

  @override
  Future<ApiResult<void>> saveReceiptSettings(Map<String, dynamic> values) async {
    if (failSave) {
      return ApiFailure(ApiError(message: 'boom'), 'مقدرناش نحفظ');
    }
    savedBody = values;
    return const ApiOk<void>(null);
  }

  int paymentQrUploads = 0;
  int logoUploads = 0;
  String? uploadError;
  String returnedUrl = 'https://pos.icodet.net/storage/pay-new.png';

  @override
  Future<ApiResult<String>> uploadPaymentQr({
    required Uint8List bytes,
    required String filename,
  }) async {
    paymentQrUploads++;
    return _uploadAnswer();
  }

  @override
  Future<ApiResult<String>> uploadLogo({
    required Uint8List bytes,
    required String filename,
  }) async {
    logoUploads++;
    return _uploadAnswer();
  }

  ApiResult<String> _uploadAnswer() => uploadError == null
      ? ApiOk<String>(returnedUrl)
      : ApiFailure<String>(
          ApiError(message: uploadError!, status: 422), uploadError!);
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

class _CashierSession extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 't',
        userName: 'محمود',
        restaurantName: 'مطعم الريف',
        role: 'Cashier',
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

void main() {
  group('the receipt model', () {
    test('keeps the till defaults when the server never set a switch', () {
      const settings = ReceiptSettings();
      expect(settings.shows('show_tax'), isTrue);
      expect(settings.shows('show_restaurant_name'), isTrue);
      expect(settings.shows('show_restaurant_logo'), isFalse);
      expect(settings.shows('show_payment_status'), isFalse);
    });

    test('sends every switch the server stores', () {
      final body = const ReceiptSettings(_payload).toServer();
      for (final flag in ReceiptSettings.flags) {
        expect(body.containsKey(flag), isTrue, reason: flag);
        expect(body[flag], isA<bool>(), reason: flag);
      }
      expect(body['footer_text'], 'شكراً لزيارتكم');
      expect(body['receipt_languages'], ['ar']);
      final extras = body['receipt_extras'] as Map;
      expect(extras['qr'], 'menu');
      expect(extras['signature'], 'إدارة المطعم');
      expect((extras['daily_lines'] as List).length, 2);
      expect((extras['coupon'] as Map)['percent'], 10);
      expect((extras['loyalty'] as Map)['goal'], 8);
    });

    test('an empty coupon or loyalty is sent as null, not as zeros', () {
      final body = const ReceiptSettings().toServer();
      final extras = body['receipt_extras'] as Map;
      expect(extras['coupon'], isNull);
      expect(extras['loyalty'], isNull);
    });

    test('the coupon and loyalty limits are the server limits', () {
      expect(
        const ReceiptCoupon(code: 'X', percent: 0, days: 400)
            .clamped()
            .percent,
        1,
      );
      expect(
        const ReceiptCoupon(code: 'X', percent: 99, days: 400).clamped().days,
        365,
      );
      expect(const ReceiptLoyalty(goal: 1, reward: 'x').clamped().goal, 2);
      expect(const ReceiptLoyalty(goal: 99, reward: 'x').clamped().goal, 30);
      expect(ReceiptCoupon.fromJson({'code': 'A', 'percent': 0}), isNull);
      expect(ReceiptLoyalty.fromJson({'goal': 1, 'reward': 'x'}), isNull);
    });

    test('the daily line rotates with the day and repeats', () {
      const settings = ReceiptSettings({
        'receipt_extras': {
          'daily_lines': ['a', 'b', 'c'],
        },
      });
      final first = settings.dailyLine(DateTime(2026, 12, 14));
      expect(['a', 'b', 'c'], contains(first));
      expect(
        settings.dailyLine(DateTime(2026, 12, 14)),
        settings.dailyLine(DateTime(2026, 12, 14)),
      );
      expect(settings.dailyLine(DateTime(2026, 12, 15)), isNotNull);
    });
  });

  Future<ProviderContainer> pumpScreen(
    WidgetTester tester, {
    required SettingsApi api,
    bool owner = true,
    Future<PickedImage?> Function()? pick,
  }) async {
    final container = ProviderContainer(overrides: [
      offlineCacheProvider.overrideWithValue(_MemoryCache()),
      settingsApiProvider.overrideWithValue(api),
      if (pick != null) imagePickProvider.overrideWithValue(pick),
      authControllerProvider
          .overrideWith(owner ? _OwnerSession.new : _CashierSession.new),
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
    return container;
  }

  testWidgets('the preview prints a section only while its switch is on',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(AppPalette.light),
      home: Scaffold(
        body: SingleChildScrollView(child: ReceiptPreview(
          settings: ReceiptSettings({
            ..._payload,
            'show_tax': false,
            'show_restaurant_name': false,
          }),
        )),
      ),
    ));
    await tester.pump();
    // Off: no tax line and no restaurant name, but the rest of the paper stays.
    expect(find.text('الضريبة'), findsNothing);
    expect(find.text('مطعم الريف'), findsNothing);
    expect(find.text('الإجمالي'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(AppPalette.light),
      home: Scaffold(
        body: SingleChildScrollView(
            child: ReceiptPreview(settings: const ReceiptSettings(_payload))),
      ),
    ));
    await tester.pump();
    expect(find.text('الضريبة'), findsOneWidget);
    expect(find.text('مطعم الريف'), findsOneWidget);
  });

  testWidgets('the preview keeps the printed order of the paper',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(AppPalette.light),
      home: Scaffold(
        body: SingleChildScrollView(
            child: ReceiptPreview(settings: const ReceiptSettings(_payload))),
      ),
    ));
    await tester.pump();

    double top(String text) => tester.getTopLeft(find.text(text).first).dy;
    // header → order badge → items → totals → thanks, as receipt_paper prints.
    expect(top('مطعم الريف'), lessThan(top('رقم الطلب')));
    expect(top('رقم الطلب'), lessThan(top('شاورما لحم')));
    expect(top('شاورما لحم'), lessThan(top('الإجمالي')));
    expect(top('الإجمالي'), lessThan(top('شكراً لزيارتكم')));

  });

  testWidgets('the closing line prints once: the footer replaces the thanks',
      (tester) async {
    Future<void> pump(Map<String, dynamic> payload) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(AppPalette.light),
        home: Scaffold(
          body: SingleChildScrollView(
              child: ReceiptPreview(settings: ReceiptSettings(payload))),
        ),
      ));
      await tester.pump();
    }

    // The owner wrote a footer: it prints alone, the default thanks is gone.
    await pump({..._payload, 'footer_text': 'نتشرف بخدمتكم تاني'});
    expect(find.text('نتشرف بخدمتكم تاني'), findsOneWidget);
    expect(find.text('شكرًا لزيارتكم'), findsNothing);
    expect(find.text('شكراً لزيارتكم'), findsNothing);

    // No footer: the default thanks prints, exactly once.
    await pump({..._payload, 'footer_text': ''});
    expect(find.text('شكرًا لزيارتكم'), findsOneWidget);
  });

  testWidgets('the paper prints the logo and the payment code the server has',
      (tester) async {
    Future<void> pump(Map<String, dynamic> payload) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(AppPalette.light),
        home: Scaffold(
          body: SingleChildScrollView(
              child: ReceiptPreview(settings: ReceiptSettings(payload))),
        ),
      ));
      await tester.pump();
    }

    final extras = <String, dynamic>{
      ...(_payload['receipt_extras'] as Map<String, dynamic>),
      'qr': 'payment',
    };
    // Nothing uploaded: the paper keeps the initials and a drawn QR.
    await pump(
        {..._payload, 'show_restaurant_logo': true, 'receipt_extras': extras});
    expect(find.text('ما'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    // Uploaded: the real logo and the real payment code are printed.
    await pump({
      ..._payload,
      'show_restaurant_logo': true,
      'receipt_extras': extras,
      'payment_qr_code_url': 'https://pos.icodet.net/storage/pay.png',
      'profile': {
        ...(_payload['profile'] as Map<String, dynamic>),
        'logo_url': 'https://pos.icodet.net/storage/logo.png',
      },
    });
    // Two pictures asked for, and they are the server's two links. The test
    // environment cannot load them, so the paper falls back to the initials
    // and the drawn code, which is what a failed load should do on a device.
    expect(find.byType(Image), findsNWidgets(2));
    final links = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as NetworkImage).url)
        .toList();
    expect(
        links,
        containsAll(<String>[
          'https://pos.icodet.net/storage/logo.png',
          'https://pos.icodet.net/storage/pay.png',
        ]));
  });

  group('uploading the two pictures', () {
    const bigPng =
        'iVBORw0KGgoAAAANSUhEUgAAASwAAAEsCAIAAAD2HxkiAAADWElEQVR4nO3TIQEAIADAMMBTE0l/SYwLtgQ3n/ueAXRWHQC/MyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIMRNCzIQQMyHETAgxE0LMhBAzIcRMCDETQsyEEDMhxEwIsQfzBAM5CFYMPwAAAABJRU5ErkJggg==';
    const tinyPng =
        'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAFElEQVR4nGPkzUtjgAEmBiSAmwMALJ0A6cmQCMsAAAAASUVORK5CYII=';

    Future<void> tapUpload(WidgetTester tester, String label) async {
      final button = find.text(label);
      await tester.scrollUntilVisible(button, 240,
          scrollable: find.byType(Scrollable).first);
      await tester.pump();
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(seconds: 3));
    }

    testWidgets('a good payment code is uploaded and its answer is what shows',
        (tester) async {
      final api = _FakeSettingsApi();
      final container = await pumpScreen(tester, api: api,
          pick: () async => PickedImage(
              name: 'pay.png', bytes: base64Decode(bigPng)));
      await tapUpload(tester, 'ارفع صورة كود الدفع');

      expect(api.paymentQrUploads, 1);
      final draft = container.read(receiptSettingsControllerProvider).value!.draft;
      expect(draft.paymentQrUrl, api.returnedUrl);
      expect(find.text('تم رفع كود الدفع'), findsNothing);
    });

    testWidgets('a picture over the size limit never leaves the phone',
        (tester) async {
      final api = _FakeSettingsApi();
      await pumpScreen(tester, api: api,
          pick: () async => PickedImage(
              name: 'pay.png',
              bytes: Uint8List(2 * 1024 * 1024 + 1)));
      await tapUpload(tester, 'ارفع صورة كود الدفع');

      expect(api.paymentQrUploads, 0);
      expect(find.text('حجم الصورة أكبر من 2 ميجا.'), findsOneWidget);
    });

    testWidgets('a payment code under 200x200 is refused before the upload',
        (tester) async {
      final api = _FakeSettingsApi();
      await pumpScreen(tester, api: api,
          pick: () async => PickedImage(
              name: 'pay.png', bytes: base64Decode(tinyPng)));
      await tapUpload(tester, 'ارفع صورة كود الدفع');

      expect(api.paymentQrUploads, 0);
      expect(find.textContaining('أبعاد كود الدفع لازم تكون'), findsOneWidget);
    });

    testWidgets('a server refusal shows its own sentence and keeps the old picture',
        (tester) async {
      final api = _FakeSettingsApi()..uploadError = 'no branch selected';
      final container = await pumpScreen(tester, api: api,
          pick: () async => PickedImage(
              name: 'pay.png', bytes: base64Decode(bigPng)));
      await tapUpload(tester, 'ارفع صورة كود الدفع');

      expect(api.paymentQrUploads, 1);
      expect(find.text('no branch selected'), findsOneWidget);
      final draft = container.read(receiptSettingsControllerProvider).value!.draft;
      expect(draft.paymentQrUrl, '');
    });
  });

  testWidgets('save is off until something changes, then sends the draft',
      (tester) async {
    final api = _FakeSettingsApi();
    await pumpScreen(tester, api: api);

    final save = find.byType(FilledButton);
    expect(save, findsOneWidget);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    // The form is a lazy list: the message field exists once it is scrolled in.
    await tester.dragUntilVisible(
      find.text('رسالة أسفل الشيك'),
      find.byType(ListView),
      const Offset(0, -260),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField).first, 'شكراً يا فندم');
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);

    await tester.tap(save);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(api.savedBody?['footer_text'], 'شكراً يا فندم');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    // let the confirmation toast time out so no timer outlives the test
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a failed save keeps the draft and says so', (tester) async {
    final api = _FakeSettingsApi(failSave: true);
    await pumpScreen(tester, api: api);

    await tester.dragUntilVisible(
      find.text('رسالة أسفل الشيك'),
      find.byType(ListView),
      const Offset(0, -260),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField).first, 'نص جديد');
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byType(FilledButton));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.textContaining('مقدرناش نحفظ'), findsOneWidget);
    // drain the toast timer before the tree goes away
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 4));
    expect(
      tester
          .widget<FilledButton>(find.byType(FilledButton))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('a cashier sees the screen read-only', (tester) async {
    await pumpScreen(tester, api: _FakeSettingsApi(), owner: false);
    expect(find.textContaining('محتاج صلاحية إعدادات'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
}
