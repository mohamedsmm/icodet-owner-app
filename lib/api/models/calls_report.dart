/// `GET /owner/reports/calls` — the calls report the calls phone feeds.
///
/// Shape from the pairing doc, section 10.
class CallsPeriodRange {
  const CallsPeriodRange({this.from, this.to, required this.label});

  final DateTime? from;
  final DateTime? to;
  final String label;

  factory CallsPeriodRange.fromJson(Map<String, dynamic> json) =>
      CallsPeriodRange(
        from: DateTime.tryParse((json['from'] ?? '').toString()),
        to: DateTime.tryParse((json['to'] ?? '').toString()),
        label: (json['label'] ?? '').toString(),
      );
}

class CallsBranch {
  const CallsBranch({required this.id, required this.name});

  final int id;
  final String name;

  factory CallsBranch.fromJson(Map<String, dynamic> json) => CallsBranch(
        id: _int(json['id']),
        name: (json['name'] ?? '').toString(),
      );
}

class CallsSummary {
  const CallsSummary({
    required this.incoming,
    required this.answered,
    required this.missed,
    required this.unknown,
    required this.outgoing,
    required this.knownCustomers,
    required this.newNumbers,
    required this.becameOrders,
    required this.avgAnsweredSeconds,
    required this.missedNotCalledBack,
  });

  final int incoming;
  final int answered;
  final int missed;

  /// Incoming calls whose end the phone never sent.
  final int unknown;
  final int outgoing;
  final int knownCustomers;
  final int newNumbers;

  /// Incoming calls from a saved customer who ordered within an hour.
  final int becameOrders;
  final int avgAnsweredSeconds;
  final int missedNotCalledBack;

  bool get hasCalls => incoming > 0 || outgoing > 0;

  factory CallsSummary.fromJson(Map<String, dynamic> json) => CallsSummary(
        incoming: _int(json['incoming']),
        answered: _int(json['answered']),
        missed: _int(json['missed']),
        unknown: _int(json['unknown']),
        outgoing: _int(json['outgoing']),
        knownCustomers: _int(json['known_customers']),
        newNumbers: _int(json['new_numbers']),
        becameOrders: _int(json['became_orders']),
        avgAnsweredSeconds: _int(json['avg_answered_seconds']),
        missedNotCalledBack: _int(json['missed_not_called_back']),
      );
}

class CallsDay {
  const CallsDay({
    required this.date,
    required this.incoming,
    required this.answered,
    required this.missed,
  });

  final DateTime? date;
  final int incoming;
  final int answered;
  final int missed;

  factory CallsDay.fromJson(Map<String, dynamic> json) => CallsDay(
        date: DateTime.tryParse((json['date'] ?? '').toString()),
        incoming: _int(json['incoming']),
        answered: _int(json['answered']),
        missed: _int(json['missed']),
      );
}

class CallsStaffRow {
  const CallsStaffRow({
    required this.id,
    required this.name,
    required this.handled,
    required this.becameOrders,
  });

  final int id;
  final String name;
  final int handled;
  final int becameOrders;

  factory CallsStaffRow.fromJson(Map<String, dynamic> json) => CallsStaffRow(
        id: _int(json['id']),
        name: (json['name'] ?? '').toString(),
        handled: _int(json['handled']),
        becameOrders: _int(json['became_orders']),
      );
}

class MissedCall {
  const MissedCall({
    required this.id,
    required this.number,
    required this.startedAt,
    required this.customerName,
    required this.calledBack,
  });

  final int id;
  final String number;
  final DateTime? startedAt;
  final String? customerName;
  final bool calledBack;

  factory MissedCall.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    return MissedCall(
      id: _int(json['id']),
      number: (json['number'] ?? '').toString(),
      startedAt: DateTime.tryParse((json['started_at'] ?? '').toString()),
      customerName: customer is Map ? (customer['name'] ?? '').toString() : null,
      calledBack: json['called_back'] == true,
    );
  }
}

class CallsReport {
  const CallsReport({
    required this.period,
    required this.branch,
    required this.summary,
    required this.series,
    required this.hours,
    required this.staff,
    required this.missed,
  });

  final CallsPeriodRange period;
  final CallsBranch? branch;
  final CallsSummary summary;

  /// Per day, in the branch's time zone.
  final List<CallsDay> series;

  /// 24 values: incoming calls per hour of the day.
  final List<int> hours;
  final List<CallsStaffRow> staff;

  /// The latest 50 missed calls, newest first.
  final List<MissedCall> missed;

  bool get isEmpty =>
      !summary.hasCalls && staff.isEmpty && missed.isEmpty && series.isEmpty;

  /// Every day in the period, with a zero row where the server sent nothing, so
  /// the chart always reads as the whole period rather than the days that
  /// happened to have calls.
  List<CallsDay> get filledSeries {
    final from = period.from;
    final to = period.to;
    if (from == null || to == null || to.isBefore(from)) return series;

    final byDate = <String, CallsDay>{};
    for (final day in series) {
      final date = day.date;
      if (date != null) byDate[_key(date)] = day;
    }

    final days = <CallsDay>[];
    var cursor = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    var guard = 0;
    while (!cursor.isAfter(end) && guard++ < 400) {
      days.add(
        byDate[_key(cursor)] ??
            CallsDay(date: cursor, incoming: 0, answered: 0, missed: 0),
      );
      cursor = cursor.add(const Duration(days: 1));
    }
    return days;
  }

  static String _key(DateTime value) =>
      '${value.year}-${value.month}-${value.day}';

  factory CallsReport.fromJson(Map<String, dynamic> json) {
    final branch = json['branch'];
    final rawHours = json['hours'];
    return CallsReport(
      period: CallsPeriodRange.fromJson(_map(json['period'])),
      branch: branch is Map
          ? CallsBranch.fromJson(Map<String, dynamic>.from(branch))
          : null,
      summary: CallsSummary.fromJson(_map(json['summary'])),
      series: _list(json['series'])
          .map((e) => CallsDay.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      hours: rawHours is List
          ? rawHours.map(_int).toList(growable: false)
          : const [],
      staff: _list(json['staff'])
          .map((e) => CallsStaffRow.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      missed: _list(json['missed'])
          .map((e) => MissedCall.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
    );
  }
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

List<Map> _list(Object? value) =>
    value is List ? value.whereType<Map>().toList(growable: false) : const [];

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
