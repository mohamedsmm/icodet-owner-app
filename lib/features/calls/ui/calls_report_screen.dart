import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/native/device_actions.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import 'package:owner/api/models/calls_report.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/result.dart';
import '../controllers/calls_controller.dart';
import 'calls_day_chart.dart';
import 'calls_range_sheet.dart';

/// The calls report: what came in, who answered, and what was missed.
///
/// Fed by the calls phone through `GET /owner/reports/calls`. Until that
/// endpoint answers the screen shows its empty state or the error card, never
/// invented numbers.
class CallsReportScreen extends ConsumerWidget {
  const CallsReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(callsControllerProvider);
    final period = ref.watch(callsPeriodProvider);
    final range = ref.watch(callsRangeProvider);
    final session = ref.watch(sessionProvider);
    final selectedBranch = ref.watch(selectedBranchProvider);
    final branches = session?.branches ?? const <Branch>[];

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: p.brand,
          onRefresh: () =>
              ref.read(callsControllerProvider.notifier).refresh(),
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
                      child: Icon(Icons.arrow_forward,
                          size: 19,
                          color: p.t1,
                          textDirection: TextDirection.ltr),
                    ),
                  ),
                  Expanded(
                    child: Text('المكالمات', style: context.texts.headlineSmall),
                  ),
                  if (branches.isNotEmpty)
                    GestureDetector(
                      onTap: () async {
                        final result = await showBranchPicker(
                          context: context,
                          branches: branches,
                          selectedId: selectedBranch,
                          allLabel: l10n.allBranches,
                          title: l10n.switchBranch,
                          cancelLabel: l10n.cancel,
                        );
                        if (result == null) return;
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
                            Icon(Icons.storefront_outlined,
                                size: 15, color: p.t2),
                            const SizedBox(width: 5),
                            Text(
                              _branchLabel(l10n, branches, selectedBranch),
                              style: context.texts.labelSmall,
                            ),
                            const SizedBox(width: 2),
                            Icon(Icons.expand_more_rounded,
                                size: 16, color: p.t2),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              SegmentedPicker<String>(
                options: [
                  (value: 'today', label: l10n.periodDay),
                  (value: 'yesterday', label: 'أمس'),
                  (value: 'week', label: l10n.periodWeek),
                  (value: 'month', label: l10n.periodMonth),
                  (value: 'custom', label: 'مخصص'),
                ],
                value: period,
                onChanged: (value) {
                  if (value != 'custom') {
                    ref.read(callsPeriodProvider.notifier).select(value);
                    return;
                  }
                  // Custom opens its sheet; the period only switches once a
                  // valid range comes back, so a cancel leaves the screen be.
                  _openRangeSheet(context, ref);
                },
              ),
              if (period == 'custom' && range != null) ...[
                const SizedBox(height: 8),
                CallsRangeChip(
                  range: range,
                  onEdit: () => _openRangeSheet(context, ref),
                  onClear: () {
                    ref.read(callsRangeProvider.notifier).clear();
                    ref.read(callsPeriodProvider.notifier).select('week');
                  },
                ),
              ],
              const SizedBox(height: 12),
              ...switch (async) {
                AsyncData(:final value) => _body(context, value),
                AsyncError(:final error) => [
                    AppErrorCard(
                      title: 'تعذر تحميل المكالمات',
                      message: switch (error) {
                        ApiMessage(:final message) => message,
                        _ => l10n.errGeneric,
                      },
                      retryLabel: l10n.retry,
                      onRetry: () =>
                          ref.read(callsControllerProvider.notifier).refresh(),
                    ),
                  ],
                _ => [
                    AppCard(
                      child: Column(
                        children: const [
                          SkeletonBox(height: 18),
                          SizedBox(height: 10),
                          SkeletonBox(height: 18),
                          SizedBox(height: 10),
                          SkeletonBox(height: 18),
                        ],
                      ),
                    ),
                  ],
              },
            ],
          ),
        ),
      ),
    );
  }

  /// «من 8/12 لـ 14/12» for the empty notice, so the owner can see which
  /// period came back empty.
  static String _periodLine(CallsPeriodRange period) {
    final from = period.from;
    final to = period.to;
    if (from == null || to == null) return 'مفيش مكالمة متسجلة على الفرع.';
    final start = '\u2066${from.day}/${from.month}\u2069';
    final end = '\u2066${to.day}/${to.month}\u2069';
    if (from.year == to.year && from.month == to.month && from.day == to.day) {
      return 'مفيش مكالمة متسجلة يوم $start.';
    }
    return 'من $start لـ $end مفيش مكالمة متسجلة على الفرع.';
  }

  String _branchLabel(AppL10n l10n, List<Branch> branches, int? selected) {
    if (selected == null) return l10n.allBranches;
    for (final branch in branches) {
      if (branch.id == selected) return branch.name;
    }
    return l10n.allBranches;
  }

  List<Widget> _body(BuildContext context, CallsReport report) {
    final p = context.palette;
    final summary = report.summary;
    // Nothing came in and nobody was called: the numbers are real zeros, so
    // they stay, and the chart and the tables give way to one clear line
    // instead of a flat graph that reads as broken.
    final noCalls =
        !summary.hasCalls && report.staff.isEmpty && report.missed.isEmpty;
    final hoursTotal = report.hours.fold(0, (sum, value) => sum + value);
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.call_received_rounded, size: 18, color: p.brand),
                const SizedBox(width: 6),
                Text('المكالمات الواردة', style: context.texts.titleMedium),
                const Spacer(),
                Text(
                  '\u2066${summary.incoming}\u2069',
                  style:
                      context.texts.headlineSmall?.copyWith(color: p.brandDark),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.55,
              children: [
                _tile(context, 'تم الرد', summary.answered),
                _tile(context, 'فائتة', summary.missed),
                _tile(context, 'صادرة', summary.outgoing),
                _tile(context, 'عملاء معروفون', summary.knownCustomers),
                _tile(context, 'أرقام جديدة', summary.newNumbers),
                _tile(context, 'تحولت لطلبات', summary.becameOrders),
                if (summary.avgAnsweredSeconds > 0)
                  _tile(context, 'مدة المكالمة',
                      _duration(summary.avgAnsweredSeconds)),
                if (summary.missedNotCalledBack > 0)
                  _tile(context, 'بدون متابعة', summary.missedNotCalledBack),
                if (summary.unknown > 0)
                  _tile(context, 'غير معروفة', summary.unknown),
              ],
            ),
          ],
        ),
      ),
      if (noCalls)
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          child: EmptyState(
            icon: Icons.phone_missed_outlined,
            title: 'مفيش مكالمات في الفترة دي',
            subtitle: _periodLine(report.period),
            color: p.t2,
          ),
        ),
      if (!noCalls && report.filledSeries.length > 1)
        CallsDayChart(buckets: callsBuckets(report.filledSeries)),
      if (!noCalls && report.hours.length == 24 && hoursTotal > 0)
        _chartCard(
          context,
          title: 'المكالمات بالساعة',
          values: report.hours.map((value) => value.toDouble()).toList(),
          leading: '12 ص',
          middle: '12 م',
          trailing: '11 م',
        ),
      if (!noCalls && report.staff.isNotEmpty)
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (final row in report.staff) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          row.name.isEmpty ? '—' : row.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.texts.titleMedium,
                        ),
                      ),
                      AppChip(
                        label: '\u2066${row.handled}\u2069',
                        icon: Icons.call_received_rounded,
                        background: p.soft,
                        foreground: p.t1,
                      ),
                      const SizedBox(width: 6),
                      AppChip(
                        label: '\u2066${row.becameOrders}\u2069',
                        icon: Icons.receipt_long_rounded,
                        background: p.okBg,
                        foreground: p.okText,
                      ),
                    ],
                  ),
                ),
                if (row != report.staff.last) Divider(height: 1, color: p.line),
              ],
            ],
          ),
        ),
      if (!noCalls && report.missed.isNotEmpty)
        AppCard(
          margin: const EdgeInsets.only(top: AppSizes.cardGap),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 2),
                child: Text('آخر المكالمات الفائتة',
                    style: context.texts.titleMedium),
              ),
              for (final call in report.missed) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '\u2066${call.number}\u2069',
                              style: context.texts.titleSmall,
                            ),
                            Text(
                              [
                                if ((call.customerName ?? '').isNotEmpty)
                                  call.customerName!
                                else
                                  'رقم غير مسجل',
                                _clock(call.startedAt),
                              ].join(' · '),
                              style: context.texts.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      AppChip(
                        label: call.calledBack ? 'تم الاتصال' : 'بدون متابعة',
                        background: call.calledBack ? p.okBg : p.warnBg,
                        foreground:
                            call.calledBack ? p.okText : p.warnText,
                      ),
                      const SizedBox(width: 6),
                      // Opens the dialer with the number filled in: ACTION_DIAL
                      // needs no permission, the owner presses call.
                      GestureDetector(
                        onTap: () => DeviceActions.dial(call.number),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          height: 30,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: p.soft,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.line),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.call_outlined, size: 14, color: p.brand),
                              const SizedBox(width: 4),
                              Text('اتصل', style: context.texts.labelSmall),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (call != report.missed.last)
                  Divider(height: 1, color: p.line),
              ],
            ],
          ),
        ),
    ];
  }

  Widget _tile(BuildContext context, String label, Object value) {
    return StatTile(
      label: label,
      value: value is int ? '\u2066$value\u2069' : value.toString(),
    );
  }

  Widget _chartCard(
    BuildContext context, {
    required String title,
    required List<double> values,
    String? leading,
    String? middle,
    String? trailing,
  }) {
    final p = context.palette;
    return AppCard(
      margin: const EdgeInsets.only(top: AppSizes.cardGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: context.texts.titleMedium),
          const SizedBox(height: 10),
          MiniBars(
            values: values,
            height: 46,
            color: p.brand,
            dimColor: p.brand.withValues(alpha: .35),
            highlightLast: false,
            gap: 3,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (leading != null) Text(leading, style: context.texts.labelSmall),
              const Spacer(),
              if (middle != null) Text(middle, style: context.texts.labelSmall),
              const Spacer(),
              if (trailing != null)
                Text(trailing, style: context.texts.labelSmall),
            ],
          ),
        ],
      ),
    );
  }

  static String _clock(DateTime? value) {
    if (value == null) return '';
    final local = value.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final suffix = local.hour < 12 ? 'ص' : 'م';
    return '\u2066$hour:$minute\u2069 $suffix';
  }

  static String _duration(int seconds) {
    if (seconds < 60) return '\u2066$seconds\u2069 ث';
    final minutes = seconds ~/ 60;
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '\u2066$minutes:$rest\u2069 د';
  }
}

Future<void> _openRangeSheet(BuildContext context, WidgetRef ref) async {
  final applied = await showCallsRangeSheet(
    context: context,
    initial: ref.read(callsRangeProvider),
  );
  if (applied == null) return;
  ref.read(callsRangeProvider.notifier).select(applied);
  ref.read(callsPeriodProvider.notifier).select('custom');
}
