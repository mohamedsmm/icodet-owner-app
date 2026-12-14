import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../api/license_api.dart';
import '../../../api/result.dart';
import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import 'package:owner/api/models/license.dart';

/// The subscription card: package, state, remaining days and usage.
///
/// `GET /owner/license`. Renewal happens on the web dashboard, so the screen
/// only explains where to renew; it never charges anything.
class LicenseScreen extends ConsumerStatefulWidget {
  const LicenseScreen({super.key});

  @override
  ConsumerState<LicenseScreen> createState() => _LicenseScreenState();
}

class _LicenseScreenState extends ConsumerState<LicenseScreen> {
  License? _license;
  bool _loading = true;
  bool _mocked = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Wait for the session so the request carries the token.
      await ref.read(authControllerProvider.future);
      if (!mounted) return;
      final l10n = context.l10n;
      final result = await ref.read(licenseApiProvider).load(
            networkMessage: l10n.errNetwork,
            genericMessage: l10n.errGeneric,
            codes: {
              'plan_expired': l10n.licenseLockedPlan,
              'account_suspended': l10n.licenseLockedAccount,
            },
          );
      if (!mounted) return;
      switch (result) {
        case ApiOk<LicenseLoaded>(:final value):
          setState(() {
            _license = value.license;
            _mocked = value.mocked;
            _loading = false;
          });
        case ApiFailure<LicenseLoaded>(:final message):
          setState(() {
            _loading = false;
            _error = message;
          });
      }
    } on Object catch (error, stack) {
      debugPrint('license load failed: $error\n$stack');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.l10n.settingsLoadFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final license = _license;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: p.brand,
          onRefresh: _load,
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
                    child: Text(l10n.licenseTitle,
                        style: context.texts.headlineSmall),
                  ),
                  if (_mocked)
                    AppChip(
                      label: l10n.mockDataBadge,
                      background: p.warnBg,
                      foreground: p.warnText,
                    ),
                ],
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 16),
                  child: SkeletonBox(height: 220),
                )
              else if (_error != null)
                AppErrorCard(
                  title: _error!,
                  retryLabel: l10n.retry,
                  onRetry: _load,
                )
              else if (license != null) ...[
                ..._cards(context, license),
                const SizedBox(height: 12),
                Text(l10n.licenseRenew, style: context.texts.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _cards(BuildContext context, License license) {
    final l10n = context.l10n;
    final p = context.palette;
    final now = ref.read(apiClientProvider).serverNow;
    final days = license.expiresAt?.difference(now).inDays;

    final (stateLabel, stateBg, stateFg) = switch (license.state) {
      'locked' => (l10n.licenseStateLocked, p.badBg, p.badText),
      'grace' => (l10n.licenseStateGrace, p.warnBg, p.warnText),
      'expiring_soon' => (l10n.licenseStateExpiring, p.warnBg, p.warnText),
      _ => (l10n.licenseStateActive, p.okBg, p.okText),
    };

    return [
      AppCard(
        margin: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        license.package.isEmpty ? '—' : license.package,
                        style: context.texts.headlineSmall,
                      ),
                      Text(_packageType(l10n, license.packageType),
                          style: context.texts.bodySmall),
                    ],
                  ),
                ),
                AppChip(
                  label: stateLabel,
                  background: stateBg,
                  foreground: stateFg,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: p.line, height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.event_outlined, size: 17, color: p.t2),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    license.expiresAt == null
                        ? l10n.licenseNoExpiry
                        : '${l10n.licenseExpires} '
                            '${_date(context, license.expiresAt!)}',
                    style: context.texts.bodyMedium,
                  ),
                ),
                if (days != null)
                  Text(
                    days < 0
                        ? l10n.licenseDaysOverdue(-days)
                        : days == 0
                            ? l10n.licenseEndsToday
                            : l10n.licenseDaysLeft(days),
                    style: context.texts.labelMedium?.copyWith(
                      color: days <= 7 ? p.bad : p.brandDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            if (license.graceDays > 0 && (license.isGrace || license.isLocked))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.licenseGrace(license.graceDays),
                  style: context.texts.bodySmall,
                ),
              ),
          ],
        ),
      ),
      if (license.isLocked || license.isGrace)
        Padding(
          padding: const EdgeInsets.only(top: AppSizes.cardGap),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: license.isLocked ? p.badBg : p.warnBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusCard),
              border: Border.all(
                  color: license.isLocked ? p.bad : p.warn, width: 0.6),
            ),
            child: Row(
              children: [
                Icon(Icons.lock_clock_outlined,
                    size: 18,
                    color: license.isLocked ? p.badText : p.warnText),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    license.isLocked
                        ? _lockedLabel(l10n, license.lockedReason)
                        : l10n.licenseGraceBody,
                    style: context.texts.bodyMedium?.copyWith(
                      color: license.isLocked ? p.badText : p.warnText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      AppCard(
        margin: const EdgeInsets.only(top: AppSizes.cardGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.licenseUsage, style: context.texts.titleMedium),
            const SizedBox(height: 10),
            _usageRow(l10n.licenseBranches, '${license.branches}'),
            _usageRow(
              l10n.licenseDevices,
              license.hasLimit
                  ? '${license.devices} / ${license.devicesLimit}'
                  : '${license.devices} · ${l10n.licenseNoLimit}',
            ),
            if (license.hasLimit) ...[
              const SizedBox(height: 6),
              AppProgressBar(
                value: license.devices / license.devicesLimit!,
                color: license.devices >= license.devicesLimit! ? p.bad : p.brand,
              ),
            ],
            const SizedBox(height: 10),
            _usageRow(l10n.licenseStaff, '${license.staff}'),
          ],
        ),
      ),
      AppCard(
        margin: const EdgeInsets.only(top: AppSizes.cardGap),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l10n.licenseMode,
                        style: context.texts.titleMedium),
                  ),
                  AppChip(
                    label: license.mode == 'offline'
                        ? l10n.licenseModeOffline
                        : l10n.licenseModeOnline,
                    background: license.mode == 'offline' ? p.warnBg : p.okBg,
                    foreground:
                        license.mode == 'offline' ? p.warnText : p.okText,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l10n.licensePos,
                        style: context.texts.titleMedium),
                  ),
                  AppChip(
                    label: license.posEnabled
                        ? l10n.licensePosOn
                        : l10n.licensePosOff,
                    background: license.posEnabled ? p.okBg : p.badBg,
                    foreground:
                        license.posEnabled ? p.okText : p.badText,
                  ),
                ],
              ),
            ),
            if (license.restaurantStatus != null &&
                license.restaurantStatus!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(l10n.licenseRestaurantStatus,
                          style: context.texts.titleMedium),
                    ),
                    Text(_restaurantStatus(l10n, license.restaurantStatus!),
                        style: context.texts.bodyMedium),
                  ],
                ),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _usageRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.texts.bodyMedium)),
          // Counts read left to right, so "4 / 6" keeps its order in RTL.
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: context.texts.titleMedium,
          ),
        ],
      ),
    );
  }

  String _packageType(AppL10n l10n, String value) => switch (value) {
        'monthly' => l10n.licenseMonthly,
        'yearly' => l10n.licenseYearly,
        _ => value,
      };

  String _lockedLabel(AppL10n l10n, String? reason) => switch (reason) {
        'account_suspended' => l10n.licenseLockedAccount,
        'plan_expired' => l10n.licenseLockedPlan,
        _ => l10n.licenseStateLocked,
      };

  String _restaurantStatus(AppL10n l10n, String value) => switch (value) {
        'active' => l10n.licenseStateActive,
        'suspended' => l10n.licenseStateLocked,
        'inactive' => l10n.licensePosOff,
        _ => value,
      };

  /// "31 ديسمبر 2026" without pulling in locale data.
  static String _date(BuildContext context, DateTime value) {
    final local = value.toLocal();
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final months = isArabic
        ? const [
            'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
            'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
          ]
        : const [
            'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
            'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
          ];
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }
}
