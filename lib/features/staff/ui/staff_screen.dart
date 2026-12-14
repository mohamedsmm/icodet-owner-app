import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';

import 'package:owner/api/models/session.dart';
import 'package:owner/features/home/controllers/branches_controller.dart';

import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/staff_controller.dart';

import 'package:owner/api/staff_api.dart';
import 'package:owner/api/models/staff_member.dart';

class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _pin = TextEditingController();

  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _pin.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _toggle(StaffMember member) async {
    final l10n = context.l10n;
    if (member.active) {
      final confirmed = await showConfirmSheet(
        context: context,
        title: l10n.staffDeactivateTitle,
        body: l10n.staffDeactivateBody,
        confirmLabel: l10n.staffInactive,
        cancelLabel: l10n.cancel,
      );
      if (!confirmed) return;
    }
    final ok = await ref
        .read(staffControllerProvider.notifier)
        .setActive(member, !member.active);
    if (!mounted) return;
    AppToast.show(
      context,
      ok
          ? (member.active ? l10n.toastStaffInactive : l10n.toastStaffActive)
          : l10n.toastFailed,
    );
  }

  Future<void> _showCode(StaffMember member) async {
    final l10n = context.l10n;
    final p = context.palette;
    try {
      final code = await ref
          .read(staffControllerProvider.notifier)
          .activationCode(member);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: p.raised,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.staffCodeTitle(member.name),
                  style: context.texts.titleMedium,
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    code.code,
                    style: context.texts.displayLarge?.copyWith(
                      letterSpacing: 4,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    code.expiresAt == null
                        ? ''
                        : l10n.codeValidFor(_remaining(code.expiresAt!)),
                    style: context.texts.bodySmall,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: AppSizes.heightButton,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: code.code));
                      if (context.mounted) {
                        AppToast.show(context, l10n.toastCopied);
                      }
                    },
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: Text(
                      l10n.copyAction,
                      style: context.texts.labelLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.brand,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusField,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } on Object {
      if (mounted) AppToast.show(context, l10n.toastFailed);
    }
  }

  Future<void> _add() async {
    final l10n = context.l10n;
    final p = context.palette;
    // The add sheet used to send branch 0 when the session carried no branches,
    // so the server rejected the new staff member and the sheet just failed.
    var branches = ref.read(sessionProvider)?.branches ?? const <Branch>[];
    final controller = ref.read(staffControllerProvider.notifier);

    List<StaffRole> roles;
    try {
      roles = await controller.roles();
    } on Object {
      if (mounted) AppToast.show(context, l10n.toastFailed);
      return;
    }
    if (!mounted) return;
    if (roles.isEmpty) {
      AppToast.show(context, 'مفيش أدوار متاحة للحساب ده');
      return;
    }
    if (branches.isEmpty) {
      try {
        branches = await ref.read(branchesProvider.future);
      } on Object {
        branches = const <Branch>[];
      }
      if (!mounted) return;
      if (branches.isEmpty) {
        AppToast.show(context, 'مفيش فروع متاحة للحساب ده');
        return;
      }
    }

    // Reused across sheets: the sheet's exit animation still rebuilds these
    // fields, so disposing them right after the pop threw «a TextEditingController
    // was used after being disposed».
    final nameController = _name;
    final emailController = _email;
    final phoneController = _phone;
    final passwordController = _password;
    final pinController = _pin;
    for (final field in [
      nameController,
      emailController,
      phoneController,
      passwordController,
      pinController,
    ]) {
      field.clear();
    }
    final formKey = GlobalKey<FormState>();
    var roleId = roles.first.id;
    // A cashier or a waiter signs in at the till with the PIN; without one the
    // member is created inactive and cannot log in, so the sheet asks for it.
    String roleName(int id) => roles
        .firstWhere((role) => role.id == id, orElse: () => roles.first)
        .name;
    bool needsPin(int id) => RegExp(
      'cashier|waiter|كاشير|ويتر|سيرفس',
      caseSensitive: false,
    ).hasMatch(roleName(id));
    var branchId = branches.isEmpty ? 0 : branches.first.id;

    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.raised,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.staffAddTitle, style: context.texts.titleMedium),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameController,
                      decoration: InputDecoration(labelText: l10n.fieldName),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                          ? l10n.errGeneric
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(labelText: l10n.fieldEmail),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        return text.contains('@') && text.contains('.')
                            ? null
                            : l10n.emailError;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      decoration: InputDecoration(labelText: l10n.fieldMobile),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.length != 11 || !text.startsWith('01')) {
                          return l10n.mobileError;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.fieldPassword,
                        helperText: l10n.passwordHint,
                      ),
                      validator: (value) =>
                          (value ?? '').length >= 8 ? null : l10n.passwordError,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: pinController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      decoration: InputDecoration(
                        labelText: 'PIN الكاشير',
                        helperText: needsPin(roleId)
                            ? 'مطلوب للكاشير والويتر عشان يدخلوا على نقطة البيع'
                            : 'اختياري للدور ده',
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return needsPin(roleId) ? 'PIN مطلوب للدور ده' : null;
                        }
                        if (text.length < 4) return 'PIN من 4 لـ6 أرقام';
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    Text(l10n.roleLabel, style: context.texts.bodySmall),
                    const SizedBox(height: 6),
                    ChipsRow(
                      labels: roles.map((role) => role.name).toList(),
                      selected:
                          roles
                              .where((role) => role.id == roleId)
                              .map((role) => role.name)
                              .firstOrNull ??
                          '',
                      onSelected: (value) => setSheetState(() {
                        roleId = roles
                            .firstWhere((role) => role.name == value)
                            .id;
                      }),
                    ),
                    if (branches.length > 1) ...[
                      const SizedBox(height: 10),
                      Text(l10n.branchLabel, style: context.texts.bodySmall),
                      const SizedBox(height: 6),
                      ChipsRow(
                        labels: branches.map((b) => b.name).toList(),
                        selected:
                            branches
                                .where((b) => b.id == branchId)
                                .map((b) => b.name)
                                .firstOrNull ??
                            '',
                        onSelected: (value) => setSheetState(() {
                          branchId = branches
                              .firstWhere((b) => b.name == value)
                              .id;
                        }),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      height: AppSizes.heightButton,
                      child: FilledButton(
                        onPressed: () {
                          if (formKey.currentState?.validate() ?? false) {
                            Navigator.of(context).pop(true);
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: p.brand,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusField,
                            ),
                          ),
                        ),
                        child: Text(
                          l10n.saveAction,
                          style: context.texts.labelLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (added == true) {
      final result = await controller.add(
        name: nameController.text.trim(),
        email: emailController.text.trim(),
        phone: phoneController.text.trim(),
        password: passwordController.text,
        roleId: roleId,
        branchId: branchId,
        posPin: pinController.text.trim(),
      );
      if (!mounted) return;
      AppToast.show(
        context,
        result.ok ? l10n.toastStaffAdded : (result.message ?? l10n.toastFailed),
      );
    }
  }

  String _remaining(DateTime at) {
    final diff = at.difference(DateTime.now());
    if (diff.isNegative) return context.l10n.timeMinutes(0);
    return context.l10n.timeMinutes(diff.inMinutes);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final async = ref.watch(staffControllerProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(staffControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePadding,
              6,
              AppSizes.pagePadding,
              24,
            ),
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
                      l10n.staffTitle,
                      style: context.texts.headlineSmall,
                    ),
                  ),
                  GestureDetector(
                    onTap: _add,
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: p.brand,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add, size: 16, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            l10n.staffAdd,
                            style: context.texts.labelSmall?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value.trim()),
                style: context.texts.bodyLarge,
                decoration: InputDecoration(
                  hintText: l10n.staffSearchHint,
                  prefixIcon: Icon(Icons.search, size: 20, color: p.t2),
                ),
              ),
              ...switch (async) {
                AsyncData(:final value) => _list(context, value),
                AsyncError() => [
                  AppErrorCard(
                    title: l10n.staffLoadFailed,
                    retryLabel: l10n.retry,
                    onRetry: () =>
                        ref.read(staffControllerProvider.notifier).refresh(),
                  ),
                ],
                _ => [
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: SkeletonBox(height: 220),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _list(BuildContext context, StaffState state) {
    final l10n = context.l10n;
    final p = context.palette;
    final staff = state.staff
        .where((member) => _query.isEmpty || member.name.contains(_query))
        .toList();

    if (staff.isEmpty) {
      return [
        EmptyState(
          icon: Icons.search_off_rounded,
          title: l10n.staffEmpty,
          color: p.t2,
        ),
      ];
    }

    return [
      AppCard(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          children: [
            for (final member in staff)
              InkWell(
                onTap: () => _showCode(member),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(member.name, style: context.texts.titleMedium),
                            Text(
                              '${member.role} · ${member.branch}',
                              style: context.texts.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      AppSwitch(
                        value: member.active,
                        onChanged: (_) => _toggle(member),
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
