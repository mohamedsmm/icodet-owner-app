import 'package:app_settings/app_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/l10n.dart';
import '../../../core/providers.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/features/home/controllers/branches_controller.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/devices_controller.dart';
import 'package:owner/api/models/pair_payload.dart';

class PairScanScreen extends ConsumerStatefulWidget {
  const PairScanScreen({super.key});

  @override
  ConsumerState<PairScanScreen> createState() => _PairScanScreenState();
}

class _PairScanScreenState extends ConsumerState<PairScanScreen> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;
  bool _cameraDenied = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handled) return;
    final raw = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (raw == null) return;

    final payload = PairPayload.tryParse(raw);
    if (payload == null) {
      _handled = true;
      AppToast.show(context, context.l10n.scanQrInvalid);
      await Future<void>.delayed(const Duration(seconds: 2));
      _handled = false;
      return;
    }

    _handled = true;
    await _controller.stop();
    if (!mounted) return;
    final l10n = context.l10n;
    AppToast.show(context, l10n.scanQrFound);
    final paired = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => PairDeviceSheet(payload: payload),
    );
    if (!mounted) return;
    if (paired == true) {
      context.go('/more/devices');
    } else {
      await _controller.start();
      _handled = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;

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
                    onTap: () => context.go('/more/devices'),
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
                    child: Text(l10n.scanQrTitle,
                        style: context.texts.headlineSmall),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSizes.pagePadding),
              child: Text(l10n.scanQrHint, style: context.texts.bodySmall),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _cameraDenied
                  ? _PermissionCard(
                      onOpenSettings: () =>
                          AppSettings.openAppSettings(type: AppSettingsType.settings),
                    )
                  : Stack(
                      alignment: Alignment.center,
                      children: [
                        MobileScanner(
                          controller: _controller,
                          onDetect: _onDetect,
                          errorBuilder: (context, error) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted) setState(() => _cameraDenied = true);
                            });
                            return _PermissionCard(
                              onOpenSettings: () => AppSettings.openAppSettings(
                                  type: AppSettingsType.settings),
                            );
                          },
                        ),
                        IgnorePointer(
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              border: Border.all(color: p.brand, width: 3),
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.no_photography_outlined, size: 48, color: p.bad),
            const SizedBox(height: 10),
            Text(
              l10n.cameraDenied,
              textAlign: TextAlign.center,
              style: context.texts.bodyMedium,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: AppSizes.heightButton,
              child: FilledButton(
                onPressed: onOpenSettings,
                style: FilledButton.styleFrom(backgroundColor: p.brand),
                child: Text(
                  l10n.openSettings,
                  style: context.texts.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Name and branch for the device that was just scanned, then pair it.
class PairDeviceSheet extends ConsumerStatefulWidget {
  const PairDeviceSheet({super.key, required this.payload});

  final PairPayload payload;

  @override
  ConsumerState<PairDeviceSheet> createState() => _PairDeviceSheetState();
}

class _PairDeviceSheetState extends ConsumerState<PairDeviceSheet> {
  late final TextEditingController _name =
      TextEditingController(text: 'كاشير جديد');
  int? _branchId;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pair() async {
    final l10n = context.l10n;
    var branchId = _branchId;
    final name = _name.text.trim();
    if (name.isEmpty) {
      AppToast.show(context, 'اكتب اسم الجهاز');
      return;
    }
    // The sheet defaults to the first branch, but a session without branches
    // left this null and «إضافة» did nothing.
    if (branchId == null) {
      final known = ref.read(branchesProvider).value ??
          ref.read(sessionProvider)?.branches ??
          const <Branch>[];
      if (known.isNotEmpty) {
        branchId = known.first.id;
      } else {
        try {
          final loaded = await ref.read(branchesProvider.future);
          if (loaded.isNotEmpty) branchId = loaded.first.id;
        } on Object {
          branchId = null;
        }
      }
      if (!mounted) return;
      if (branchId == null) {
        AppToast.show(context, 'مفيش فروع متاحة للحساب ده');
        return;
      }
    }
    setState(() => _busy = true);
    try {
      final ok = await ref.read(devicesControllerProvider.notifier).pair(
            requestUuid: widget.payload.requestUuid,
            challenge: widget.payload.challenge,
            branchId: branchId,
            name: name,
          );
      if (!mounted) return;
      if (ok) {
        AppToast.show(context, l10n.toastDeviceAdded);
        Navigator.of(context).pop(true);
      } else {
        AppToast.show(context, l10n.toastFailed);
        setState(() => _busy = false);
      }
    } on Object {
      if (mounted) {
        AppToast.show(context, l10n.toastFailed);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final branches = ref.watch(sessionProvider)?.branches ?? const [];
    _branchId ??= branches.isEmpty ? null : branches.first.id;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.pairDeviceTitle, style: context.texts.titleMedium),
              const SizedBox(height: 12),
              Text(l10n.pairDeviceName, style: context.texts.bodySmall),
              const SizedBox(height: 6),
              TextField(
                controller: _name,
                style: context.texts.bodyLarge,
                decoration: const InputDecoration(),
              ),
              const SizedBox(height: 12),
              Text(l10n.branchLabel, style: context.texts.bodySmall),
              const SizedBox(height: 6),
              ChipsRow(
                labels: branches.map((b) => b.name).toList(),
                selected: branches
                        .where((b) => b.id == _branchId)
                        .map((b) => b.name)
                        .firstOrNull ??
                    '',
                onSelected: (value) => setState(() {
                  _branchId = branches.firstWhere((b) => b.name == value).id;
                }),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: AppSizes.heightButton,
                child: FilledButton(
                  onPressed: _busy ? null : _pair,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSizes.radiusField),
                    ),
                  ),
                  child: Text(
                    l10n.pairAction,
                    style: context.texts.labelLarge
                        ?.copyWith(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
