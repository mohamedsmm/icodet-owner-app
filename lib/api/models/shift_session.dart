import 'package:owner/core/money.dart';

class ShiftSession {
  const ShiftSession({
    required this.id,
    required this.cashier,
    required this.branch,
    required this.isOpen,
    required this.expected,
    required this.counted,
    required this.cashIn,
    required this.cashOut,
    required this.cashSales,
    required this.orders,
    required this.approved,
    required this.openedAt,
    required this.closedAt,
    required this.tolerance,
    this.status = '',
  });

  final int id;
  final String cashier;
  final String branch;
  final bool isOpen;
  final Money expected;

  /// Null while the shift is still open.
  final Money? counted;
  final Money cashIn;
  final Money cashOut;
  final Money cashSales;
  final int orders;
  final bool approved;
  final DateTime? openedAt;
  final DateTime? closedAt;

  /// open | pending_approval | closed, straight from the server.
  final String status;

  /// A shift the cashier closed but the owner has not approved yet.
  bool get isPendingApproval => status == 'pending_approval';

  /// Allowed shortage from the cash settings, in piastres.
  final Money tolerance;

  /// Positive means the drawer is short.
  Money? get difference {
    final actual = counted;
    if (actual == null) return null;
    return Money(expected.piastres - actual.piastres);
  }

  bool get hasShortage => (difference?.piastres ?? 0) > 0;

  bool get withinTolerance =>
      (difference?.piastres ?? 0) <= tolerance.piastres;

  factory ShiftSession.fromJson(Map<String, dynamic> json) {
    final counted = json['counted'] ?? json['counted_cash'];
    final tolerance = json['tolerance'] ?? json['shortage_tolerance'];
    return ShiftSession(
      id: (json['id'] as num?)?.toInt() ?? 0,
      cashier: (json['cashier'] ??
              json['user_name'] ??
              (json['user'] is Map ? (json['user'] as Map)['name'] : null) ??
              '')
          .toString(),
      branch: (json['branch'] ??
              json['branch_name'] ??
              (json['branch'] is Map ? (json['branch'] as Map)['name'] : null) ??
              '')
          .toString(),
      status: (json['status'] ?? '').toString(),
      isOpen: json['is_open'] == true || json['status'] == 'open',
      expected: Money.fromApi(json['expected'] ?? json['expected_cash']),
      counted: counted == null ? null : Money.fromApi(counted),
      cashIn: Money.fromApi(json['cash_in']),
      cashOut: Money.fromApi(json['cash_out'] ?? json['expenses']),
      cashSales: Money.fromApi(json['cash_sales']),
      orders: (json['orders'] as num?)?.toInt() ?? 0,
      approved: json['approved'] == true,
      openedAt: DateTime.tryParse((json['opened_at'] ?? '').toString()),
      closedAt: DateTime.tryParse((json['closed_at'] ?? '').toString()),
      tolerance: tolerance == null
          ? const Money(20000)
          : Money.fromApi(tolerance),
    );
  }
}
