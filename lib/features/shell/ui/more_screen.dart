import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final session = ref.watch(sessionProvider);
    final branches = session?.branches.length ?? 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding, 6, AppSizes.pagePadding, 24),
          children: [
            Text(l10n.tabMore, style: context.texts.headlineSmall),
            AppCard(
              margin: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.brand,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _initials(session?.userName ?? ''),
                      style: context.texts.titleMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(session?.userName ?? '',
                            style: context.texts.titleMedium),
                        Text(
                          session == null
                              ? ''
                              : '${session.isOwner ? 'صاحب المطعم' : 'مدير فرع'} · '
                                  '${session.restaurantName}'
                                  '${branches > 0 ? ' · $branches فروع' : ''}',
                          style: context.texts.bodySmall,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  if (session?.isDemo ?? false)
                    AppChip(
                      label: l10n.mockDataBadge,
                      background: p.warnBg,
                      foreground: p.warnText,
                    ),
                ],
              ),
            ),
            AppCard(
              margin: const EdgeInsets.only(top: AppSizes.cardGap),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  // A cashier signs in only to feed the call bridge: the rest of
                  // this menu belongs to the owner.
                  if (session?.isOwner ?? true) ...[
                    ListRow(
                      icon: Icons.point_of_sale_outlined,
                      title: 'الشيفتات والخزنة',
                      onTap: () => context.go('/more/shifts'),
                    ),
                    ListRow(
                      icon: Icons.badge_outlined,
                      title: 'الموظفين',
                      onTap: () => context.go('/more/staff'),
                    ),
                    ListRow(
                      icon: Icons.desktop_windows_outlined,
                      title: 'الأجهزة',
                      onTap: () => context.go('/more/devices'),
                    ),
                  ],
                  ListRow(
                    icon: Icons.phone_in_talk_outlined,
                    title: 'المكالمات',
                    onTap: () => context.go('/more/calls'),
                  ),
                  ListRow(
                    icon: Icons.settings_phone_outlined,
                    title: 'جسر المكالمات',
                    onTap: () => context.go('/more/calls/bridge'),
                  ),
                  if (session?.isOwner ?? true) ...[
                    ListRow(
                      icon: Icons.notifications_none_rounded,
                      title: 'الإشعارات',
                      onTap: () => context.go('/more/alerts'),
                    ),
                    ListRow(
                      icon: Icons.settings_outlined,
                      title: 'الإعدادات',
                      onTap: () => context.go('/more/settings'),
                    ),
                    ListRow(
                      icon: Icons.workspace_premium_outlined,
                      title: 'الاشتراك',
                      onTap: () => context.go('/more/license'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: AppSizes.heightButton,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final confirmed = await showConfirmSheet(
                    context: context,
                    title: 'تسجيل الخروج؟',
                    body: 'ستحتاج إلى إدخال بياناتك مرة أخرى.',
                    confirmLabel: 'خروج',
                    cancelLabel: l10n.cancel,
                  );
                  if (!confirmed) return;
                  await ref.read(authControllerProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
                icon: Icon(Icons.logout_rounded, size: 18, color: p.bad),
                label: Text(
                  'تسجيل الخروج',
                  style: context.texts.labelLarge?.copyWith(color: p.bad),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: p.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusField),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text('الإصدار 0.1.0', style: context.texts.labelSmall),
            ),
          ],
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '؟';
    if (parts.length == 1) return parts.first.characters.first;
    return '${parts.first.characters.first}${parts[1].characters.first}';
  }

}
