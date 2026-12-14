import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/money.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/shifts_controller.dart';
import 'package:owner/api/models/shift_session.dart';

class ShiftsScreen extends ConsumerWidget {
  const ShiftsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(shiftsControllerProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(shiftsControllerProvider.notifier).refresh(),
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
                    child: Text(l10n.shiftsTitle,
                        style: context.texts.headlineSmall),
                  ),
                ],
              ),
              ...switch (async) {
                AsyncData(:final value) => _body(context, value),
                AsyncError() => [
                    AppErrorCard(
                      title: l10n.shiftsLoadFailed,
                      retryLabel: l10n.retry,
                      onRetry: () =>
                          ref.read(shiftsControllerProvider.notifier).refresh(),
                    )
                  ],
                _ => [
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: SkeletonBox(height: 200),
                    )
                  ],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, ShiftsState state) {
    final l10n = context.l10n;
    final p = context.palette;
    if (state.shifts.isEmpty) {
      return [
        EmptyState(
          icon: Icons.point_of_sale_outlined,
          title: l10n.shiftsEmpty,
          color: p.t2,
        )
      ];
    }
    return [
      if (state.open.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 2),
          child: Text(l10n.shiftsOpen, style: context.texts.titleMedium),
        ),
        for (final shift in state.open) _ShiftRow(shift: shift),
      ],
      if (state.closed.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 2),
          child: Text(l10n.shiftsClosed, style: context.texts.titleMedium),
        ),
        for (final shift in state.closed) _ShiftRow(shift: shift),
      ],
    ];
  }
}

class _ShiftRow extends StatelessWidget {
  const _ShiftRow({required this.shift});

  final ShiftSession shift;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final difference = shift.difference;
    final (label, color, background) = switch (difference) {
      null => (l10n.shiftExpected, p.t2, p.soft),
      final d when d.piastres > 0 => (
          l10n.shiftShortage('${d.formatted} ${l10n.currency}'),
          p.badText,
          p.badBg
        ),
      final d when d.piastres < 0 => (
          l10n.shiftSurplus(
              '${Money(-d.piastres).formatted} ${l10n.currency}'),
          p.okText,
          p.okBg
        ),
      _ => (l10n.shiftMatch, p.okText, p.okBg),
    };

    return AppCard(
      onTap: () => context.go('/more/shifts/${shift.id}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shift.cashier, style: context.texts.titleMedium),
                Text(
                  '${shift.branch} · ${_range(shift)}',
                  style: context.texts.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '${l10n.shiftExpected} ${shift.expected.formatted} '
                  '${l10n.currency}',
                  style: context.texts.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppChip(label: label, background: background, foreground: color),
              if (shift.isPendingApproval)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: AppChip(
                    label: 'مستني موافقة',
                    background: p.warnBg,
                    foreground: p.warnText,
                  ),
                )
              else if (!shift.isOpen && !shift.approved)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(l10n.actionApproveShift,
                      style: context.texts.labelSmall?.copyWith(color: p.t2)),
                ),
            ],
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_left,
            size: 18,
            color: p.t2,
            textDirection: TextDirection.ltr,
          ),
        ],
      ),
    );
  }
}

/// `6:50 م - 7:00 م`, with the two times isolated so the order never flips.
String _range(ShiftSession shift) {
  final opened = _time(shift.openedAt);
  final closed = shift.closedAt == null ? null : _time(shift.closedAt);
  if (closed == null) return '\u2066$opened\u2069';
  return '\u2066$opened - $closed\u2069';
}

String _time(DateTime? at) {
  if (at == null) return '—';
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = at.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${at.hour < 12 ? 'ص' : 'م'}';
}
