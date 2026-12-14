@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/app/theme.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/features/calls/ui/call_bridge_screen.dart';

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

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('net.icodet.owner/native'),
      (call) async {
        switch (call.method) {
          case 'callScreeningStatus':
            return true;
          case 'callQueue':
            return <String>[
              '{"number":"01000000001","direction":"in","started_at":"2026-12-14T13:05:00+02:00"}',
              '{"number":"01000000002","direction":"out","started_at":"2026-12-14T13:41:00+02:00"}',
            ];
          case 'callQueueCount':
            return 2;
        }
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('net.icodet.owner/native'),
      null,
    );
  });

  testWidgets('call bridge screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: AppL10n.supportedLocales,
          localizationsDelegates: AppL10n.localizationsDelegates,
          theme: buildTheme(AppPalette.light),
          home: const CallBridgeScreen(),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/call_bridge.png'),
    );
  });
}
