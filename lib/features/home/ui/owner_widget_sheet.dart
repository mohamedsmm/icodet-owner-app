import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n.dart';
import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import '../controllers/widget_data_controller.dart';
import 'widget_variants.dart';

/// Explains the home-screen widget, previews it and asks the launcher to pin it.
class OwnerWidgetSheet extends ConsumerWidget {
  const OwnerWidgetSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: context.palette.raised,
        isScrollControlled: true,
        builder: (_) => const OwnerWidgetSheet(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final p = context.palette;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.widgetTitle, style: context.texts.titleMedium),
            const SizedBox(height: 12),
            SizedBox(
              height: 130,
              child: Builder(
                builder: (context) {
                  final data = ref.watch(widgetDataProvider).value;
                  if (data == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return OwnerWidgetVariant(
                    data: data,
                    style: OwnerWidgetStyle.tinted,
                    dark: p.isDark,
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Text(l10n.widgetHint, style: context.texts.bodySmall),
            const SizedBox(height: 14),
            SizedBox(
              height: AppSizes.heightButton,
              child: FilledButton(
                onPressed: Platform.isAndroid
                    ? () async {
                        try {
                          await HomeWidget.requestPinWidget(
                            androidName:
                                'net.icodet.owner.OwnerWidgetProvider',
                            name: 'OwnerWidgetProvider',
                          );
                        } on Object catch (error) {
                          debugPrint('pin widget failed: $error');
                          if (context.mounted) {
                            AppToast.show(context, l10n.toastFailed);
                          }
                        }
                      }
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: p.brand,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusField),
                  ),
                ),
                child: Text(
                  l10n.widgetAdd,
                  style:
                      context.texts.labelLarge?.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
