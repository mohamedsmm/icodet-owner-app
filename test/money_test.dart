import 'package:flutter_test/flutter_test.dart';
import 'package:owner/core/money.dart';

void main() {
  group('Money', () {
    test('parses API decimals into piastres', () {
      expect(Money.fromApi(48250.00).piastres, 4825000);
      expect(Money.fromApi(259.41).piastres, 25941);
      expect(Money.fromApi('120.5').piastres, 12050);
      expect(Money.fromApi(null).piastres, 0);
    });

    test('formats with western digits and thousands separators', () {
      expect(Money.fromApi(48250).formatted, '48,250');
      expect(Money.fromApi(259.41).formatted, '259.41');
      expect(Money.fromApi(1234567.5).formatted, '1,234,567.50');
    });

    test('negative amounts keep their sign', () {
      final money = Money.fromApi(-320);
      expect(money.isNegative, isTrue);
      expect(money.formatted, '-320');
    });
  });

  test('formatPercent trims a pointless decimal', () {
    expect(formatPercent(12), '12');
    expect(formatPercent(12.0), '12');
    expect(formatPercent(6.8), '6.8');
  });
}
