import 'dart:io';

import 'package:share_plus/share_plus.dart';

import '../../../core/money.dart';
import 'package:owner/api/models/sales_report.dart';

/// Builds a CSV of the report on screen and hands it to the share sheet.
///
/// The file is written to the app's temp folder, so nothing leaves the phone
/// until the owner picks where to send it.
class ReportExport {
  const ReportExport._();

  static Future<void> shareCsv({
    required String section,
    required String period,
    required String branchName,
    required String notAvailable,
    required String currency,
    SalesReport? sales,
    ItemsReport? items,
    StaffReport? staff,
    HoursReport? hours,
  }) async {
    final rows = <List<String>>[
      ['القسم', section],
      ['الفترة', period],
      ['الفرع', branchName],
      [],
      ...switch (section) {
        'items' => _items(items, notAvailable, currency),
        'staff' => _staff(staff, currency),
        'hours' => _hours(hours),
        _ => _sales(sales, notAvailable, currency),
      },
    ];
    final csv = rows.map(_line).join('\r\n');
    final file = File(
      '${Directory.systemTemp.path}/icodet-report-$section-$period.csv',
    );
    await file.writeAsString(csv, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'تقرير $section · $period',
      ),
    );
  }

  static List<List<String>> _sales(
    SalesReport? report,
    String notAvailable,
    String currency,
  ) {
    if (report == null) return const [];
    final s = report.summary;
    return [
      ['البند', 'القيمة ($currency)'],
      ['إجمالي المبيعات', s.gross.formatted],
      ['الخصومات', s.discounts.formatted],
      ['المرتجعات', s.refunds.formatted],
      ['الصافي', s.net.formatted],
      ['الضريبة', s.tax.formatted],
      ['الطلبات', '${s.orders}'],
      ['متوسط الفاتورة', s.avgTicket.formatted],
      [],
      ['الفترة', 'الصافي', 'السابق'],
      for (final point in report.series)
        [point.label, point.value.formatted, point.previous.formatted],
    ];
  }

  static List<List<String>> _items(
    ItemsReport? report,
    String notAvailable,
    String currency,
  ) {
    if (report == null) return const [];
    return [
      ['الصنف', 'الكمية', 'المبيعات ($currency)'],
      for (final item in report.items)
        [item.name, '${item.qty}', item.sales.formatted],
    ];
  }

  static List<List<String>> _staff(StaffReport? report, String currency) {
    if (report == null) return const [];
    return [
      ['الموظف', 'المبيعات ($currency)', 'الطلبات', 'الخصم %', 'الإلغاءات'],
      for (final row in report.staff)
        [
          row.name,
          row.sales.formatted,
          '${row.orders}',
          formatPercent(row.discountPct),
          '${row.cancels}',
        ],
    ];
  }

  static List<List<String>> _hours(HoursReport? report) {
    if (report == null) return const [];
    final heat = report.heatmap;
    return [
      ['الساعة', ...heat.days],
      for (var i = 0; i < heat.hours.length; i++)
        [
          '${heat.hours[i]}',
          for (var d = 0; d < heat.days.length; d++)
            '${i < heat.values.length && d < heat.values[i].length ? heat.values[i][d] : 0}',
        ],
    ];
  }

  static String _line(List<String> cells) =>
      cells.map((cell) => '"${cell.replaceAll('"', '""')}"').join(',');
}
