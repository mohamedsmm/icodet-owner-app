import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/ui/app_settings.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../../home/ui/owner_widget_sheet.dart';
import '../../tour/tour_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final settings = ref.watch(appSettingsProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding, 6, AppSizes.pagePadding, 24),
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => context.go('/more'),
                  child: Container(
                    width: 38,
                    height: 38,
                    margin: const EdgeInsetsDirectional.only(end: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: p.line),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.arrow_forward, size: 19, color: p.t1, textDirection: TextDirection.ltr),
                  ),
                ),
                Expanded(
                  child: Text(l10n.settingsTitle,
                      style: context.texts.headlineSmall),
                ),
              ],
            ),
            AppCard(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  ListRow(
                    icon: Icons.fact_check_outlined,
                    title: l10n.settingsApprovals,
                    onTap: () => context.go('/more/settings/approvals'),
                  ),
                  ListRow(
                    icon: Icons.point_of_sale_outlined,
                    title: l10n.settingsCash,
                    onTap: () => context.go('/more/settings/cash'),
                  ),
                  ListRow(
                    icon: Icons.notifications_none_rounded,
                    title: l10n.settingsNotifications,
                    onTap: () => context.go('/more/settings/notifications'),
                  ),
                ],
              ),
            ),
            AppCard(
              margin: const EdgeInsets.only(top: AppSizes.cardGap),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  ListRow(
                    icon: Icons.storefront_outlined,
                    title: l10n.settingsRestaurant,
                    onTap: () => context.go('/more/settings/restaurant'),
                  ),
                  ListRow(
                    icon: Icons.receipt_long_outlined,
                    title: 'إعدادات الشيك',
                    onTap: () => context.go('/more/settings/receipt'),
                  ),
                  ListRow(
                    icon: Icons.widgets_outlined,
                    title: l10n.widgetTitle,
                    onTap: () => OwnerWidgetSheet.show(context),
                  ),
                  ListRow(
                    icon: Icons.lock_outline_rounded,
                    title: l10n.settingsSecurity,
                    onTap: () => context.go('/more/settings/security'),
                  ),
                  ListRow(
                    icon: Icons.help_outline_rounded,
                    title: 'إعادة الشرح',
                    onTap: () async {
                      await ref.read(tourSeenProvider.notifier).reset();
                      if (!context.mounted) return;
                      ref.read(tourControllerProvider.notifier).start();
                      context.go('/today');
                    },
                  ),
                ],
              ),
            ),
            AppCard(
              margin: const EdgeInsets.only(top: AppSizes.cardGap),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  _ToggleRow(
                    label: 'الوضع الليلي',
                    value: settings.darkMode,
                    onChanged: (value) =>
                        ref.read(appSettingsProvider.notifier).setDarkMode(value),
                  ),
                  _ToggleRow(
                    label: 'الخط الأكبر',
                    value: settings.largeFont,
                    onChanged: (value) => ref
                        .read(appSettingsProvider.notifier)
                        .setLargeFont(value),
                  ),
                  _ToggleRow(
                    label: 'الإنجليزية',
                    value: !settings.isArabic,
                    onChanged: (value) => ref
                        .read(appSettingsProvider.notifier)
                        .setLanguage(value ? 'en' : 'ar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.texts.titleMedium)),
          AppSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
