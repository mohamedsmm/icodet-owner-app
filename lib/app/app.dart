import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/notifications/notification_bootstrap.dart';
import '../core/ui/app_settings.dart';
import '../core/ui/tokens.dart';
import 'router.dart';
import 'theme.dart';

class OwnerApp extends ConsumerWidget {
  const OwnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final scale = settings.largeFont ? 1.12 : 1.0;

    return NotificationBootstrap(
      child: MaterialApp.router(
      title: 'iCodet Owner',
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      locale: settings.locale,
      supportedLocales: AppL10n.supportedLocales,
      localizationsDelegates: AppL10n.localizationsDelegates,
      theme: buildTheme(AppPalette.light, scale: scale),
      darkTheme: buildTheme(AppPalette.dark, scale: scale),
        themeMode: settings.themeMode,
      ),
    );
  }
}
