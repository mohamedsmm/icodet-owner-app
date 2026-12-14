/// Mock payloads for the /owner/* endpoints, shaped exactly like BACKEND.md.
///
/// Everything here is temporary: once the owner routes are live on production
/// the mock is only reached for a route the server still answers 404 to.
class MockOwnerApi {
  const MockOwnerApi._();

  static Map<String, dynamic>? handle(String path, Map<String, dynamic>? query) {
    if (path == '/owner/overview') {
      return overview(branchId: _int(query?['branch_id']));
    }
    if (path == '/owner/approval-requests') {
      final decided = query?['status'] == 'decided';
      return {
        'requests': decided ? _decided : _pending,
        'generated_at': DateTime.now().toIso8601String(),
      };
    }
    if (RegExp(r'^/owner/approval-requests/[^/]+/decide$').hasMatch(path)) {
      return {'status': 'ok'};
    }
    return null;
  }

  static List<Map<String, Object?>> get _pending {
    final now = DateTime.now();
    return [
      {
        'uuid': 'demo-1',
        'action': 'discount',
        'amount': 310.0,
        'order_id': 1043,
        'reason': 'عميل دائم، تأخر الطلب 40 دقيقة',
        'meta': {'table': 'طاولة 7'},
        'cashier': 'سارة',
        'branch': 'المعادي',
        'status': 'pending',
        'expires_at': now.add(const Duration(seconds: 252)).toIso8601String(),
        'created_at': now.subtract(const Duration(seconds: 48)).toIso8601String(),
      },
      {
        'uuid': 'demo-2',
        'action': 'cancel_paid',
        'amount': 485.0,
        'order_id': 1039,
        'reason': 'العميل ألغى قبل التحضير',
        'meta': {'table': 'تيك أواي'},
        'cashier': 'كريم',
        'branch': 'مدينة نصر',
        'status': 'pending',
        'expires_at': now.add(const Duration(seconds: 167)).toIso8601String(),
        'created_at': now.subtract(const Duration(seconds: 133)).toIso8601String(),
      },
      {
        'uuid': 'demo-3',
        'action': 'refund',
        'amount': 120.0,
        'order_id': 1021,
        'reason': null,
        'meta': {'table': 'بطاقة'},
        'cashier': 'سارة',
        'branch': 'المعادي',
        'status': 'pending',
        'expires_at': now.add(const Duration(seconds: 58)).toIso8601String(),
        'created_at': now.subtract(const Duration(seconds: 242)).toIso8601String(),
      },
    ];
  }

  static const List<Map<String, Object?>> _decided = [
    {
      'uuid': 'demo-4',
      'action': 'discount',
      'amount': 90.0,
      'order_id': 1012,
      'status': 'approved',
      'decided_at': '2026-12-14T14:15:00+02:00',
    },
    {
      'uuid': 'demo-5',
      'action': 'cancel_paid',
      'amount': 610.0,
      'order_id': 1008,
      'status': 'rejected',
      'decided_at': '2026-12-14T13:40:00+02:00',
    },
    {
      'uuid': 'demo-6',
      'action': 'refund',
      'amount': 75.0,
      'order_id': 1004,
      'status': 'expired',
      'decided_at': '2026-12-14T13:05:00+02:00',
    },
  ];

  static int? _int(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static Map<String, dynamic> overview({int? branchId}) {
    final branches = _branches;
    final selected = branchId == null
        ? null
        : branches.firstWhere(
            (b) => b['id'] == branchId,
            orElse: () => branches.first,
          );
    final sales = selected == null
        ? branches.fold<double>(0, (sum, b) => sum + (b['sales'] as double))
        : selected['sales'] as double;
    final orders = selected == null
        ? branches.fold<int>(0, (sum, b) => sum + (b['orders'] as int))
        : selected['orders'] as int;
    final tablesBusy = selected == null
        ? branches.fold<int>(0, (sum, b) => sum + (b['busy'] as int))
        : selected['busy'] as int;
    final tablesTotal = selected == null
        ? branches.fold<int>(0, (sum, b) => sum + (b['total'] as int))
        : selected['total'] as int;
    final delta = selected == null ? 12 : selected['delta'] as int;

    return {
      'sales': sales,
      'orders': orders,
      'avg_ticket': orders == 0 ? 0 : double.parse((sales / orders).toStringAsFixed(2)),
      'tables': {'busy': tablesBusy, 'total': tablesTotal},
      'vs_yesterday_same_time_pct': delta,
      'forecast_end_of_day': (sales * 1.17 / 100).round() * 100,
      'hourly': _hourly,
      'branches': branches
          .map((b) => {
                'id': b['id'],
                'name': b['name'],
                'sales': b['sales'],
                'delta_pct': b['delta'],
                'shift_open': b['shift_open'],
                'online': b['online'],
              })
          .toList(),
      'alerts': {
        'pending_approvals': 3,
        'nearest_expiry_seconds': 58,
        'fraud_high_open': 2,
        'shortages': [
          {
            'session_id': 1,
            'branch': 'المعادي',
            'cashier': 'محمود',
            'amount': -320.0,
          }
        ],
        'devices_offline': [
          {
            'id': 9,
            'name': 'كاشير 1',
            'branch': 'الشيخ زايد',
            'last_sync_at': DateTime.now()
                .subtract(const Duration(minutes: 47))
                .toIso8601String(),
          }
        ],
        'devices_pending': 1,
        'stock_low': 0,
      },
      'unread_notifications': 3,
      'generated_at': DateTime.now().toIso8601String(),
    };
  }

  static const List<Map<String, Object>> _branches = [
    {
      'id': 1,
      'name': 'المعادي',
      'sales': 21400.0,
      'orders': 82,
      'busy': 7,
      'total': 10,
      'delta': 8,
      'shift_open': true,
      'online': true,
    },
    {
      'id': 2,
      'name': 'مدينة نصر',
      'sales': 18250.0,
      'orders': 68,
      'busy': 5,
      'total': 8,
      'delta': 21,
      'shift_open': true,
      'online': true,
    },
    {
      'id': 3,
      'name': 'الشيخ زايد',
      'sales': 8600.0,
      'orders': 36,
      'busy': 2,
      'total': 4,
      'delta': -6,
      'shift_open': true,
      'online': false,
    },
  ];

  static const List<Map<String, Object>> _hourly = [
    {'hour': 12, 'sales': 2100.0},
    {'hour': 13, 'sales': 3600.0},
    {'hour': 14, 'sales': 4200.0},
    {'hour': 15, 'sales': 2800.0},
    {'hour': 16, 'sales': 1900.0},
    {'hour': 17, 'sales': 2600.0},
    {'hour': 18, 'sales': 3400.0},
    {'hour': 19, 'sales': 4100.0},
    {'hour': 20, 'sales': 5400.0},
    {'hour': 21, 'sales': 6100.0},
    {'hour': 22, 'sales': 4900.0},
    {'hour': 23, 'sales': 3050.0},
  ];
}
