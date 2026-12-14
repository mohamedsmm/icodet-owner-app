/// One cashier's call counts for the chosen period.
class CashierCalls {
  const CashierCalls({
    required this.userId,
    required this.name,
    required this.answered,
    required this.missed,
  });

  final int userId;
  final String name;
  final int answered;

  /// Calls nobody claimed while this cashier was signed in on the branch.
  final int missed;

  int get total => answered + missed;

  factory CashierCalls.fromJson(Map<String, dynamic> json) => CashierCalls(
        userId: _int(json['user_id']),
        name: (json['name'] ?? '').toString(),
        answered: _int(json['answered']),
        missed: _int(json['missed']),
      );
}

/// `GET /owner/calls` — per cashier answered/missed plus the branch total of
/// calls nobody answered.
class CallsReport {
  const CallsReport({required this.cashiers, required this.unanswered});

  final List<CashierCalls> cashiers;

  /// Branch-level total of calls that went unanswered.
  final int unanswered;

  bool get isEmpty => cashiers.isEmpty && unanswered == 0;

  factory CallsReport.fromJson(Map<String, dynamic> json) {
    final raw = json['cashiers'];
    final list = raw is List ? raw : const [];
    return CallsReport(
      cashiers: list
          .whereType<Map>()
          .map((e) => CashierCalls.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      unanswered: _int(json['unanswered']),
    );
  }
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
