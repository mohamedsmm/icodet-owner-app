import 'dart:io' show Platform;

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/widget_variants.dart';

/// Pushes the numbers to the Android home-screen widget.
///
/// Best-effort on purpose: on iOS, on a phone where the widget is not placed,
/// or if the plugin is unavailable, the app keeps working and only a log line
/// remains.
class OwnerWidgetSync {
  const OwnerWidgetSync._();

  static const _provider = 'net.icodet.owner.OwnerWidgetProvider';

  static Future<void> update(
    OwnerWidgetData data, {
    required String currency,
    required DateTime updatedAt,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      await HomeWidget.saveWidgetData<String>('amount', data.amount);
      await HomeWidget.saveWidgetData<String>('currency', currency);
      await HomeWidget.saveWidgetData<String>('orders', '${data.orders}');
      await HomeWidget.saveWidgetData<String>('branch', data.branch);
      await HomeWidget.saveWidgetData<int>('delta', data.deltaPct.round());
      await HomeWidget.saveWidgetData<int>(
        'ring',
        data.targetPct == null ? -1 : (data.targetPct! * 100).round(),
      );
      await HomeWidget.saveWidgetData<String>(
        'spark',
        data.spark.map((value) => value.round()).join(','),
      );
      final time = updatedAt.toLocal();
      await HomeWidget.saveWidgetData<String>(
        'updated',
        '${time.hour.toString().padLeft(2, '0')}:'
            '${time.minute.toString().padLeft(2, '0')}',
      );
      // The widget decides for itself whether these numbers are still current,
      // so it needs the moment they were taken, not a formatted clock time.
      await HomeWidget.saveWidgetData<int>(
        'updated_epoch',
        updatedAt.millisecondsSinceEpoch,
      );
      await HomeWidget.updateWidget(androidName: _provider);
    } on Object catch (error) {
      debugPrint('widget update skipped: $error');
    }
  }
}
