import 'package:flutter_test/flutter_test.dart';
import 'package:owner/features/devices/domain/pair_payload.dart';

void main() {
  test('accepts a real pairing code', () {
    final payload = PairPayload.tryParse('icodet://pair?r=abc-123&c=AB12CD34');
    expect(payload, isNotNull);
    expect(payload!.requestUuid, 'abc-123');
    expect(payload.challenge, 'AB12CD34');
  });

  test('rejects everything else', () {
    expect(PairPayload.tryParse('https://example.com'), isNull);
    expect(PairPayload.tryParse('icodet://other?r=1&c=2'), isNull);
    expect(PairPayload.tryParse('icodet://pair?r=1'), isNull);
    expect(PairPayload.tryParse('icodet://pair'), isNull);
    expect(PairPayload.tryParse(''), isNull);
    expect(PairPayload.tryParse('not a url'), isNull);
  });
}
