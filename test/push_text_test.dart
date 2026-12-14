import 'package:flutter_test/flutter_test.dart';
import 'package:owner/core/notifications/notification_payload.dart';

/// The push's wording is decided in the app, not on the server: an order push
/// never prints the server's English sentence, never shows an empty customer,
/// and never shows the number without the Arabic around it being isolated.
void main() {
  Map<String, dynamic> orderPush({String customer = ''}) => {
        'restaurant_id': 2,
        'order_id': 352,
        'order_number': 'ORD_2026_12_14_1714_00005',
        'customer_name': customer,
        'message': 'New Order Received #ORD_2026_12_14_1714_00005',
        'url': 'https://pos.icodet.net/orders',
        'created_at': '2026-12-14 15:15:15',
        'user_name': 'محمد عبده',
      };

  test('a cash order is named, not left blank', () {
    final payload = NotificationPayload.fromData(orderPush());
    expect(payload.resolvedTitle, 'أوردر جديد · عميل نقدي');
    expect(payload.resolvedBody, contains('ORD_2026_12_14_1714_00005'));
    expect(payload.resolvedBody, isNot(contains('New Order Received')));
  });

  test('a named customer is shown, and the staff name is not used as one', () {
    final payload =
        NotificationPayload.fromData(orderPush(customer: 'سارة أحمد'));
    expect(payload.resolvedTitle, contains('سارة أحمد'));
    expect(payload.resolvedTitle, isNot(contains('محمد عبده')));
  });

  test('the number is isolated so the Arabic around it cannot cut it', () {
    final payload = NotificationPayload.fromData(orderPush());
    expect(payload.resolvedBody, contains('\u2066'));
    expect(payload.resolvedBody, contains('\u2069'));
  });

  test('an approval push keeps its own wording', () {
    final payload = NotificationPayload.fromData({
      'type': 'approval_request',
      'approval_uuid': 'a-1',
      'action': 'approve',
      'amount': '420',
      'branch_id': 3,
    });
    expect(payload.resolvedTitle, 'طلب موافقة');
    expect(payload.resolvedBody, contains('420'));
    expect(payload.isDecision, isTrue);
  });
}
