import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:owner/api/models/calls_report.dart';
import 'package:owner/features/calls/ui/calls_day_chart.dart';

/// A series with every day present, `values[i]` for day `from + i`.
List<CallsDay> _series(DateTime from, List<int> values) => [
      for (final (index, value) in values.indexed)
        CallsDay(
          date: from.add(Duration(days: index)),
          incoming: value,
          answered: value,
          missed: 0,
        ),
    ];

Future<void> _pump(WidgetTester tester, List<CallsBucket> buckets) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: CallsDayChart(buckets: buckets),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  // 90 days, so the chart buckets by week: 13 columns.
  final ninety = _series(DateTime(2026, 9, 16), [
    28, 22, 17, 13, 11, 9, 6,
    0, 0, 0, 0, 0, 0, 0,
    34, 27, 21, 16, 12, 10, 7,
    25, 19, 15, 0, 0, 24, 18,
    ...List.filled(62, 8),
  ]);
  final weekly = callsBuckets(ninety);

  // Two weeks: the daily view.
  final fortnight = _series(DateTime(2026, 12, 1), [
    12, 0, 8, 21, 17, 0, 9, 14, 6, 0, 3, 11, 19, 5,
  ]);
  final daily = callsBuckets(fortnight);

  test('90 days become 13 weekly buckets that cover the range', () {
    expect(ninety.length, 90);
    expect(weekly.length, 13);
    expect(weekly.first.start, DateTime(2026, 9, 16));
    expect(weekly.fold(0, (sum, bucket) => sum + bucket.days), 90);
    expect(weekly.last.days, 90 - 12 * 7);
  });

  test('14 days stay one bucket per day', () {
    expect(daily.length, 14);
    expect(daily.every((bucket) => bucket.days == 1), isTrue);
  });

  testWidgets('one column is drawn per bucket', (tester) async {
    await _pump(tester, weekly);
    final columns = <int>[];
    for (var i = 0; i < weekly.length; i++) {
      final finder = find.byKey(ValueKey('calls-column-$i'));
      expect(finder, findsOneWidget, reason: 'bucket $i has no column');
      columns.add(i);
    }
    expect(columns.length, weekly.length);
    expect(find.byKey(ValueKey('calls-column-${weekly.length}')), findsNothing);
  });

  testWidgets('columns sit on one even grid', (tester) async {
    await _pump(tester, weekly);
    final rects = [
      for (var i = 0; i < weekly.length; i++)
        tester.getRect(find.byKey(ValueKey('calls-column-$i'))),
    ];
    final centers = rects.map((rect) => rect.center.dx).toList();
    final step = centers[1] - centers[0];
    for (var i = 1; i < centers.length; i++) {
      expect(
        centers[i] - centers[i - 1],
        moreOrLessEquals(step, epsilon: .5),
        reason: 'column $i is off the grid',
      );
    }
    // Every bar shares one width and one baseline.
    for (final rect in rects) {
      expect(rect.width, moreOrLessEquals(rects.first.width, epsilon: .01));
      expect(rect.bottom, moreOrLessEquals(rects.first.bottom, epsilon: .01));
    }
  });

  testWidgets('a label is centred under its own column', (tester) async {
    await _pump(tester, weekly);
    for (var i = 0; i < weekly.length; i++) {
      if (!CallsDayChart(buckets: weekly).labelsAt(i)) continue;
      final column = tester.getRect(find.byKey(ValueKey('calls-column-$i')));
      final label = tester.getRect(find.byKey(ValueKey('calls-label-$i')));
      expect(
        label.center.dx,
        moreOrLessEquals(column.center.dx, epsilon: .5),
        reason: 'label $i does not sit under its column',
      );
      expect(label.top, greaterThan(column.bottom));
    }
  });

  testWidgets('equal values draw equal bars on one scale', (tester) async {
    await _pump(tester, weekly);
    final heights = <int, double>{};
    for (var i = 0; i < weekly.length; i++) {
      final rect = tester.getRect(find.byKey(ValueKey('calls-column-$i')));
      heights[i] = rect.height;
    }
    final peak = weekly.map((bucket) => bucket.incoming).reduce((a, b) => a > b ? a : b);
    for (var i = 0; i < weekly.length; i++) {
      final value = weekly[i].incoming;
      if (value == 0) continue;
      final expected = CallsDayChart.barHeight(value, peak);
      expect(
        heights[i],
        moreOrLessEquals(expected, epsilon: .5),
        reason: 'bucket $i ($value calls) is off the shared scale',
      );
    }
    // Same value, same height wherever it appears.
    final byValue = <int, Set<int>>{};
    for (var i = 0; i < weekly.length; i++) {
      byValue.putIfAbsent(weekly[i].incoming, () => {}).add(heights[i]!.round());
    }
    for (final entry in byValue.entries) {
      expect(entry.value.length, 1, reason: 'value ${entry.key} drew two heights');
    }
  });

  testWidgets('numbers and dates thin out past eight columns', (tester) async {
    await _pump(tester, weekly);
    expect(weekly.length, greaterThanOrEqualTo(CallsDayChart.sparseFrom));
    var labelled = 0;
    for (var i = 0; i < weekly.length; i++) {
      final hasLabel = find.byKey(ValueKey('calls-label-$i')).evaluate().isNotEmpty;
      expect(hasLabel, i.isEven, reason: 'label $i should only appear on even columns');
      if (hasLabel) labelled++;
    }
    expect(labelled, (weekly.length + 1) ~/ 2);

    // No two numbers may touch: neighbours are two columns apart.
    final numbers = [
      for (var i = 0; i < weekly.length; i++)
        if (find.byKey(ValueKey('calls-value-$i')).evaluate().isNotEmpty)
          tester.getRect(find.byKey(ValueKey('calls-value-$i'))),
    ];
    for (var i = 1; i < numbers.length; i++) {
      expect(
        numbers[i].left,
        greaterThanOrEqualTo(numbers[i - 1].right),
        reason: 'numbers $i and ${i - 1} overlap',
      );
    }
  });

  testWidgets('eight columns or fewer label every column', (tester) async {
    final week = callsBuckets(_series(DateTime(2026, 12, 8), [31, 24, 18, 0, 0, 0, 0]));
    await _pump(tester, week);
    for (var i = 0; i < week.length; i++) {
      expect(find.byKey(ValueKey('calls-label-$i')), findsOneWidget);
      expect(find.byKey(ValueKey('calls-value-$i')), findsOneWidget);
    }
  });

  testWidgets('every bucket owns a slot, quiet ones included', (tester) async {
    await _pump(tester, weekly);
    final empty = weekly.indexWhere((bucket) => bucket.incoming == 0);
    expect(empty, isNot(-1));
    expect(
      tester.getRect(find.byKey(ValueKey('calls-column-$empty'))).height,
      0,
      reason: 'no calls means no bar',
    );
    for (var i = 0; i < weekly.length; i++) {
      final slot = tester.getRect(find.byKey(ValueKey('calls-slot-$i')));
      expect(slot.height, CallsDayChart.barMaxHeight);
      final column = tester.getRect(find.byKey(ValueKey('calls-column-$i')));
      expect(
        slot.center.dx,
        moreOrLessEquals(column.center.dx, epsilon: .01),
        reason: 'slot $i is not behind its bar',
      );
    }
  });

  testWidgets('the daily view keeps a zero-height bar for a quiet day', (tester) async {
    await _pump(tester, daily);
    final empty = daily.indexWhere((bucket) => bucket.incoming == 0);
    expect(empty, isNot(-1));
    expect(
      tester.getRect(find.byKey(ValueKey('calls-column-$empty'))).height,
      0,
    );
    // Fourteen columns thin out to every other label, the same rule as the
    // weekly view.
    expect(
      find.byKey(ValueKey('calls-label-$empty')).evaluate().isNotEmpty,
      empty.isEven,
    );
  });
}
