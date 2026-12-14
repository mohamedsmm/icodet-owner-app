import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/calls_api.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/features/calls/ui/calls_day_chart.dart';

/// Answers every request with the same body and records what was asked.
class _CapturingAdapter implements HttpClientAdapter {
  _CapturingAdapter(this.body, {this.status = 200});

  final String body;
  final int status;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// The shape the endpoint returns, as the pairing doc describes it.
const _payload = '''
{
  "period": {"from": "2026-12-08", "to": "2026-12-14", "label": "week"},
  "branch": {"id": 27, "name": "مطعم الريف"},
  "summary": {
    "incoming": 140, "answered": 118, "missed": 17, "unknown": 5,
    "outgoing": 22, "known_customers": 96, "new_numbers": 44,
    "became_orders": 81, "avg_answered_seconds": 63,
    "missed_not_called_back": 6
  },
  "series": [
    {"date": "2026-12-12", "incoming": 18, "answered": 15, "missed": 3},
    {"date": "2026-12-13", "incoming": 24, "answered": 21, "missed": 3},
    {"date": "2026-12-14", "incoming": 31, "answered": 27, "missed": 4}
  ],
  "hours": [0,0,0,0,0,0,0,1,3,5,9,12,14,11,7,5,4,3,2,1,0,0,0,0],
  "staff": [{"id": 3, "name": "أحمد محمود", "handled": 44, "became_orders": 31}],
  "missed": [
    {"id": 91, "number": "+201022225184", "started_at": "2026-12-14T09:12:00+02:00",
     "customer": {"name": "سارة علي"}, "called_back": false}
  ]
}
''';

void main() {
  late _CapturingAdapter adapter;
  late CallsApi api;

  CallsApi build(String body, {int status = 200}) {
    adapter = _CapturingAdapter(body, status: status);
    final dio = Dio(BaseOptions(
      baseUrl: 'https://pos.example.test/api/application-integration',
      validateStatus: (_) => true,
    ))
      ..httpClientAdapter = adapter;
    return CallsApi(OwnerApi(
      ApiClient(dio: dio),
      const Session(
        token: 'test-token',
        userName: 'أحمد',
        restaurantName: 'مطعم الريف',
        branchId: 27,
      ),
    ));
  }

  setUp(() {
    api = build(_payload);
  });

  test('a preset sends period and branch only', () async {
    await api.load(period: 'week', branchId: 27);
    final request = adapter.requests.single;
    expect(request.path, '/owner/reports/calls');
    final query = request.uri.queryParameters;
    expect(query['period'], 'week');
    expect(query['branch_id'], '27');
    expect(query.containsKey('from'), isFalse);
    expect(query.containsKey('to'), isFalse);
  });

  test('a custom range sends from and to as plain dates', () async {
    await api.load(
      period: 'custom',
      from: DateTime(2026, 11, 15),
      to: DateTime(2026, 12, 14),
      branchId: 27,
    );
    final query = adapter.requests.single.uri.queryParameters;
    expect(query['period'], 'custom');
    expect(query['from'], '2026-11-15');
    expect(query['to'], '2026-12-14');
  });

  test('the documented payload parses field by field', () async {
    final result = await api.load(period: 'week', branchId: 27);
    expect(result, isA<ApiOk>());
    final report = (result as ApiOk).value;

    expect(report.period.from, DateTime(2026, 12, 8));
    expect(report.period.to, DateTime(2026, 12, 14));
    expect(report.branch?.name, 'مطعم الريف');
    expect(report.summary.incoming, 140);
    expect(report.summary.answered, 118);
    expect(report.summary.missed, 17);
    expect(report.summary.unknown, 5);
    expect(report.summary.outgoing, 22);
    expect(report.summary.knownCustomers, 96);
    expect(report.summary.newNumbers, 44);
    expect(report.summary.becameOrders, 81);
    expect(report.summary.avgAnsweredSeconds, 63);
    expect(report.summary.missedNotCalledBack, 6);
    expect(report.series.length, 3);
    expect(report.hours.length, 24);
    expect(report.hours[11], 12);
    expect(report.staff.single.name, 'أحمد محمود');
    expect(report.staff.single.handled, 44);
    expect(report.staff.single.becameOrders, 31);
    expect(report.missed.single.number, '+201022225184');
    expect(report.missed.single.customerName, 'سارة علي');
    expect(report.missed.single.calledBack, isFalse);
    expect(report.isEmpty, isFalse);
  });

  test('the series fills the days the server left out', () async {
    final result = await api.load(period: 'week', branchId: 27);
    final report = (result as ApiOk).value;
    final days = report.filledSeries;
    expect(days.length, 7, reason: '8/12 through 14/12 inclusive');
    expect(days.first.date, DateTime(2026, 12, 8));
    expect(days.first.incoming, 0, reason: 'no calls that day');
    expect(days.last.incoming, 31);
  });

  test('an empty branch is an empty report, not an error', () async {
    api = build('''
      {"period": {"from": "2026-12-14", "to": "2026-12-14", "label": "today"},
       "branch": {"id": 27, "name": "مطعم الريف"},
       "summary": {"incoming": 0, "answered": 0, "missed": 0, "unknown": 0,
                   "outgoing": 0, "known_customers": 0, "new_numbers": 0,
                   "became_orders": 0, "avg_answered_seconds": 0,
                   "missed_not_called_back": 0},
       "series": [], "hours": [], "staff": [], "missed": []}
    ''');
    final result = await api.load(period: 'today', branchId: 27);
    expect(result, isA<ApiOk>());
    expect((result as ApiOk).value.isEmpty, isTrue);
  });

  test('a missing route is reported, never replaced by mock numbers', () async {
    api = build('{"message": "The route could not be found."}', status: 404);
    final result = await api.load(period: 'week', branchId: 27);
    expect(result, isA<ApiFailure>());
  });

  test('the captured server body parses as a real empty period', () async {
    // The owner account's own response, saved as it arrived: every number is
    // zero because no call has been recorded on that branch yet.
    final body = File('test/fixtures/calls_real.json').readAsStringSync();
    api = build(body);
    final result = await api.load(period: 'week', branchId: 3);
    expect(result, isA<ApiOk>());
    final report = (result as ApiOk).value;

    expect(report.period.from, DateTime(2026, 12, 8));
    expect(report.period.to, DateTime(2026, 12, 14));
    expect(report.branch?.name, 'الفرع الرئيسي');
    expect(report.summary.hasCalls, isFalse);
    expect(report.summary.incoming, 0);
    expect(report.summary.avgAnsweredSeconds, 0);
    expect(report.hours.length, 24);
    expect(report.hours.every((value) => value == 0), isTrue);
    expect(report.staff, isEmpty);
    expect(report.missed, isEmpty);

    // Seven zero days, not a missing series: the chart has nothing to divide by
    // and must not produce a NaN or an infinity.
    final days = report.filledSeries;
    expect(days.length, 7);
    expect(days.every((day) => day.incoming == 0), isTrue);

    final buckets = callsBuckets(days);
    expect(buckets.length, 7);
    final peak = buckets.fold(1, (top, bucket) => bucket.incoming > top ? bucket.incoming : top);
    expect(peak, 1, reason: 'an empty chart still has a safe denominator');
    for (final bucket in buckets) {
      final height = CallsDayChart.barHeight(bucket.incoming, peak);
      expect(height, 0);
      expect(height.isNaN || height.isInfinite, isFalse);
    }
  });
}
