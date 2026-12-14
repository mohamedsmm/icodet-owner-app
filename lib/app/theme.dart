import 'package:material_ui/material_ui.dart';

import '../core/ui/tokens.dart';

const String kFontFamily = 'IBMPlexSansArabic';

/// Text sizes from FLUTTER.md. No 700 weight anywhere.
TextTheme buildTextTheme(AppPalette p, double scale) {
  TextStyle s(double size, FontWeight weight, Color color) => TextStyle(
        fontFamily: kFontFamily,
        fontSize: size * scale,
        fontWeight: weight,
        color: color,
        height: 1.45,
      );

  return TextTheme(
    displayLarge: s(31, FontWeight.w600, p.t1),
    displayMedium: s(24, FontWeight.w600, p.t1),
    headlineMedium: s(22, FontWeight.w600, p.t1),
    headlineSmall: s(19, FontWeight.w600, p.t1),
    titleLarge: s(16, FontWeight.w600, p.t1),
    titleMedium: s(14, FontWeight.w600, p.t1),
    titleSmall: s(16, FontWeight.w600, p.t1),
    bodyLarge: s(14.5, FontWeight.w400, p.t1),
    bodyMedium: s(13.5, FontWeight.w400, p.t1),
    bodySmall: s(12.5, FontWeight.w400, p.t2),
    labelLarge: s(14, FontWeight.w600, p.t1),
    labelMedium: s(13, FontWeight.w500, p.t2),
    labelSmall: s(11.5, FontWeight.w500, p.t2),
  );
}

ThemeData buildTheme(AppPalette p, {double scale = 1}) {
  final text = buildTextTheme(p, scale);
  final scheme = ColorScheme(
    brightness: p.isDark ? Brightness.dark : Brightness.light,
    primary: p.brand,
    onPrimary: Colors.white,
    secondary: p.brandDark,
    onSecondary: Colors.white,
    error: p.bad,
    onError: Colors.white,
    surface: p.card,
    onSurface: p.t1,
    surfaceContainerHighest: p.soft,
    outline: p.line,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: kFontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.card,
    canvasColor: p.card,
    textTheme: text,
    extensions: [PaletteTheme(p), TypeScaleTheme(scale)],
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    dividerColor: p.line,
    appBarTheme: AppBarTheme(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: text.headlineSmall,
      iconTheme: IconThemeData(color: p.t1),
    ),
    iconTheme: IconThemeData(color: p.t2, size: 22),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.soft,
      hintStyle: text.bodySmall?.copyWith(color: p.t2.withValues(alpha: .8)),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusField),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusField),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusField),
        borderSide: BorderSide(color: p.brand, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusField),
        borderSide: BorderSide(color: p.bad),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.raised,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppSizes.radiusSheet),
          topRight: Radius.circular(AppSizes.radiusSheet),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: const Color(0xFF0F172A),
      contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.brand),
  );
}
