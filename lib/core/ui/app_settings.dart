import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';

class AppSettings {
  const AppSettings({
    this.darkMode = false,
    this.largeFont = false,
    this.languageCode = 'ar',
  });

  final bool darkMode;
  final bool largeFont;
  final String languageCode;

  bool get isArabic => languageCode == 'ar';
  ThemeMode get themeMode => darkMode ? ThemeMode.dark : ThemeMode.light;
  Locale get locale => Locale(languageCode);

  AppSettings copyWith({bool? darkMode, bool? largeFont, String? languageCode}) =>
      AppSettings(
        darkMode: darkMode ?? this.darkMode,
        largeFont: largeFont ?? this.largeFont,
        languageCode: languageCode ?? this.languageCode,
      );
}

class AppSettingsController extends Notifier<AppSettings> {
  static const _key = 'app_settings';

  @override
  AppSettings build() {
    final cached = ref.read(offlineCacheProvider).read(_key);
    if (cached == null) return const AppSettings();
    return AppSettings(
      darkMode: cached.json['dark'] == true,
      largeFont: cached.json['big'] == true,
      languageCode: (cached.json['lang'] ?? 'ar').toString(),
    );
  }

  Future<void> setDarkMode(bool value) => _save(state.copyWith(darkMode: value));

  Future<void> setLargeFont(bool value) =>
      _save(state.copyWith(largeFont: value));

  Future<void> setLanguage(String code) =>
      _save(state.copyWith(languageCode: code));

  Future<void> _save(AppSettings next) async {
    state = next;
    await ref.read(offlineCacheProvider).write(
      _key,
      {
        'dark': next.darkMode,
        'big': next.largeFont,
        'lang': next.languageCode,
      },
      DateTime.now(),
    );
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
        AppSettingsController.new);
