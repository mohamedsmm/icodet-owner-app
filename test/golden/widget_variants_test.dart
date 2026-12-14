@Tags(['golden'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/features/home/ui/widget_variants.dart';

/// Renders the three widget designs at the two sizes the launcher gives them.
///
/// A 4x2 widget is about 276x130 dp and a 2x2 about 130x130 dp on a phone.
/// Each PNG is written at 3x so it is a crisp copy of what the home screen
/// shows, in light and dark.

const _data = OwnerWidgetData(
  branch: 'مطعم الريف',
  amount: '48,250',
  currency: 'ج.م',
  orders: 186,
  deltaPct: 12,
  spark: [41, 52, 47, 63, 58, 71, 86],
  updatedLabel: 'آخر تحديث 9:20 ص',
  targetPct: 0.68,
);

Future<void> _loadFonts() async {
  final loader = FontLoader('IBMPlexSansArabic');
  for (final file in [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
  ]) {
    loader.addFont(
        Future.value(ByteData.sublistView(File(file).readAsBytesSync())));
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

Future<void> _render(
  WidgetTester tester, {
  required OwnerWidgetStyle style,
  required String name,
  required bool dark,
  required bool compact,
}) async {
  final size = compact ? const Size(130, 130) : const Size(276, 130);
  final key = GlobalKey();

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'IBMPlexSansArabic'),
      home: Scaffold(
        backgroundColor: dark ? const Color(0xFF0B1220) : const Color(0xFFFFFFFF),
        body: Center(
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: RepaintBoundary(
              key: key,
              child: OwnerWidgetVariant(
                data: _data,
                style: style,
                dark: dark,
                compact: compact,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  final boundary =
      tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('test/golden/goldens/$name.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  const styles = {
    'widget_a_lightcard': OwnerWidgetStyle.lightCard,
    'widget_b_editorial': OwnerWidgetStyle.editorial,
    'widget_c_tinted': OwnerWidgetStyle.tinted,
  };

  for (final entry in styles.entries) {
    testWidgets('${entry.key} 4x2 light', (tester) async {
      await _render(tester,
          style: entry.value,
          name: '${entry.key}_4x2',
          dark: false,
          compact: false);
    });
    testWidgets('${entry.key} 2x2 light', (tester) async {
      await _render(tester,
          style: entry.value,
          name: '${entry.key}_2x2',
          dark: false,
          compact: true);
    });
    testWidgets('${entry.key} 4x2 dark', (tester) async {
      await _render(tester,
          style: entry.value,
          name: '${entry.key}_4x2_dark',
          dark: true,
          compact: false);
    });
    testWidgets('${entry.key} 2x2 dark', (tester) async {
      await _render(tester,
          style: entry.value,
          name: '${entry.key}_2x2_dark',
          dark: true,
          compact: true);
    });
  }
}
