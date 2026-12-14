import 'package:flutter/widgets.dart';

import 'package:owner/api/client.dart';
import 'package:owner/api/models/overview.dart';
import 'package:owner/api/models/sales_report.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/core/config.dart';

import '../ui/widget_variants.dart';
import 'owner_widget_sync.dart';

/// Entry point for the headless refresh that Android starts on its own timer.
///
/// It runs in a Flutter engine with no UI: read the saved session, ask the
/// server for today's numbers and the last seven days, write them to the
/// widget, stop. Any failure leaves the previous numbers in place, and the
/// widget labels them as old instead of showing them as today's.
@pragma('vm:entry-point')
Future<void> widgetRefreshMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  await refreshOwnerWidget();
}

/// Everything the widget draws, from one overview and one week of sales.
///
/// [overview] and [branch] are passed when the home screen already has them so
/// a screen refresh does not ask the server twice.
Future<OwnerWidgetData?> loadWidgetData({
  Overview? overview,
  String? branch,
}) async {
  try {
    final session = await SessionStore().read();
    if (session == null || session.token.isEmpty) return null;
    final client = ApiClient()..setToken(session.token);

    final today = overview ??
        Overview.fromJson(await client.get(
          '/owner/overview',
          query: {'branch_id': ?session.branchId},
        ));

    final week = SalesReport.fromJson(await client.get(
      '/owner/reports/sales',
      query: {
        'period': 'week',
        'section': 'sales',
        'branch_id': ?session.branchId,
      },
    ));

    final series = week.series
        .map((point) => point.value.asDouble)
        .where((value) => value >= 0)
        .toList(growable: false);
    final spark = series.length > 7
        ? series.sublist(series.length - 7)
        : series;
    final average = spark.isEmpty
        ? 0.0
        : spark.reduce((a, b) => a + b) / spark.length;

    final generatedAt = today.generatedAt ?? DateTime.now();
    return OwnerWidgetData(
      branch: branch ?? session.restaurantName,
      amount: today.sales.formatted,
      currency: AppConfig.currency,
      orders: today.orders,
      // The widget's chip has a fixed shape, so it keeps a number here; the
      // home screen is where «مفيش بيانات امبارح» is said out loud.
      deltaPct: today.vsYesterdayPct ?? 0,
      spark: spark,
      updatedLabel: 'آخر تحديث ${_clock(generatedAt)}',
      // No daily target exists, so the ring compares today with the average of
      // the last seven days.
      targetPct: average > 0 ? today.sales.asDouble / average : null,
    );
  } on Object catch (error) {
    debugPrint('widget data skipped: $error');
    return null;
  }
}

/// Returns true when fresh numbers reached the widget.
Future<bool> refreshOwnerWidget({Overview? overview, String? branch}) async {
  final data = await loadWidgetData(overview: overview, branch: branch);
  if (data == null) return false;
  await OwnerWidgetSync.update(
    data,
    currency: AppConfig.currency,
    updatedAt: DateTime.now(),
  );
  return true;
}

String _clock(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final suffix = local.hour < 12 ? 'ص' : 'م';
  return '$hour:$minute $suffix';
}
