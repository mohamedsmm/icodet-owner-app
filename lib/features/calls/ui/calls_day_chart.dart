import 'package:material_ui/material_ui.dart';

import '../../../core/ui/tokens.dart';
import '../../../core/ui/widgets.dart';
import 'package:owner/api/models/calls_report.dart';

/// A range longer than this many days is charted by week, not by day.
const callsDailyMaxDays = 14;

/// One column of the day chart: a single day, or a block of days.
class CallsBucket {
  const CallsBucket({
    required this.start,
    required this.days,
    required this.incoming,
    required this.missed,
  });

  /// First day of the bucket; printed under the column.
  final DateTime start;

  /// How many days the bucket covers.
  final int days;
  final int incoming;
  final int missed;
}

/// Groups the filled series into the columns the chart draws: one per day up to
/// [callsDailyMaxDays], then seven-day blocks from the first day of the range.
///
/// The last block can be shorter than seven days. Every day of the range lands
/// in exactly one bucket, so a quiet week still gets its column.
List<CallsBucket> callsBuckets(List<CallsDay> days) {
  if (days.length <= callsDailyMaxDays) {
    return [
      for (final day in days)
        CallsBucket(
          start: day.date ?? DateTime(2000),
          days: 1,
          incoming: day.incoming,
          missed: day.missed,
        ),
    ];
  }
  final buckets = <CallsBucket>[];
  for (var i = 0; i < days.length; i += 7) {
    final end = i + 7 > days.length ? days.length : i + 7;
    final chunk = days.sublist(i, end);
    buckets.add(
      CallsBucket(
        start: chunk.first.date ?? DateTime(2000),
        days: chunk.length,
        incoming: chunk.fold(0, (sum, day) => sum + day.incoming),
        missed: chunk.fold(0, (sum, day) => sum + day.missed),
      ),
    );
  }
  return buckets;
}

/// The calls chart: one column per bucket, every column on the same axis and
/// the same scale, the date centred under its own column.
///
/// Columns are placed by index on an even grid rather than laid out by a Row,
/// so a column's position, its bar and its label can never drift apart. Past
/// eight columns the labels and the numbers thin out to every other column and
/// the rest stay bare, which keeps them from touching.
class CallsDayChart extends StatelessWidget {
  const CallsDayChart({super.key, required this.buckets});

  final List<CallsBucket> buckets;

  static const barMaxHeight = 56.0;
  static const numberHeight = 14.0;
  static const labelHeight = 16.0;
  static const numberGap = 4.0;
  static const labelGap = 6.0;

  /// Tallest bar plus the number above it and the date below it.
  static const height = numberHeight + numberGap + barMaxHeight + labelGap + labelHeight;

  /// More columns than this and the axis labels every other one.
  static const sparseFrom = 9;

  bool get weekly => buckets.isNotEmpty && buckets.first.days > 1;
  bool get sparseAxis => buckets.length >= sparseFrom;

  /// Whether column [index] carries a number above it and a date under it.
  bool labelsAt(int index) => !sparseAxis || index.isEven;

  int get peak =>
      buckets.fold(1, (top, bucket) => bucket.incoming > top ? bucket.incoming : top);

  /// Height of a bar on the chart's single scale.
  static double barHeight(int value, int peak) {
    if (value <= 0) return 0;
    final height = barMaxHeight * (value / peak);
    return height < 6 ? 6 : height;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return AppCard(
      margin: const EdgeInsets.only(top: AppSizes.cardGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            weekly ? 'المكالمات أسبوع بأسبوع' : 'المكالمات يوم بيوم',
            style: context.texts.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            weekly
                ? 'كل عمود 7 أيام من التاريخ اللي تحته، وآخر عمود ممكن يكون أقل.'
                : 'كل عمود يوم، من أول الفترة لآخرها.',
            style: context.texts.bodySmall?.copyWith(color: p.t2),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final step = buckets.isEmpty ? width : width / buckets.length;
              final barWidth = (step * .55).clamp(8.0, 22.0);
              final baseline = numberHeight + numberGap + barMaxHeight;

              return SizedBox(
                height: height,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final (index, bucket) in buckets.indexed) ...[
                      // Every bucket owns a slot on the axis, so a day or a
                      // week with no calls still reads as a column.
                      Positioned(
                        left: step * index + step / 2 - 2,
                        top: baseline - barMaxHeight,
                        width: 4,
                        height: barMaxHeight,
                        child: DecoratedBox(
                          key: ValueKey('calls-slot-$index'),
                          decoration: BoxDecoration(
                            color: p.line.withValues(alpha: .5),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Positioned(
                        left: step * index,
                        top: 0,
                        width: step,
                        height: numberHeight,
                        child: labelsAt(index)
                            ? FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  bucket.incoming == 0
                                      ? ''
                                      : '\u2066${bucket.incoming}\u2069',
                                  key: ValueKey('calls-value-$index'),
                                  style: context.texts.labelSmall,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      Positioned(
                        left: step * index + (step - barWidth) / 2,
                        top: baseline - _columnHeight(bucket),
                        width: barWidth,
                        height: _columnHeight(bucket),
                        child: Container(
                          key: ValueKey('calls-column-$index'),
                          decoration: BoxDecoration(
                            // A week with no calls still shows its column as a
                            // hairline on the axis, so the axis reads whole.
                            color: bucket.incoming == 0
                                ? Colors.transparent
                                : p.brand,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      Positioned(
                        left: step * index + step / 2 - _labelWidth(step) / 2,
                        top: baseline + labelGap,
                        width: _labelWidth(step),
                        height: labelHeight,
                        child: labelsAt(index)
                            ? Center(
                                child: Text(
                                  buckets.length > 4
                                      ? _dayMonth(bucket.start)
                                      : _shortDate(bucket.start),
                                  key: ValueKey('calls-label-$index'),
                                  maxLines: 1,
                                  style: context.texts.labelSmall,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// A bucket with no calls draws no bar; its slot on the axis still shows.
  double _columnHeight(CallsBucket bucket) =>
      barHeight(bucket.incoming, peak);

  static double _labelWidth(double step) {
    final width = step * 2;
    return width < 60 ? width : 60;
  }

  static String _dayMonth(DateTime value) =>
      '\u2066${value.day}/${value.month}\u2069';

  static String _shortDate(DateTime value) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    return '${value.day} ${months[value.month - 1]}';
  }
}
