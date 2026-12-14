import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/money.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/menu_controller.dart';
import '../domain/menu_item.dart';

class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key});

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  final _search = TextEditingController();
  String _query = '';
  int? _categoryId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _toggle(MenuItem item) async {
    final l10n = context.l10n;
    final ok =
        await ref.read(menuControllerProvider.notifier).toggleAvailable(item);
    if (!mounted) return;
    AppToast.show(
      context,
      ok
          ? (item.available ? l10n.toastItemHidden : l10n.toastItemShown)
          : l10n.toastFailed,
    );
  }

  Future<void> _editPrice(MenuItem item) async {
    final l10n = context.l10n;
    final p = context.palette;
    final controller =
        TextEditingController(text: item.price.asDouble.toStringAsFixed(0));
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.raised,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: StatefulBuilder(
          builder: (context, setSheetState) {
            final price = double.tryParse(controller.text) ?? 0;
            final priceMoney = Money((price * 100).round());
            final cost = item.cost;
            final margin = cost == null || priceMoney.piastres <= 0
                ? null
                : ((priceMoney.piastres - cost.piastres) /
                        priceMoney.piastres *
                        100)
                    .round();
            final invalid = priceMoney.piastres <= 0;

            void step(double delta) {
              final next = (price + delta).clamp(0, 100000);
              controller.text = next.toStringAsFixed(0);
              setSheetState(() {});
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: p.line,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(item.name, style: context.texts.titleMedium),
                    const SizedBox(height: 2),
                    Text(l10n.editPriceTitle, style: context.texts.bodySmall),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _StepButton(
                          label: '-5',
                          onTap: () => step(-5),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: controller,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            style: context.texts.displayMedium,
                            onChanged: (_) => setSheetState(() {}),
                            decoration: InputDecoration(
                              suffixText: l10n.currency,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _StepButton(
                          label: '+5',
                          onTap: () => step(5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            margin == null
                                ? l10n.notAvailable
                                : '${l10n.marginLabel} $margin%',
                            style: context.texts.bodyMedium?.copyWith(
                              color: margin != null && margin < 40
                                  ? p.bad
                                  : p.t2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (invalid)
                          Text(
                            l10n.priceError,
                            style:
                                context.texts.bodySmall?.copyWith(color: p.bad),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: AppSizes.heightButton,
                      child: FilledButton(
                        onPressed: invalid
                            ? null
                            : () => Navigator.of(context).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.brand,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSizes.radiusField),
                          ),
                        ),
                        child: Text(
                          l10n.saveAction,
                          style: context.texts.labelLarge
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    if (saved == true) {
      final price = Money(((double.tryParse(controller.text) ?? 0) * 100).round());
      final ok = await ref
          .read(menuControllerProvider.notifier)
          .updatePrice(item, price);
      if (!mounted) return;
      AppToast.show(context, ok ? l10n.toastPriceSaved : l10n.toastFailed);
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(menuControllerProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(menuControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePadding, 6, AppSizes.pagePadding, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child:
                        Text(l10n.tabMenu, style: context.texts.headlineSmall),
                  ),
                  if (async.value != null)
                    Text(
                      async.value!.hiddenCount > 0
                          ? l10n.menuHiddenCount(async.value!.hiddenCount)
                          : l10n.menuAllAvailable,
                      style: context.texts.bodySmall,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value.trim()),
                style: context.texts.bodyLarge,
                decoration: InputDecoration(
                  hintText: l10n.searchItemHint,
                  prefixIcon: Icon(Icons.search, size: 20, color: p.t2),
                ),
              ),
              const SizedBox(height: 10),
              if (async.value != null)
                ChipsRow(
                  labels: [
                    l10n.menuAllCategories,
                    ...async.value!.categories.map((c) => c.name),
                  ],
                  selected: _categoryId == null
                      ? l10n.menuAllCategories
                      : async.value!.categories
                              .where((c) => c.id == _categoryId)
                              .map((c) => c.name)
                              .firstOrNull ??
                          l10n.menuAllCategories,
                  onSelected: (label) => setState(() {
                    _categoryId = label == l10n.menuAllCategories
                        ? null
                        : async.value!.categories
                            .firstWhere((c) => c.name == label)
                            .id;
                  }),
                ),
              ...switch (async) {
                AsyncData(:final value) => _items(context, value),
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
                      child: SkeletonBox(height: 300),
                    )
                  ],
              },
              const SizedBox(height: 12),
              Center(
                child: Text(l10n.menuSyncNote, style: context.texts.labelSmall),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _items(BuildContext context, MenuState state) {
    final l10n = context.l10n;
    final p = context.palette;
    final items = state.items.where((item) {
      final matchesQuery =
          _query.isEmpty || item.name.contains(_query);
      final matchesCategory =
          _categoryId == null || item.categoryId == _categoryId;
      return matchesQuery && matchesCategory;
    }).toList();

    if (items.isEmpty) {
      return [
        EmptyState(
          icon: Icons.search_off_rounded,
          title: l10n.menuEmpty,
          color: p.t2,
        )
      ];
    }

    return [
      AppCard(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            for (final item in items)
              InkWell(
                onTap: () => _editPrice(item),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.brandLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.restaurant_menu,
                            size: 20, color: p.brandDark),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name,
                                style: context.texts.titleMedium?.copyWith(
                                  color: item.available ? p.t1 : p.t2,
                                )),
                            Text(
                              '${item.price.formatted} ${l10n.currency} · '
                              '${l10n.marginLabel} '
                              '${item.marginPct == null ? '—' : '${item.marginPct}%'}',
                              style: context.texts.bodySmall?.copyWith(
                                color: item.lowMargin ? p.bad : p.t2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AppSwitch(
                        value: item.available,
                        onChanged: (_) => _toggle(item),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: AppSizes.heightButton,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.soft,
          borderRadius: BorderRadius.circular(AppSizes.radiusField),
          border: Border.all(color: p.line),
        ),
        child: Text(label, style: context.texts.titleSmall),
      ),
    );
  }
}
