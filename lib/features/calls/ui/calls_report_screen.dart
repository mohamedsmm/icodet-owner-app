import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import 'package:owner/api/models/calls_report.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/result.dart';
import '../controllers/calls_controller.dart';

/// Calls per cashier for a period, plus the branch's unanswered total.
///
/// The endpoint ships with the calls phone; until it answers the screen shows
/// its empty state or the error card, never invented numbers.
class CallsReportScreen extends ConsumerWidget {
  const CallsReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(callsControllerProvider);
    final period = ref.watch(callsPeriodProvider);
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
                  (value: 'day', label: l10n.periodDay),
                  (value: 'week', label: l10n.periodWeek),
                  (value: 'month', label: l10n.periodMonth),
                ],
                value: period,
                onChanged: (value) =>
                    ref.read(callsPeriodProvider.notifier).select(value),
              ),
              const SizedBox(height: 12),
              ...switch (async) {
                AsyncData(:final value) => _body(context, ref, value),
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

  String _branchLabel(AppL10n l10n, List<Branch> branches, int? selected) {
    if (selected == null) return l10n.allBranches;
    for (final branch in branches) {
      if (branch.id == selected) return branch.name;
    }
    return l10n.allBranches;
  }

  List<Widget> _body(
    BuildContext context,
    WidgetRef ref,
    CallsReport report,
  ) {
    final p = context.palette;
    if (report.isEmpty) {
      return [
        EmptyState(
          icon: Icons.phone_missed_outlined,
          title: 'مفيش مكالمات في الفترة دي',
          subtitle: 'لما حد يرد أو ميردش على مكالمة، هتلاقيها هنا.',
          color: p.t2,
        ),
      ];
    }
    return [
      AppCard(
        margin: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.warnBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.phone_missed_rounded, size: 22, color: p.warn),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('مكالمات بدون رد', style: context.texts.titleMedium),
                  Text('على مستوى الفرع', style: context.texts.bodySmall),
                ],
              ),
            ),
            Text(
              '\u2066${report.unanswered}\u2069',
              style: context.texts.headlineSmall?.copyWith(color: p.warnText),
            ),
          ],
        ),
      ),
      AppCard(
        margin: const EdgeInsets.only(top: AppSizes.cardGap),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          children: [
            for (final cashier in report.cashiers) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            cashier.name.isEmpty ? '—' : cashier.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.titleMedium,
                          ),
                        ),
                        Text(
                          'إجمالي \u2066${cashier.total}\u2069',
                          style: context.texts.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        AppChip(
                          label: '\u2066${cashier.answered}\u2069',
                          icon: Icons.call_received_rounded,
                          background: p.okBg,
                          foreground: p.okText,
                        ),
                        const SizedBox(width: 6),
                        AppChip(
                          label: '\u2066${cashier.missed}\u2069',
                          icon: Icons.call_missed_rounded,
                          background: p.badBg,
                          foreground: p.badText,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'رد / بدون رد',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.texts.labelSmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (cashier != report.cashiers.last)
                Divider(height: 1, color: p.line),
            ],
          ],
        ),
      ),
    ];
  }
}
