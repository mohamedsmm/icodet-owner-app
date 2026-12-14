import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/models/overview.dart';
import 'package:owner/core/money.dart';
import 'package:owner/features/assistant/ui/assistant_screen.dart';

/// The assistant's one rule: a number it does not have is never invented. Every
/// answer either carries a real figure or says «مش متاح» with the reason.
Overview _overview({
  Money sales = const Money(450484),
  int orders = 4,
  Money avg = const Money(112621),
  double? vsYesterday = 12,
  Money? sameWeekday = const Money(650000),
}) =>
    Overview(
      sales: sales,
      orders: orders,
      avgTicket: avg,
      tablesBusy: 0,
      tablesTotal: 20,
      vsYesterdayPct: vsYesterday,
      sameWeekdayAvg: sameWeekday,
      hourly: const [],
      branches: const [],
      alerts: OverviewAlerts.empty,
      unreadNotifications: 0,
      generatedAt: DateTime(2026, 12, 14, 17, 0),
    );

void main() {
  test('answers with the real figures when the server sent them', () {
    final overview = _overview();
    expect(answerFor('مبيعات النهاردة كام؟', overview), contains('4,504.84'));
    expect(answerFor('عدد الطلبات؟', overview), contains('4'));
    expect(answerFor('متوسط الفاتورة؟', overview), contains('1,126.21'));
    expect(answerFor('مقارنة بامبارح؟', overview), contains('12%'));
    expect(answerFor('مقارنة بيوم عادي؟', overview), contains('69%'));
  });

  test('says «مش متاح» instead of a zero it does not have', () {
    final empty = _overview(
      sales: const Money(0),
      orders: 0,
      avg: const Money(0),
      vsYesterday: null,
      sameWeekday: null,
    );
    for (final question in [
      'مبيعات النهاردة كام؟',
      'عدد الطلبات؟',
      'متوسط الفاتورة؟',
      'مقارنة بامبارح؟',
      'مقارنة بيوم عادي؟',
    ]) {
      expect(answerFor(question, empty), startsWith('مش متاح'), reason: question);
    }
  });

  test('a zero comparison reads as no data, never as 0%', () {
    final flat = _overview(vsYesterday: 0);
    expect(answerFor('مقارنة بامبارح؟', flat), startsWith('مش متاح'));
  });

  test('no overview at all is said out loud', () {
    expect(answerFor('مبيعات النهاردة كام؟', null), startsWith('مش متاح'));
  });

  test('a dead server and a missing number are different sentences', () {
    final noData = answerFor('مبيعات النهاردة كام؟', null);
    final serverDown = answerFor('مبيعات النهاردة كام؟', null, serverDown: true);
    expect(noData, contains('لسه ما وصلتش'));
    expect(serverDown, contains('السيرفر مش راد'));
    expect(noData, isNot(equals(serverDown)));
  });

  test('an unrelated question is refused, not answered with a guess', () {
    expect(answerFor('مين أحسن كاشير؟', _overview()), startsWith('مش متاح'));
  });
}
