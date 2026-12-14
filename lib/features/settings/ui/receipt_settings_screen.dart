import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:owner/api/models/receipt_settings.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/core/ui/widgets.dart';

import '../controllers/receipt_settings_controller.dart';
import 'receipt_preview.dart';

/// «إعدادات الشيك»: what the customer receipt prints, grouped the way the till
/// prints it, with a live preview and one explicit save.
class ReceiptSettingsScreen extends ConsumerWidget {
  const ReceiptSettingsScreen({super.key});

  /// Leaving with unsaved edits asks first. Before this, the back arrow threw
  /// away everything the owner typed without a word.
  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final state = ref.read(receiptSettingsControllerProvider).value;
    if (state != null && state.dirty) {
      final l10n = context.l10n;
      final leave = await showConfirmSheet(
        context: context,
        title: l10n.unsavedTitle,
        body: l10n.unsavedBody,
        confirmLabel: l10n.discard,
        cancelLabel: l10n.cancel,
      );
      if (!leave || !context.mounted) return;
    }
    if (context.mounted) context.go('/more/settings');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(receiptSettingsControllerProvider);

    return PopScope(
      // Leaving with unsaved edits used to throw them away without a word.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context, ref);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding,
                  6,
                  AppSizes.pagePadding,
                  0,
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _leave(context, ref),
                      child: Container(
                        width: 38,
                        height: 38,
                        margin: const EdgeInsetsDirectional.only(end: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: p.line),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.arrow_forward,
                          size: 19,
                          color: p.t1,
                          textDirection: TextDirection.ltr,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'إعدادات الشيك',
                        style: context.texts.headlineSmall,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: switch (async) {
                  AsyncData(:final value) => _Body(state: value),
                  AsyncError() => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.pagePadding),
                      child: AppErrorCard(
                        title: 'تعذر تحميل إعدادات الشيك',
                        message: 'تأكد من الاتصال وحاول تاني.',
                        retryLabel: l10n.retry,
                        onRetry: () => ref
                            .read(receiptSettingsControllerProvider.notifier)
                            .reload(),
                      ),
                    ),
                  ),
                  _ => const Padding(
                    padding: EdgeInsets.all(AppSizes.pagePadding),
                    child: SkeletonBox(height: 260),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerStatefulWidget {
  const _Body({required this.state});

  final ReceiptEditorState state;

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body> {
  ReceiptSettingsController get _controller =>
      ref.read(receiptSettingsControllerProvider.notifier);

  ReceiptEditorState get _state => widget.state;

  Future<void> _save() async {
    final ok = await _controller.save();
    if (!mounted) return;
    AppToast.show(
      context,
      ok
          ? 'تم حفظ إعدادات الشيك'
          : 'مقدرناش نحفظ. الإعدادات زي ما هي، جرّب تاني.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final settings = _state.draft;
    final readOnly = _state.readOnly;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              10,
              AppSizes.pagePadding,
              24,
            ),
            children: [
              if (readOnly)
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: p.warnText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'حسابك يقدر يشوف إعدادات الشيك بس. التعديل محتاج صلاحية إعدادات.',
                          style: context.texts.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              _Group(
                title: 'معاينة',
                subtitle:
                    'أرقام الطلب للعرض بس؛ الشيك الحقيقي بيتطبع من الكاشير.',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ReceiptPreview(settings: settings),
                ),
              ),
              _Group(
                title: 'الخصم',
                subtitle: 'العميل بيشوف وفّر كام بنفسه. الرقم بيطلع من فاتورته مش من كلام الكاشير.',
                child: _SwitchRow(
                  label: 'سطر «وفّرت اليوم» على الشيك',
                  value: settings.savings,
                  enabled: !readOnly,
                  onChanged: (on) =>
                      _controller.edit((d) => d.withExtra('savings', on)),
                ),
              ),
              _Group(
                title: 'الكوبون',
                subtitle:
                    'كود بيرجّع العميل تاني. إنت اللي تحدد نسبته وصلاحيته.',
                child: Column(
                  children: [
                    _SwitchRow(
                      label: 'كوبون الزيارة القادمة',
                      value: settings.coupon != null,
                      enabled: !readOnly,
                      onChanged: (on) => _controller.edit(
                        (d) => d.withExtra(
                          'coupon',
                          on
                              ? const ReceiptCoupon(
                                  code: 'WELCOME10',
                                  percent: 10,
                                  days: 30,
                                ).toJson()
                              : null,
                        ),
                      ),
                    ),
                    if (settings.coupon != null) ...[
                      _TextFieldRow(
                        label: 'كود الكوبون',
                        hint: 'WELCOME10',
                        value: settings.coupon!.code,
                        maxLength: 24,
                        enabled: !readOnly,
                        onChanged: (value) => _controller.edit((d) {
                          final current = d.coupon;
                          if (current == null || value.trim().isEmpty) return d;
                          return d.withExtra(
                            'coupon',
                            ReceiptCoupon(
                              code: value.trim().toUpperCase(),
                              percent: current.percent,
                              days: current.days,
                              minOrder: current.minOrder,
                            ).toJson(),
                          );
                        }),
                      ),
                      _NumberRow(
                        label: 'نسبة الخصم %',
                        value: '${settings.coupon!.percent}',
                        hint: 'من 1 لـ 90',
                        enabled: !readOnly,
                        onChanged: (value) {
                          final percent = int.tryParse(value);
                          if (percent == null) return;
                          _controller.edit((d) {
                            final current = d.coupon;
                            if (current == null) return d;
                            return d.withExtra(
                              'coupon',
                              ReceiptCoupon(
                                code: current.code,
                                percent: percent.clamp(1, 90),
                                days: current.days,
                                minOrder: current.minOrder,
                              ).toJson(),
                            );
                          });
                        },
                      ),
                      _NumberRow(
                        label: 'صلاحية الكوبون بالأيام',
                        value: '${settings.coupon!.days}',
                        hint: 'من 1 لـ 365',
                        enabled: !readOnly,
                        onChanged: (value) {
                          final days = int.tryParse(value);
                          if (days == null) return;
                          _controller.edit((d) {
                            final current = d.coupon;
                            if (current == null) return d;
                            return d.withExtra(
                              'coupon',
                              ReceiptCoupon(
                                code: current.code,
                                percent: current.percent,
                                days: days.clamp(1, 365),
                                minOrder: current.minOrder,
                              ).toJson(),
                            );
                          });
                        },
                      ),
                      _NumberRow(
                        label: 'أقل قيمة للطلب',
                        value: settings.coupon!.minOrder == null
                            ? ''
                            : settings.coupon!.minOrder!.toStringAsFixed(0),
                        hint: 'اتركها فاضية لو مش عايزها',
                        enabled: !readOnly,
                        onChanged: (value) {
                          final min = double.tryParse(value);
                          _controller.edit((d) {
                            final current = d.coupon;
                            if (current == null) return d;
                            return d.withExtra(
                              'coupon',
                              ReceiptCoupon(
                                code: current.code,
                                percent: current.percent,
                                days: current.days,
                                minOrder: min,
                              ).toJson(),
                            );
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              _Group(
                title: 'رسائل الشيك',
                subtitle: 'سطر منك على كل شيك: عرض النهاردة، ولا كلمة تشكّر بيها عميلك.',
                child: Column(
                  children: [
                    _DailyLines(
                      lines: settings.dailyLines,
                      enabled: !readOnly,
                      onChanged: (lines) =>
                          _controller.edit((d) => d.withDailyLines(lines)),
                    ),
                    _TextFieldRow(
                      label: 'التوقيع أسفل الشيك',
                      hint: 'إدارة المطعم',
                      value: settings.signature,
                      maxLength: 60,
                      enabled: !readOnly,
                      onChanged: (value) => _controller.edit(
                        (d) => d.withExtra('signature', value),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!readOnly)
          Container(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              8,
              AppSizes.pagePadding,
              10,
            ),
            decoration: BoxDecoration(
              color: p.raised,
              border: Border(top: BorderSide(color: p.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _state.dirty && !_state.saving
                        ? () => _controller.discard()
                        : null,
                    child: Text(l10n.discard),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _state.dirty && !_state.saving ? _save : null,
                    child: Text(l10n.saveAction),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, this.subtitle, required this.child});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(top: AppSizes.cardGap),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: context.texts.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: context.texts.bodySmall),
          ],
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.texts.bodyMedium)),
          Opacity(
            opacity: enabled ? 1 : 0.45,
            child: IgnorePointer(
              ignoring: !enabled,
              child: AppSwitch(value: value, onChanged: onChanged),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextFieldRow extends StatefulWidget {
  const _TextFieldRow({
    required this.label,
    required this.hint,
    required this.value,
    required this.maxLength,
    required this.onChanged,
    this.enabled = true,
    this.showCounter = true,
  });

  final String label;
  final String hint;
  final String value;
  final int maxLength;
  final bool showCounter;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  State<_TextFieldRow> createState() => _TextFieldRowState();
}

class _TextFieldRowState extends State<_TextFieldRow> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(covariant _TextFieldRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The preview and the field stay one value: a discard puts the saved text
    // back into the box.
    if (widget.value != _controller.text && !_focused) {
      _controller.text = widget.value;
    }
  }

  bool _focused = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Focus(
        onFocusChange: (focused) => _focused = focused,
        child: TextField(
          controller: _controller,
          enabled: widget.enabled,
          maxLength: widget.maxLength,
          maxLines: 1,
          onChanged: widget.onChanged,
          style: context.texts.bodyMedium,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            counterStyle: context.texts.labelSmall,
            counterText: widget.showCounter ? null : '',
          ),
        ),
      ),
    );
  }
}

class _NumberRow extends StatelessWidget {
  const _NumberRow({
    required this.label,
    required this.value,
    required this.hint,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final String value;
  final String hint;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return _TextFieldRow(
      label: label,
      hint: hint,
      value: value,
      maxLength: 8,
      showCounter: false,
      enabled: enabled,
      onChanged: onChanged,
    );
  }
}

class _DailyLines extends StatelessWidget {
  const _DailyLines({
    required this.lines,
    required this.onChanged,
    this.enabled = true,
  });

  final List<String> lines;
  final ValueChanged<List<String>> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Text(
          'السطر اليومي (حتى 30 سطر، بيتغير كل يوم)',
          style: context.texts.bodySmall,
        ),
        for (var index = 0; index < lines.length; index++)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: TextEditingController(text: lines[index]),
                    enabled: enabled,
                    maxLength: 140,
                    style: context.texts.bodyMedium,
                    onChanged: (value) {
                      final next = [...lines];
                      next[index] = value;
                      onChanged(next);
                    },
                    decoration: const InputDecoration(
                      counterText: '',
                      hintText: 'مثال: عرض الغداء كل يوم من 1 لـ 4',
                    ),
                  ),
                ),
                if (enabled)
                  IconButton(
                    onPressed: () => onChanged([...lines]..removeAt(index)),
                    icon: Icon(Icons.close_rounded, size: 18, color: p.bad),
                  ),
              ],
            ),
          ),
        if (enabled && lines.length < 30)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => onChanged([...lines, '']),
              child: const Text('أضف سطر'),
            ),
          ),
      ],
    );
  }
}
