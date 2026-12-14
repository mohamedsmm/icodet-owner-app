import 'package:owner/core/money.dart';

class HourPoint {
  const HourPoint({required this.hour, required this.sales});

  final int hour;
  final Money sales;
}

class BranchOverview {
  const BranchOverview({
    required this.id,
    required this.name,
    required this.sales,
    required this.deltaPct,
    required this.shiftOpen,
    required this.online,
  });

  final int id;
  final String name;
  final Money sales;
  final double deltaPct;
  final bool shiftOpen;
  final bool online;
}

class ShortageAlert {
  const ShortageAlert({
    required this.sessionId,
    required this.branch,
    required this.cashier,
    required this.amount,
  });

  final int sessionId;
  final String branch;
  final String cashier;
  final Money amount;
}

class OfflineDeviceAlert {
  const OfflineDeviceAlert({
    required this.id,
    required this.name,
    required this.branch,
    required this.lastSyncAt,
  });

  final int id;
  final String name;
  final String branch;
  final DateTime? lastSyncAt;
}

class OverviewAlerts {
  const OverviewAlerts({
    required this.pendingApprovals,
    required this.nearestExpirySeconds,
    required this.fraudHighOpen,
    required this.shortages,
    required this.devicesOffline,
    required this.devicesPending,
    required this.stockLow,
  });

  final int pendingApprovals;
  final int? nearestExpirySeconds;
  final int fraudHighOpen;
  final List<ShortageAlert> shortages;
  final List<OfflineDeviceAlert> devicesOffline;
  final int devicesPending;
  final int stockLow;

  static const empty = OverviewAlerts(
    pendingApprovals: 0,
    nearestExpirySeconds: null,
    fraudHighOpen: 0,
    shortages: [],
    devicesOffline: [],
    devicesPending: 0,
    stockLow: 0,
  );
}

class Overview {
  const Overview({
    required this.sales,
    required this.orders,
    required this.avgTicket,
    required this.tablesBusy,
    required this.tablesTotal,
    required this.vsYesterdayPct,
    required this.sameWeekdayAvg,
    required this.hourly,
    required this.branches,
    required this.alerts,
    required this.unreadNotifications,
    required this.generatedAt,
  });

  final Money sales;
  final int orders;
  final Money avgTicket;
  final int tablesBusy;
  final int tablesTotal;
  /// Null when the server had nothing to compare with yesterday.
  final double? vsYesterdayPct;
  /// The average of the same weekday over the last four weeks. Null when the
  /// restaurant has not been open long enough to have one.
  final Money? sameWeekdayAvg;
  final List<HourPoint> hourly;
  final List<BranchOverview> branches;
  final OverviewAlerts alerts;
  final int unreadNotifications;
  final DateTime? generatedAt;

  factory Overview.fromJson(Map<String, dynamic> json) {
    final tables = _map(json['tables']);
    final alerts = _map(json['alerts']);
    return Overview(
      sales: Money.fromApi(json['sales']),
      orders: _int(json['orders']),
      avgTicket: Money.fromApi(json['avg_ticket']),
      tablesBusy: _int(tables['busy']),
      tablesTotal: _int(tables['total']),
      vsYesterdayPct: _nullableDouble(json['vs_yesterday_same_time_pct']),
      sameWeekdayAvg: json['same_weekday_avg_4w'] == null
          ? null
          : Money.fromApi(json['same_weekday_avg_4w']),
      hourly: _list(json['hourly'])
          .map((e) => HourPoint(
                hour: _int(_map(e)['hour']),
                sales: Money.fromApi(_map(e)['sales']),
              ))
          .toList(growable: false),
      branches: _list(json['branches'])
          .map((e) => BranchOverview(
                id: _int(_map(e)['id']),
                name: (_map(e)['name'] ?? '').toString(),
                sales: Money.fromApi(_map(e)['sales']),
                deltaPct: _double(_map(e)['delta_pct']),
                shiftOpen: _map(e)['shift_open'] == true,
                online: _map(e)['online'] != false,
              ))
          .toList(growable: false),
      alerts: OverviewAlerts(
        pendingApprovals: _int(alerts['pending_approvals']),
        nearestExpirySeconds: alerts['nearest_expiry_seconds'] == null
            ? null
            : _int(alerts['nearest_expiry_seconds']),
        fraudHighOpen: _int(alerts['fraud_high_open']),
        shortages: _list(alerts['shortages'])
            .map((e) => ShortageAlert(
                  sessionId: _int(_map(e)['session_id']),
                  branch: (_map(e)['branch'] ?? '').toString(),
                  cashier: (_map(e)['cashier'] ?? '').toString(),
                  amount: Money.fromApi(_map(e)['amount']),
                ))
            .toList(growable: false),
        devicesOffline: _list(alerts['devices_offline'])
            .map((e) => OfflineDeviceAlert(
                  id: _int(_map(e)['id']),
                  name: (_map(e)['name'] ?? '').toString(),
                  branch: (_map(e)['branch'] ?? '').toString(),
                  lastSyncAt: DateTime.tryParse(
                      (_map(e)['last_sync_at'] ?? '').toString()),
                ))
            .toList(growable: false),
        devicesPending: _int(alerts['devices_pending']),
        stockLow: _int(alerts['stock_low']),
      ),
      unreadNotifications: _int(json['unread_notifications']),
      generatedAt: DateTime.tryParse((json['generated_at'] ?? '').toString()),
    );
  }

  static Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  static List<Object?> _list(Object? value) => value is List ? value : const [];

  static int _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _nullableDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static double _double(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
