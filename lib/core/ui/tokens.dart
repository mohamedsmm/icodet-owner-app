import 'package:material_ui/material_ui.dart';

/// Design tokens taken verbatim from design/owner-app-prototype.html.
@immutable
class AppPalette {
  const AppPalette({
    required this.card,
    required this.raised,
    required this.soft,
    required this.line,
    required this.t1,
    required this.t2,
    required this.brand,
    required this.brandDark,
    required this.brandLight,
    required this.ok,
    required this.okBg,
    required this.okText,
    required this.bad,
    required this.badBg,
    required this.badText,
    required this.warn,
    required this.warnBg,
    required this.warnText,
    required this.violet,
    required this.violetBg,
    required this.ghost,
    required this.isDark,
  });

  final Color card;
  final Color raised;
  final Color soft;
  final Color line;
  final Color t1;
  final Color t2;
  final Color brand;
  final Color brandDark;
  final Color brandLight;
  final Color ok;
  final Color okBg;
  final Color okText;
  final Color bad;
  final Color badBg;
  final Color badText;
  final Color warn;
  final Color warnBg;
  final Color warnText;
  final Color violet;
  final Color violetBg;
  final Color ghost;
  final bool isDark;

  static const light = AppPalette(
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFFFF),
    soft: Color(0xFFF3F8F7),
    line: Color(0xFFDCE7E8),
    t1: Color(0xFF163D46),
    t2: Color(0xFF51696F),
    brand: Color(0xFF087E8B),
    brandDark: Color(0xFF065F69),
    brandLight: Color(0xFFE0F2F3),
    ok: Color(0xFF16A34A),
    okBg: Color(0xFFDCFCE7),
    okText: Color(0xFF166534),
    bad: Color(0xFFDC2626),
    badBg: Color(0xFFFEE2E2),
    badText: Color(0xFF991B1B),
    warn: Color(0xFFB45309),
    warnBg: Color(0xFFFEF3C7),
    warnText: Color(0xFF92400E),
    violet: Color(0xFF5B21B6),
    violetBg: Color(0xFFEDE9FE),
    ghost: Color(0xFFD7E6E8),
    isDark: false,
  );

  static const dark = AppPalette(
    card: Color(0xFF0B1220),
    raised: Color(0xFF141D2E),
    soft: Color(0xFF111A2A),
    line: Color(0xFF24324A),
    t1: Color(0xFFE5EDF5),
    t2: Color(0xFF93A4B8),
    brand: Color(0xFF14A3B1),
    brandDark: Color(0xFF5FD3DE),
    brandLight: Color(0xFF0E3440),
    ok: Color(0xFF16A34A),
    okBg: Color(0xFF0F2E1D),
    okText: Color(0xFF86EFAC),
    bad: Color(0xFFDC2626),
    badBg: Color(0xFF3A1616),
    badText: Color(0xFFFCA5A5),
    warn: Color(0xFFB45309),
    warnBg: Color(0xFF3A2A0E),
    warnText: Color(0xFFFCD34D),
    violet: Color(0xFFC4B5FD),
    violetBg: Color(0xFF261B47),
    ghost: Color(0xFF22324A),
    isDark: true,
  );

  /// hero gradient: #065F69 -> #0A95A3 (135deg), same in both modes.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF065F69), Color(0xFF0A95A3)],
  );
}

class PaletteTheme extends ThemeExtension<PaletteTheme> {
  const PaletteTheme(this.palette);
  final AppPalette palette;

  @override
  PaletteTheme copyWith({AppPalette? palette}) =>
      PaletteTheme(palette ?? this.palette);

  @override
  PaletteTheme lerp(ThemeExtension<PaletteTheme>? other, double t) {
    if (other is! PaletteTheme) return this;
    return t < 0.5 ? this : other;
  }
}

/// Font size multiplier when the owner turns on the larger text setting.
class TypeScaleTheme extends ThemeExtension<TypeScaleTheme> {
  const TypeScaleTheme(this.scale);
  final double scale;

  @override
  TypeScaleTheme copyWith({double? scale}) => TypeScaleTheme(scale ?? this.scale);

  @override
  TypeScaleTheme lerp(ThemeExtension<TypeScaleTheme>? other, double t) {
    if (other is! TypeScaleTheme) return this;
    return TypeScaleTheme(scale + (other.scale - scale) * t);
  }
}

class AppSizes {
  static const radiusCard = 18.0;
  static const radiusField = 12.0;
  static const radiusSheet = 26.0;
  static const heightButton = 44.0;
  static const heightButtonSmall = 34.0;
  static const heightField = 44.0;
  static const pagePadding = 16.0;
  static const cardGap = 12.0;
}

class AppDurations {
  static const sheet = Duration(milliseconds: 250);
  static const cardOut = Duration(milliseconds: 250);
  static const toast = Duration(milliseconds: 2600);
  static const banner = Duration(seconds: 8);
}

extension AppThemeX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<PaletteTheme>()?.palette ?? AppPalette.light;

  double get typeScale => Theme.of(this).extension<TypeScaleTheme>()?.scale ?? 1;

  /// Scaled font size for the few places that need an explicit size.
  double fs(double base) => base * typeScale;

  TextTheme get texts => Theme.of(this).textTheme;
}
