import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/shifts_api.dart';

/// The real answer from `GET /owner/shifts?date=today&branch_id=3`.
const _payload = <String, dynamic>{
  'date': '2026-12-14',
  'open': [
    {
      'id': 49,
      'branch_id': 3,
      'cashier': 'Ahmed mohamed',
      'status': 'open',
      'opened_at': '2026-12-14 16:32:20',
      'closed_at': null,
      'approved_at': null,
      'opening_float': 500,
      'expected_cash': 0,
      'counted_cash': 0,
      'discrepancy': 0,
    }
  ],
  'closed': [
    {
      'id': 48,
      'branch_id': 3,
      'cashier': 'Ahmed mohamed',
      'status': 'pending_approval',
      'opened_at': '2026-12-14 16:22:31',
      'closed_at': '2026-12-14 16:24:28',
      'approved_at': null,
      'opening_float': 500,
      'expected_cash': 1704.22,
      'counted_cash': 1600,
      'discrepancy': -104.22,
    }
  ],
};

void main() {
  test('the real open/closed answer is read, not thrown away', () {
    final shifts = ShiftsApi.listForTest(_payload);

    expect(shifts, hasLength(2));
    final open = shifts.firstWhere((shift) => shift.isOpen);
    expect(open.id, 49);
    expect(open.cashier, 'Ahmed mohamed');

    final closed = shifts.firstWhere((shift) => !shift.isOpen);
    expect(closed.id, 48);
    expect(closed.isPendingApproval, isTrue);
    // expected 1704.22 counted 1600: the drawer is 104.22 short.
    expect(closed.difference!.piastres, 10422);
    expect(closed.hasShortage, isTrue);
  });

  test('an answer the app cannot read is an error, not «no shifts»', () {
    expect(
      () => ShiftsApi.listForTest(const {'something': 'else'}),
      throwsA(isA<ApiError>()),
    );
  });

  test('a shift with no id is dropped, an empty answer stays empty', () {
    expect(
      ShiftsApi.listForTest(const {'open': <dynamic>[], 'closed': <dynamic>[]}),
      isEmpty,
    );
    final noId = ShiftsApi.listForTest(const {
      'open': [
        {'cashier': 'x'},
      ],
    });
    expect(noId, isEmpty);
  });
}
