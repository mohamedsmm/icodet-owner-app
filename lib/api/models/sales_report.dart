import 'package:owner/core/money.dart';

class ReportPeriod {
  const ReportPeriod({required this.from, required this.to, required this.label});

  final DateTime? from;
  final DateTime? to;
  final String label;

  factory ReportPeriod.fromJson(Map<String, dynamic> json) => ReportPeriod(
        from: DateTime.tryParse((json['from'] ?? '').toString()),
        to: DateTime.tryParse((json['to'] ?? '').toString()),
        label: (json['label'] ?? '').toString(),
      );
}

class ReportSummary {
  const ReportSummary({
    required this.gross,
    required this.discounts,
    required this.refunds,
    required this.net,
    required this.tax,
    required this.cost,
    required this.profit,
    required this.orders,
    required this.avgTicket,
  });

  final Money gross;
  final Money discounts;
  final Money refunds;
  final Money net;
  final Money tax;

  /// Null until the inventory module lands (phase 3).
  final Money? cost;
  final Money? profit;
  final int orders;
  final Money avgTicket;

  factory ReportSummary.fromJson(Map<String, dynamic> json) => ReportSummary(
        gross: Money.fromApi(json['gross']),
        discounts: Money.fromApi(json['discounts']),
        refunds: Money.fromApi(json['refunds']),
        net: Money.fromApi(json['net']),
        tax: Money.fromApi(json['tax']),
        cost: json['cost'] == null ? null : Money.fromApi(json['cost']),
        profit: json['profit'] == null ? null : Money.fromApi(json['profit']),
        orders: _int(json['orders']),
        avgTicket: Money.fromApi(json['avg_ticket']),
      );
}

class ReportPrevious {
  const ReportPrevious({
    required this.net,
    required this.orders,
    required this.avgTicket,
    required this.discounts,
    required this.refunds,
  });

  final Money net;
  final int orders;
  final Money avgTicket;
  final Money discounts;
  final Money refunds;

  factory ReportPrevious.fromJson(Map<String, dynamic> json) => ReportPrevious(
        net: Money.fromApi(json['net']),
        orders: _int(json['orders']),
        avgTicket: Money.fromApi(json['avg_ticket']),
        discounts: Money.fromApi(json['discounts']),
        refunds: Money.fromApi(json['refunds']),
      );
}

class SeriesPoint {
  const SeriesPoint({required this.label, required this.value, required this.previous});

  final String label;
  final Money value;
  final Money previous;
}

class SplitRow {
  const SplitRow({required this.key, required this.sales, required this.pct});

  final String key;
  final Money sales;
  final double pct;
}

class BranchRow {
  const BranchRow({required this.id, required this.name, required this.sales, required this.deltaPct});

  final int id;
  final String name;
  final Money sales;
  final double deltaPct;
}

class SalesReport {
  const SalesReport({
    required this.period,
    required this.summary,
    required this.previous,
    required this.series,
    required this.orderTypes,
    required this.paymentMethods,
    required this.branches,
  });

  final ReportPeriod period;
  final ReportSummary summary;
  final ReportPrevious previous;
  final List<SeriesPoint> series;
  final List<SplitRow> orderTypes;
  final List<SplitRow> paymentMethods;
  final List<BranchRow> branches;

  factory SalesReport.fromJson(Map<String, dynamic> json) => SalesReport(
        period: ReportPeriod.fromJson(_map(json['period'])),
        summary: ReportSummary.fromJson(_map(json['summary'])),
        previous: ReportPrevious.fromJson(_map(json['previous'])),
        series: _list(json['series'])
            .map((e) => SeriesPoint(
                  label: (_map(e)['label'] ?? '').toString(),
                  value: Money.fromApi(_map(e)['value']),
                  previous: Money.fromApi(_map(e)['previous']),
                ))
            .toList(growable: false),
        orderTypes: _list(json['order_types'])
            .map((e) => SplitRow(
                  key: (_map(e)['key'] ?? '').toString(),
                  sales: Money.fromApi(_map(e)['sales']),
                  pct: _double(_map(e)['pct']),
                ))
            .toList(growable: false),
        paymentMethods: _list(json['payment_methods'])
            .map((e) => SplitRow(
                  key: (_map(e)['key'] ?? '').toString(),
                  sales: Money.fromApi(_map(e)['sales']),
                  pct: _double(_map(e)['pct']),
                ))
            .toList(growable: false),
        branches: _list(json['branches'])
            .map((e) => BranchRow(
                  id: _int(_map(e)['id']),
                  name: (_map(e)['name'] ?? '').toString(),
                  sales: Money.fromApi(_map(e)['sales']),
                  deltaPct: _double(_map(e)['delta_pct']),
                ))
            .toList(growable: false),
      );
}

/// Change from the previous period, as a percentage. Null when there is no
/// previous value to compare against.
double? changePct(int current, int previous) {
  if (previous == 0) return null;
  return (current - previous) / previous * 100;
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

List<Object?> _list(Object? value) => value is List ? value : const [];

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _double(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

class ItemRow {
  const ItemRow({
    required this.id,
    required this.name,
    required this.qty,
    required this.sales,
    required this.profit,
    required this.marginPct,
  });

  final int id;
  final String name;
  final int qty;
  final Money sales;
  final Money? profit;

  /// Null until item cost exists (phase 3 inventory module).
  final double? marginPct;

  bool get lowMargin => marginPct != null && marginPct! < 40;

  factory ItemRow.fromJson(Map<String, dynamic> json) => ItemRow(
        id: _int(json['id']),
        name: (json['name'] ?? '').toString(),
        qty: _int(json['qty']),
        sales: Money.fromApi(json['sales']),
        profit: json['profit'] == null ? null : Money.fromApi(json['profit']),
        marginPct:
            json['margin_pct'] == null ? null : _double(json['margin_pct']),
      );
}

class StaffRow {
  const StaffRow({
    required this.id,
    required this.name,
    required this.sales,
    required this.orders,
    required this.discountPct,
    required this.cancels,
    required this.flag,
  });

  final int id;
  final String name;
  final Money sales;
  final int orders;
  final double discountPct;
  final int cancels;

  /// True when discounts or cancels are above twice the branch average.
  final bool flag;

  factory StaffRow.fromJson(Map<String, dynamic> json) => StaffRow(
        id: _int(json['id']),
        name: (json['name'] ?? '').toString(),
        sales: Money.fromApi(json['sales']),
        orders: _int(json['orders']),
        discountPct: _double(json['discount_pct']),
        cancels: _int(json['cancels']),
        flag: json['flag'] == true,
      );
}

class Heatmap {
  const Heatmap({
    required this.days,
    required this.hours,
    required this.values,
  });

  final List<String> days;
  final List<int> hours;
  final List<List<int>> values;

  int get maxValue {
    var max = 0;
    for (final row in values) {
      for (final value in row) {
        if (value > max) max = value;
      }
    }
    return max;
  }

  factory Heatmap.fromJson(Map<String, dynamic> json) => Heatmap(
        days: _list(json['days']).map((e) => e.toString()).toList(),
        hours: _list(json['hours']).map(_int).toList(),
        values: _list(json['values'])
            .map((row) => _list(row).map(_int).toList(growable: false))
            .toList(growable: false),
      );
}

class ItemsReport {
  const ItemsReport({required this.period, required this.items});

  final ReportPeriod period;
  final List<ItemRow> items;

  factory ItemsReport.fromJson(Map<String, dynamic> json) => ItemsReport(
        period: ReportPeriod.fromJson(_map(json['period'])),
        items: _list(json['items'])
            .map((e) => ItemRow.fromJson(_map(e)))
            .toList(growable: false),
      );
}

class StaffReport {
  const StaffReport({required this.period, required this.staff});

  final ReportPeriod period;
  final List<StaffRow> staff;

  factory StaffReport.fromJson(Map<String, dynamic> json) => StaffReport(
        period: ReportPeriod.fromJson(_map(json['period'])),
        staff: _list(json['staff'])
            .map((e) => StaffRow.fromJson(_map(e)))
            .toList(growable: false),
      );
}

class HoursReport {
  const HoursReport({required this.period, required this.heatmap});

  final ReportPeriod period;
  final Heatmap heatmap;

  factory HoursReport.fromJson(Map<String, dynamic> json) => HoursReport(
        period: ReportPeriod.fromJson(_map(json['period'])),
        heatmap: Heatmap.fromJson(_map(json['heatmap'])),
      );
}
