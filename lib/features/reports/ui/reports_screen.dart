import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/money.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import 'package:owner/features/home/controllers/branches_controller.dart';
import '../controllers/report_sections_controller.dart';
import '../data/report_export.dart';
import '../controllers/sales_report_controller.dart';
import 'package:owner/api/models/sales_report.dart';
import 'report_sections.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final period = ref.watch(selectedPeriodProvider);
    final section = ref.watch(selectedSectionProvider);
    final selectedBranch = ref.watch(selectedBranchProvider);
    final async = ref.watch(salesReportControllerProvider);

    final branchName =
        ref.watch(selectedBranchNameProvider) ?? l10n.allBranches;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(salesReportControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding, 6, AppSizes.pagePadding, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.tabReports,
                        style: context.texts.headlineSmall),
                  ),
                  GestureDetector(
                    onTap: () async {
                      // The sheet loads the branches itself, so a tap always
                      // answers: a list, a spinner, or an error with retry. It
                      // used to return silently when the session held none.
                      final result = await showBranchSheet(
                        context: context,
                        ref: ref,
                        selectedId: selectedBranch,
                        allLabel: l10n.allBranches,
                        title: l10n.switchBranch,
                        cancelLabel: l10n.cancel,
                      );
                      if (result == null) return;
                      // -1 is the "all branches" row.
                      await ref
                          .read(selectedBranchProvider.notifier)
                          .select(result == -1 ? null : result);
                    },
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: p.soft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.line),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.storefront_outlined, size: 15, color: p.t2),
                          const SizedBox(width: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 110),
                            child: Text(
                              branchName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.texts.labelMedium
                                  ?.copyWith(color: p.t1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _export(context, ref, section),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: p.raised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.line),
                      ),
                      child: Icon(Icons.download_outlined, size: 18, color: p.t1),
                    ),
                  ),
                ],
              ),
              SegmentedPicker<String>(
                options: [
                  (value: 'day', label: l10n.periodDay),
                  (value: 'week', label: l10n.periodWeek),
                  (value: 'month', label: l10n.periodMonth),
                ],
                value: period,
                onChanged: (value) =>
                    ref.read(selectedPeriodProvider.notifier).select(value),
              ),
              ChipsRow(
                labels: [
                  l10n.sectionSales,
                  l10n.sectionItems,
                  l10n.sectionStaff,
                  l10n.sectionHours,
                ],
                selected: switch (section) {
                  'items' => l10n.sectionItems,
                  'staff' => l10n.sectionStaff,
                  'hours' => l10n.sectionHours,
                  _ => l10n.sectionSales,
                },
                onSelected: (label) {
                  final value = label == l10n.sectionItems
                      ? 'items'
                      : label == l10n.sectionStaff
                          ? 'staff'
                          : label == l10n.sectionHours
                              ? 'hours'
                              : 'sales';
                  ref.read(selectedSectionProvider.notifier).select(value);
                },
              ),
              ...switch (section) {
                'items' => const [SizedBox(height: 6), ItemsSection()],
                'staff' => const [SizedBox(height: 6), StaffSection()],
                'hours' => const [SizedBox(height: 6), HoursSection()],
                _ => switch (async) {
                AsyncData(:final value) => _salesSection(context, value),
                AsyncError() => [
                    EmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: l10n.toastFailed,
                      color: p.bad,
                    )
                  ],
                _ => [
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: SkeletonBox(height: 120),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: SkeletonBox(height: 180),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: SkeletonBox(height: 140),
                    ),
                  ],
                },
              },
            ],
          ),
        ),
      ),
    );
  }

  /// Exports what is on screen as CSV through the share sheet.
  Future<void> _export(
      BuildContext context, WidgetRef ref, String section) async {
    final l10n = context.l10n;
    final period = ref.read(selectedPeriodProvider);
    final branch = ref.read(selectedBranchProvider);
    final session = ref.read(sessionProvider);
    final branchName = branch == null
        ? l10n.allBranches
        : session?.branches
                .where((item) => item.id == branch)
                .map((item) => item.name)
                .firstOrNull ??
            l10n.allBranches;
    try {
      await ReportExport.shareCsv(
        section: section,
        period: period,
        branchName: branchName,
        notAvailable: l10n.notAvailable,
        currency: l10n.currency,
        sales: ref.read(salesReportControllerProvider).value?.report,
        items: ref.read(itemsReportControllerProvider).value?.report,
        staff: ref.read(staffReportControllerProvider).value?.report,
        hours: ref.read(hoursReportControllerProvider).value?.report,
      );
    } on Object catch (error) {
      debugPrint('report export failed: $error');
      if (context.mounted) AppToast.show(context, l10n.toastFailed);
    }
  }

  List<Widget> _salesSection(BuildContext context, SalesReportState state) {
    final l10n = context.l10n;
    final p = context.palette;
    final report = state.report;
    final summary = report.summary;
    final previous = report.previous;
    final netChange = changePct(summary.net.piastres, previous.net.piastres);

    Widget stat(String label, String value, double? change) => Expanded(
          child: ReportStatTile(
            label: label,
            value: value,
            changePct: change,
          ),
        );

    return [
      if (state.mocked)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppChip(
              label: l10n.mockDataBadge,
              background: p.warnBg,
              foreground: p.warnText,
              icon: Icons.science_outlined,
            ),
          ),
        ),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.reportNetSales, style: context.texts.bodySmall),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                MoneyText(
                  amount: summary.net,
                  currency: l10n.currency,
                  style: context.texts.displayLarge,
                  currencyStyle: context.texts.bodySmall,
                ),
                const Spacer(),
                if (netChange == null)
                  Text(l10n.reportNoPrevious, style: context.texts.bodySmall)
                else
                  AppChip(
                    label: l10n.reportVsPrevious(formatPercent(netChange.abs())),
                    background: netChange >= 0 ? p.okBg : p.badBg,
                    foreground: netChange >= 0 ? p.okText : p.badText,
                    icon: netChange >= 0
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _CompareChart(series: report.series),
            const SizedBox(height: 6),
            Row(
              children: [
                _Legend(color: p.brand, label: l10n.currentPeriod),
                const SizedBox(width: 12),
                _Legend(color: p.ghost, label: l10n.previousPeriod),
              ],
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: AppSizes.cardGap),
        child: Row(
          children: [
            stat(l10n.statOrders, '${summary.orders}',
                changePct(summary.orders, previous.orders)),
            const SizedBox(width: 8),
            stat(
              l10n.statAvgTicket,
              summary.avgTicket.formatted,
              changePct(summary.avgTicket.piastres, previous.avgTicket.piastres),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            stat(l10n.statDiscounts, summary.discounts.formatted,
                changePct(summary.discounts.piastres, previous.discounts.piastres)),
            const SizedBox(width: 8),
            stat(l10n.statRefunds, summary.refunds.formatted,
                changePct(summary.refunds.piastres, previous.refunds.piastres)),
            const SizedBox(width: 8),
            stat(l10n.statTax, summary.tax.formatted, null),
          ],
        ),
      ),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.grossToNet, style: context.texts.titleMedium),
            const SizedBox(height: 6),
            _BreakdownRow(label: l10n.labelGross, amount: summary.gross),
            _BreakdownRow(
              label: l10n.labelDiscounts,
              amount: summary.discounts,
              negative: true,
            ),
            _BreakdownRow(
              label: l10n.labelRefunds,
              amount: summary.refunds,
              negative: true,
            ),
            const Divider(height: 16),
            _BreakdownRow(
              label: l10n.labelNet,
              amount: summary.net,
              bold: true,
            ),
            _BreakdownRow(
              label: l10n.labelTax,
              amount: summary.tax,
              negative: true,
            ),
          ],
        ),
      ),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.orderTypes, style: context.texts.titleMedium),
            const SizedBox(height: 8),
            for (final row in report.orderTypes)
              _SplitBar(
                label: switch (row.key) {
                  'dine_in' => l10n.orderTypeDineIn,
                  'takeaway' => l10n.orderTypeTakeaway,
                  'delivery' => l10n.orderTypeDelivery,
                  'apps' => l10n.orderTypeApps,
                  _ => row.key,
                },
                pct: row.pct,
                amount: row.sales,
              ),
            const SizedBox(height: 12),
            Text(l10n.paymentMethods, style: context.texts.titleMedium),
            const SizedBox(height: 8),
            for (final row in report.paymentMethods)
              _SplitBar(
                label: switch (row.key) {
                  'cash' => l10n.payCash,
                  'card' => l10n.payCard,
                  'wallet' => l10n.payWallet,
                  _ => row.key,
                },
                pct: row.pct,
                amount: row.sales,
              ),
          ],
        ),
      ),
      if (report.branches.length > 1)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.branchCompare, style: context.texts.titleMedium),
              const SizedBox(height: 4),
              for (final branch in report.branches)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(branch.name,
                            style: context.texts.bodyMedium),
                      ),
                      Text(
                        '${branch.sales.formatted} ${l10n.currency} · ',
                        style: context.texts.bodySmall,
                      ),
                      Text(
                        '${branch.deltaPct >= 0 ? '+' : ''}${formatPercent(branch.deltaPct)}%',
                        style: context.texts.bodySmall?.copyWith(
                          color: branch.deltaPct >= 0 ? p.ok : p.bad,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
    ];
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: context.texts.labelSmall),
      ],
    );
  }
}

/// Current period bars in front of the previous period's ghost bars.
class _CompareChart extends StatelessWidget {
  const _CompareChart({required this.series});

  final List<SeriesPoint> series;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (series.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(
          context.l10n.noData,
          textAlign: TextAlign.center,
          style: context.texts.bodySmall,
        ),
      );
    }
    final maxValue = series
        .map((point) => point.value.piastres > point.previous.piastres
            ? point.value.piastres
            : point.previous.piastres)
        .reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue <= 0 ? 1 : maxValue;

    return SizedBox(
      height: 140,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final point in series)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showPoint(context, point),
                child: Column(
                  children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        FractionallySizedBox(
                          heightFactor:
                              (point.previous.piastres / safeMax).clamp(.02, 1),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              color: p.ghost,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        FractionallySizedBox(
                          heightFactor:
                              (point.value.piastres / safeMax).clamp(.02, 1),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 11),
                            decoration: BoxDecoration(
                              color: p.brand,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(point.label, style: context.texts.labelSmall),
                ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Tapping a column explains that point: this period against the one before.
  void _showPoint(BuildContext context, SeriesPoint point) {
    final l10n = context.l10n;
    final p = context.palette;
    final change = point.previous.piastres <= 0
        ? null
        : changePct(point.value.piastres, point.previous.piastres);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.raised,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(point.label, style: context.texts.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.reportNetSales,
                        style: context.texts.bodyMedium),
                  ),
                  MoneyText(
                    amount: point.value,
                    currency: l10n.currency,
                    style: context.texts.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.previousPeriod,
                        style: context.texts.bodyMedium),
                  ),
                  MoneyText(
                    amount: point.previous,
                    currency: l10n.currency,
                    style: context.texts.bodyMedium?.copyWith(color: p.t2),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (change == null)
                Text(l10n.reportNoPrevious, style: context.texts.bodySmall)
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppChip(
                    label: l10n.reportVsPrevious(formatPercent(change)),
                    background: change >= 0 ? p.okBg : p.badBg,
                    foreground: change >= 0 ? p.okText : p.badText,
                    icon: change >= 0
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.label,
    required this.amount,
    this.negative = false,
    this.bold = false,
  });

  final String label;
  final Money? amount;
  final bool negative;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = bold
        ? context.texts.titleMedium
        : context.texts.bodyMedium;
    final value =
        amount == null ? '—' : '${negative ? '-' : ''}${amount!.formatted}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              value,
              style: style?.copyWith(color: amount == null ? p.t2 : p.t1),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitBar extends StatelessWidget {
  const _SplitBar({
    required this.label,
    required this.pct,
    required this.amount,
  });

  final String label;
  final double pct;
  final Money amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: context.texts.bodyMedium)),
              Text(
                '${formatPercent(pct)}% · ${amount.formatted}',
                style: context.texts.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 3),
          AppProgressBar(value: pct / 100, height: 5),
        ],
      ),
    );
  }
}
