import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/money.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/report_sections_controller.dart';

class ItemsSection extends ConsumerStatefulWidget {
  const ItemsSection({super.key});

  @override
  ConsumerState<ItemsSection> createState() => _ItemsSectionState();
}

class _ItemsSectionState extends ConsumerState<ItemsSection> {
  String _sort = 'qty';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(itemsReportControllerProvider);

    if (async.value == null) {
      if (async.hasError) {
        return EmptyState(
            icon: Icons.cloud_off_rounded,
            title: l10n.toastFailed,
            color: p.bad);
      }
      return const Padding(
        padding: EdgeInsets.only(top: 16),
        child: SkeletonBox(height: 220),
      );
    }

    final items = [...async.value!.report.items];
    items.sort((a, b) => switch (_sort) {
          'profit' =>
            (b.profit?.piastres ?? 0).compareTo(a.profit?.piastres ?? 0),
          'margin' => (a.marginPct ?? 100).compareTo(b.marginPct ?? 100),
          _ => b.qty.compareTo(a.qty),
        });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChipsRow(
          labels: [
            l10n.sortBestSelling,
            l10n.sortMostProfit,
            l10n.sortLowestMargin
          ],
          selected: switch (_sort) {
            'profit' => l10n.sortMostProfit,
            'margin' => l10n.sortLowestMargin,
            _ => l10n.sortBestSelling,
          },
          onSelected: (label) => setState(() {
            _sort = label == l10n.sortMostProfit
                ? 'profit'
                : label == l10n.sortLowestMargin
                    ? 'margin'
                    : 'qty';
          }),
        ),
        AppCard(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: context.texts.titleMedium),
                            Text(
                              '${l10n.itemQtyLabel} ${item.qty}',
                              style: context.texts.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${item.sales.formatted} ${l10n.currency}',
                              style: context.texts.titleSmall),
                          Text(
                            item.marginPct == null
                                ? l10n.notAvailable
                                : '${l10n.marginLabel} ${formatPercent(item.marginPct!)}%',
                            style: context.texts.bodySmall?.copyWith(
                              color: item.lowMargin ? p.bad : p.t2,
                              fontWeight: item.lowMargin
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class StaffSection extends ConsumerWidget {
  const StaffSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(staffReportControllerProvider);

    if (async.value == null) {
      if (async.hasError) {
        return EmptyState(
            icon: Icons.cloud_off_rounded,
            title: l10n.toastFailed,
            color: p.bad);
      }
      return const Padding(
        padding: EdgeInsets.only(top: 16),
        child: SkeletonBox(height: 220),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          for (final person in async.value!.report.staff)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(person.name,
                            style: context.texts.titleMedium),
                      ),
                      Text('${person.sales.formatted} ${l10n.currency}',
                          style: context.texts.titleSmall),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${person.orders} · '
                          '${l10n.staffDiscountsLabel} ${formatPercent(person.discountPct)}% · '
                          '${l10n.staffCancelsLabel} ${person.cancels}',
                          style: context.texts.bodySmall,
                        ),
                      ),
                      if (person.flag)
                        GestureDetector(
                          onTap: () => AppToast.show(context, l10n.comingSoon),
                          child: Text(
                            l10n.flagReview,
                            style: context.texts.labelSmall?.copyWith(
                              color: p.bad,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class HoursSection extends ConsumerStatefulWidget {
  const HoursSection({super.key});

  @override
  ConsumerState<HoursSection> createState() => _HoursSectionState();
}

class _HoursSectionState extends ConsumerState<HoursSection> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(hoursReportControllerProvider);

    if (async.value == null) {
      if (async.hasError) {
        return EmptyState(
            icon: Icons.cloud_off_rounded,
            title: l10n.toastFailed,
            color: p.bad);
      }
      return const Padding(
        padding: EdgeInsets.only(top: 16),
        child: SkeletonBox(height: 220),
      );
    }

    final heat = async.value!.report.heatmap;
    final max = heat.maxValue == 0 ? 1 : heat.maxValue;
    String? busiest;
    String? quietest;
    var busyValue = -1;
    var quietValue = 1 << 30;
    for (var d = 0; d < heat.values.length; d++) {
      for (var h = 0; h < heat.values[d].length; h++) {
        final amount = heat.values[d][h];
        final label = '${heat.days[d]} ${heat.hours[h]}:00';
        if (amount > busyValue) {
          busyValue = amount;
          busiest = label;
        }
        if (amount < quietValue) {
          quietValue = amount;
          quietest = label;
        }
      }
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child:
                    Text(l10n.sectionHours, style: context.texts.titleMedium),
              ),
              Text(l10n.heatmapHint, style: context.texts.labelSmall),
            ],
          ),
          const SizedBox(height: 10),
          for (var d = 0; d < heat.values.length; d++)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(heat.days[d], style: context.texts.labelSmall),
                  ),
                  for (var h = 0; h < heat.values[d].length; h++)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selected =
                            '${heat.days[d]} ${heat.hours[h]}:00 · ${heat.values[d][h]}'),
                        child: Padding(
                          padding: const EdgeInsets.all(1.5),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: p.brand.withValues(
                                  alpha: 0.06 + 0.92 * (heat.values[d][h] / max),
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (_selected != null) ...[
            const SizedBox(height: 8),
            Text(_selected!, style: context.texts.bodyMedium),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.busiestTime}: ${busiest ?? l10n.noData}',
                  style: context.texts.bodySmall,
                ),
              ),
              Expanded(
                child: Text(
                  '${l10n.quietestTime}: ${quietest ?? l10n.noData}',
                  style: context.texts.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
