import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:owner/api/models/receipt_settings.dart';
import 'package:owner/core/l10n.dart';
import 'package:owner/core/native/image_pick.dart';
import 'package:owner/core/ui/tokens.dart';
import 'package:owner/core/ui/widgets.dart';
import '../controllers/receipt_settings_controller.dart';
import '../receipt_image_check.dart';
import 'receipt_preview.dart';

/// «إعدادات الشيك»: what the customer receipt prints, grouped the way the till
/// prints it, with a live preview and one explicit save.
class ReceiptSettingsScreen extends ConsumerWidget {
  const ReceiptSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(receiptSettingsControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding, 6, AppSizes.pagePadding, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.go('/more/settings'),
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
                    child: Text('إعدادات الشيك',
                        style: context.texts.headlineSmall),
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

  /// Which upload is running, if any: 'pay' or 'logo'.
  String? _busy;
  String? _uploadError;

  Future<void> _upload({required bool paymentQr}) async {
    final picked = await ref.read(imagePickProvider)();
    if (picked == null || !mounted) return;
    final problem = checkReceiptImage(
      bytes: picked.bytes,
      name: picked.name,
      maxBytes: paymentQr ? paymentQrMaxBytes : logoMaxBytes,
      minSide: paymentQr ? paymentQrMinSide : null,
    );
    if (!mounted) return;
    if (problem != null) {
      setState(() => _uploadError = problem);
      return;
    }
    setState(() {
      _busy = paymentQr ? 'pay' : 'logo';
      _uploadError = null;
    });
    final result = await _controller.uploadImage(
      bytes: picked.bytes,
      filename: picked.name,
      paymentQr: paymentQr,
    );
    if (!mounted) return;
    setState(() => _busy = null);
    final failure = result.failureMessage;
    if (failure != null) {
      setState(() => _uploadError = failure);
      return;
    }
    AppToast.show(context, paymentQr ? 'تم رفع كود الدفع' : 'تم رفع اللوجو');
  }

  /// One upload button. While it runs it says so, and a refusal (ours or the
  /// server's) prints its own sentence under the button.
  Widget _uploadRow({
    required String label,
    required String hint,
    required bool paymentQr,
    required bool readOnly,
  }) {
    final p = context.palette;
    final busy = _busy == (paymentQr ? 'pay' : 'logo');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(hint, style: context.texts.bodySmall),
        const SizedBox(height: 8),
        SizedBox(
          height: AppSizes.heightButton,
          child: OutlinedButton.icon(
            onPressed: readOnly || _busy != null
                ? null
                : () => _upload(paymentQr: paymentQr),
            icon: busy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_rounded, size: 18),
            label: Text(busy ? 'بيترفع…' : label),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: p.line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        if (_uploadError != null) ...[
          const SizedBox(height: 6),
          Text(
            _uploadError!,
            style: context.texts.bodySmall?.copyWith(color: p.badText),
          ),
        ],
      ],
    );
  }

  Future<void> _save() async {
    final ok = await _controller.save();
    if (!mounted) return;
    AppToast.show(
      context,
      ok ? 'تم حفظ إعدادات الشيك' : 'مقدرناش نحفظ. الإعدادات زي ما هي، جرّب تاني.',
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
                AppSizes.pagePadding, 10, AppSizes.pagePadding, 24),
            children: [
              if (readOnly)
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline_rounded, size: 18, color: p.warnText),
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
                subtitle: 'أرقام الطلب للعرض بس؛ الشيك الحقيقي بيتطبع من الكاشير.',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ReceiptPreview(settings: settings),
                ),
              ),
              _Group(
                title: 'بيانات المطعم',
                subtitle: 'الأسماء والأرقام بتيجي من إعدادات المطعم والفرع.',
                child: Column(
                  children: [
                    _InfoRow(label: 'اسم المطعم', value: settings.restaurantName),
                    _InfoRow(label: 'الفرع', value: settings.branchName),
                    _InfoRow(label: 'العنوان', value: settings.branchAddress),
                    _InfoRow(label: 'الموبايل', value: settings.phone),
                    _InfoRow(label: 'الرقم الضريبي', value: settings.vatNumber),
                    _InfoRow(label: 'السجل التجاري', value: settings.crNumber),
                    const SizedBox(height: 6),
                    _SwitchRow(
                      label: 'لوجو المطعم',
                      value: settings.shows('show_restaurant_logo'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_restaurant_logo', on)),
                    ),
                    const SizedBox(height: 8),
                    _uploadRow(
                      label: 'ارفع لوجو المطعم',
                      hint: 'PNG أو JPG أو WebP، أقصى 1 ميجا. اللوجو بيظهر في هيدر الشيك.',
                      paymentQr: false,
                      readOnly: readOnly,
                    ),
                    _SwitchRow(
                      label: 'اسم المطعم',
                      value: settings.shows('show_restaurant_name'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_restaurant_name', on)),
                    ),
                    _SwitchRow(
                      label: 'اسم الفرع',
                      value: settings.shows('show_branch_name'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_branch_name', on)),
                    ),
                    _SwitchRow(
                      label: 'عنوان الفرع',
                      value: settings.shows('show_branch_address'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_branch_address', on)),
                    ),
                    _SwitchRow(
                      label: 'الرقم الضريبي',
                      value: settings.shows('show_vat_number'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_vat_number', on)),
                    ),
                    _SwitchRow(
                      label: 'السجل التجاري',
                      value: settings.shows('show_cr_number'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_cr_number', on)),
                    ),
                  ],
                ),
              ),
              _Group(
                title: 'الأقسام اللي تظهر',
                subtitle: 'الترتيب ثابت زي ما بيطلع على الشيك.',
                child: Column(
                  children: [
                    _SwitchRow(
                      label: 'نوع الطلب',
                      value: settings.shows('show_order_type'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_order_type', on)),
                    ),
                    _SwitchRow(
                      label: 'رقم الطاولة',
                      value: settings.shows('show_table_number'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_table_number', on)),
                    ),
                    _SwitchRow(
                      label: 'عدد الضيوف',
                      value: settings.shows('show_total_guest'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_total_guest', on)),
                    ),
                    _SwitchRow(
                      label: 'اسم الكاشير',
                      value: settings.shows('show_waiter'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_waiter', on)),
                    ),
                    _SwitchRow(
                      label: 'اسم العميل',
                      value: settings.shows('show_customer_name'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_customer_name', on)),
                    ),
                    _SwitchRow(
                      label: 'موبايل العميل',
                      value: settings.shows('show_customer_phone'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_customer_phone', on)),
                    ),
                    _SwitchRow(
                      label: 'عنوان العميل',
                      value: settings.shows('show_customer_address'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_customer_address', on)),
                    ),
                    _SwitchRow(
                      label: 'الضريبة',
                      value: settings.shows('show_tax'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_tax', on)),
                    ),
                    _SwitchRow(
                      label: 'تفاصيل الدفع',
                      value: settings.shows('show_payment_details'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_payment_details', on)),
                    ),
                    _SwitchRow(
                      label: 'حالة الدفع (مدفوع / غير مدفوع)',
                      value: settings.shows('show_payment_status'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_payment_status', on)),
                    ),
                    _SwitchRow(
                      label: 'كود دفع QR',
                      value: settings.shows('show_payment_qr_code'),
                      enabled: !readOnly,
                      onChanged: (on) => _controller
                          .edit((d) => d.withFlag('show_payment_qr_code', on)),
                    ),
                    _SwitchRow(
                      label: 'الأكثر مبيعاً',
                      value: settings.bestSeller,
                      enabled: !readOnly,
                      onChanged: (on) =>
                          _controller.edit((d) => d.withExtra('best_seller', on)),
                    ),
                    _SwitchRow(
                      label: 'قسيمة الاستلام',
                      value: settings.pickupStub,
                      enabled: !readOnly,
                      onChanged: (on) =>
                          _controller.edit((d) => d.withExtra('pickup_stub', on)),
                    ),
                  ],
                ),
              ),
              _Group(
                title: 'الرسائل',
                child: Column(
                  children: [
                    _SwitchRow(
                      label: 'ترحيب باسم العميل',
                      value: settings.greeting,
                      enabled: !readOnly,
                      onChanged: (on) =>
                          _controller.edit((d) => d.withExtra('greeting', on)),
                    ),
                    _SwitchRow(
                      label: 'سطر «وفّرت اليوم»',
                      value: settings.savings,
                      enabled: !readOnly,
                      onChanged: (on) =>
                          _controller.edit((d) => d.withExtra('savings', on)),
                    ),
                    _TextFieldRow(
                      label: 'رسالة أسفل الشيك',
                      hint: 'شكراً لزيارتكم — نتشرف بخدمتكم تاني',
                      value: settings.footerText,
                      maxLength: 1000,
                      maxLines: 3,
                      enabled: !readOnly,
                      onChanged: (value) =>
                          _controller.edit((d) => d.withFooter(value)),
                    ),
                    _TextFieldRow(
                      label: 'التوقيع',
                      hint: 'إدارة المطعم',
                      value: settings.signature,
                      maxLength: 60,
                      enabled: !readOnly,
                      onChanged: (value) => _controller
                          .edit((d) => d.withExtra('signature', value)),
                    ),
                    _DailyLines(
                      lines: settings.dailyLines,
                      enabled: !readOnly,
                      onChanged: (lines) =>
                          _controller.edit((d) => d.withDailyLines(lines)),
                    ),
                  ],
                ),
              ),
              _Group(
                title: 'الولاء',
                child: Column(
                  children: [
                    _SwitchRow(
                      label: 'كارت الولاء على الشيك',
                      value: settings.loyalty != null,
                      enabled: !readOnly,
                      onChanged: (on) => _controller.edit(
                        (d) => d.withExtra(
                          'loyalty',
                          on
                              ? const ReceiptLoyalty(goal: 10, reward: 'قهوة')
                                  .toJson()
                              : null,
                        ),
                      ),
                    ),
                    if (settings.loyalty != null) ...[
                      _NumberRow(
                        label: 'عدد الزيارات للجائزة',
                        value: '${settings.loyalty!.goal}',
                        hint: 'من 2 لـ 30',
                        enabled: !readOnly,
                        onChanged: (value) {
                          final goal = int.tryParse(value);
                          if (goal == null) return;
                          _controller.edit((d) => d.withExtra(
                                'loyalty',
                                ReceiptLoyalty(
                                  goal: goal.clamp(2, 30),
                                  reward: d.loyalty?.reward ?? '',
                                ).toJson(),
                              ));
                        },
                      ),
                      _TextFieldRow(
                        label: 'الجائزة',
                        hint: 'قهوة مجانية',
                        value: settings.loyalty!.reward,
                        maxLength: 60,
                        enabled: !readOnly,
                        onChanged: (value) => _controller.edit((d) {
                          final current = d.loyalty;
                          if (current == null) return d;
                          if (value.trim().isEmpty) {
                            return d.withExtra('loyalty', null);
                          }
                          return d.withExtra(
                            'loyalty',
                            ReceiptLoyalty(goal: current.goal, reward: value)
                                .toJson(),
                          );
                        }),
                      ),
                    ],
                  ],
                ),
              ),
              _Group(
                title: 'الكوبون',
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
                                      code: 'WELCOME10', percent: 10, days: 30)
                                  .toJson()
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
                        label: 'أقل قيمة للطلب',
                        value: settings.coupon!.minOrder == null
                            ? ''
                            : ReceiptWords.plain(settings.coupon!.minOrder!),
                        hint: 'اتركه فاضي لأي طلب',
                        enabled: !readOnly,
                        onChanged: (value) {
                          _controller.edit((d) {
                            final current = d.coupon;
                            if (current == null) return d;
                            return d.withExtra(
                              'coupon',
                              ReceiptCoupon(
                                code: current.code,
                                percent: current.percent,
                                days: current.days,
                                minOrder: double.tryParse(value),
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
                    ],
                  ],
                ),
              ),
              _Group(
                title: 'QR',
                subtitle: 'كود المنيو بيتطبع من رابط المنيو. صورة كود الدفع ترفعها من هنا وبتظهر في المعاينة على طول.',
                child: Column(
                  children: [
                    SegmentedPicker<String>(
                      options: const [
                        (value: 'none', label: 'بدون'),
                        (value: 'menu', label: 'المنيو'),
                        (value: 'payment', label: 'الدفع'),
                      ],
                      value: settings.qr,
                      onChanged: readOnly
                          ? (_) {}
                          : (value) => _controller
                              .edit((d) => d.withExtra('qr', value)),
                    ),
                    const SizedBox(height: 12),
                    _uploadRow(
                      label: 'ارفع صورة كود الدفع',
                      hint: 'PNG أو JPG أو WebP، أقصى 2 ميجا، وأبعاد 200×200 بكسل على الأقل.',
                      paymentQr: true,
                      readOnly: readOnly,
                    ),
                    const SizedBox(height: 10),
                    _SwitchRow(
                      label: 'الشيك بالإنجليزي',
                      value: settings.english,
                      enabled: !readOnly,
                      onChanged: (on) =>
                          _controller.edit((d) => d.withEnglish(on)),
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
                AppSizes.pagePadding, 8, AppSizes.pagePadding, 10),
            decoration: BoxDecoration(
              color: p.raised,
              border: Border(top: BorderSide(color: p.line)),
            ),
            child: Row(
              children: [
                if (_state.dirty)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _state.saving ? null : _controller.discard,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(l10n.discard),
                    ),
                  ),
                if (_state.dirty) const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: AppSizes.heightButton,
                    child: FilledButton(
                      onPressed:
                          _state.dirty && !_state.saving ? _save : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: p.brand,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(_state.saving ? '...' : l10n.saveAction),
                    ),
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
          Expanded(
            child: Text(label, style: context.texts.bodyMedium),
          ),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: context.texts.bodySmall)),
          Flexible(
            child: Text(
              value.isEmpty ? '—' : value,
              textAlign: TextAlign.end,
              style: context.texts.bodyMedium,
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
    this.maxLines = 1,
    this.enabled = true,
  });

  final String label;
  final String hint;
  final String value;
  final int maxLength;
  final int maxLines;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  State<_TextFieldRow> createState() => _TextFieldRowState();
}

class _TextFieldRowState extends State<_TextFieldRow> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.value);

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
          maxLines: widget.maxLines,
          onChanged: widget.onChanged,
          style: context.texts.bodyMedium,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            counterStyle: context.texts.labelSmall,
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
        Text('السطر اليومي (حتى 30 سطر، بيتغير كل يوم)',
            style: context.texts.bodySmall),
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
                    onPressed: () =>
                        onChanged([...lines]..removeAt(index)),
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
