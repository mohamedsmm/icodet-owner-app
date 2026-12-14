/// What a push notification asks the app to do, and how it should read.
///
/// The backend sends a data payload: `type` picks the screen and the channel,
/// `action` (approve/reject) plus `approval_uuid` carry an inline decision, and
/// the text fields feed the notification wording.
class NotificationPayload {
  const NotificationPayload({
    required this.type,
    this.approvalUuid,
    this.action,
    this.title,
    this.body,
    this.branch,
    this.amount,
    this.percent,
    this.orderNumber,
    this.customerName,
  });

  final String type;
  final String? approvalUuid;

  /// approve | reject | null
  final String? action;

  /// Text the backend already wrote for this alert, if any.
  final String? title;
  final String? body;
  final String? branch;

  /// Amount as the backend sent it (already formatted or plain digits).
  final String? amount;

  /// A percentage that belongs in the wording (a discount, a sales drop).
  final String? percent;

  /// The order's own number, when this push is about an order.
  final String? orderNumber;

  /// The customer the order was taken for; null for a cash sale.
  final String? customerName;

  bool get isOrder => orderNumber != null;

  bool get isDecision => action == 'approve' || action == 'reject';

  /// Anything that needs the owner to answer now.
  bool get needsAnswer => switch (type) {
        'approval' || 'approval_request' || 'cashier_request' => true,
        'device' || 'device_offline' => true,
        _ => false,
      };

  /// Trend alerts stay on the quiet channel.
  bool get isTrend => switch (type) {
        'sales_drop' || 'trend' || 'underperform' || 'report' ||
        'daily_report' =>
          true,
        _ => false,
      };

  /// Where tapping the notification should land.
  String get location => switch (type) {
        'approval' || 'approval_request' || 'cashier_request' => '/approvals',
        'device' || 'device_offline' => '/more/devices',
        'shift' || 'shift_close' => '/more/shifts',
        'report' || 'daily_report' || 'sales_drop' || 'trend' => '/reports',
        'license' || 'plan_expired' || 'account_suspended' => '/more/license',
        'stock' => '/menu',
        _ => '/today',
      };

  /// Groups several alerts from the same branch into one stack.
  String get groupKey => 'icodet.owner.${branch ?? 'all'}';

  /// The heading, in the app's own wording, when the backend sends none.
  String get resolvedTitle {
    if (isOrder) {
      final customer = customerName;
      // The server sends an empty customer for a cash sale, and an empty gap
      // reads as missing data, so it is named.
      return customer == null
          ? 'أوردر جديد · عميل نقدي'
          : 'أوردر جديد · \u2066$customer\u2069';
    }
    return title ?? switch (type) {
        'approval' || 'approval_request' => 'طلب موافقة',
        'cashier_request' => 'الكاشير مستني قرارك',
        'device' || 'device_offline' => 'جهاز فصل',
        'shift' || 'shift_close' => 'شيفت محتاج إغلاق',
        'sales_drop' || 'trend' => 'المبيعات نزلت',
        'daily_report' || 'report' => 'تقرير اليوم',
        'license' || 'plan_expired' => 'الاشتراك',
        'account_suspended' => 'الحساب موقوف',
        'stock' => 'المخزون',
        _ => 'iCodet Owner',
      };
  }

  /// The detail line: the number and the branch, never a bare title.
  String get resolvedBody {
    // An order's own number, isolated so the Arabic around it cannot cut its
    // first digit. The server's English sentence is not shown.
    if (isOrder) return 'رقم الأوردر \u2066$orderNumber\u2069';
    if (body != null) return body!;
    final parts = <String>[?amount, ?percent, ?branch];
    return parts.isEmpty ? 'افتح التطبيق للتفاصيل' : parts.join(' · ');
  }

  static NotificationPayload fromData(Map<String, dynamic> data) {
    String? text(Object? value) {
      final result = value?.toString().trim();
      return result == null || result.isEmpty ? null : result;
    }

    return NotificationPayload(
      type: text(data['type']) ?? text(data['notification_type']) ?? 'today',
      approvalUuid: text(data['approval_uuid']) ?? text(data['uuid']),
      action: text(data['action']),
      title: text(data['title']),
      body: text(data['body']) ?? text(data['message']),
      branch: text(data['branch']) ?? text(data['branch_name']),
      amount: text(data['amount']),
      percent: text(data['percent']),
      orderNumber: text(data['order_number']),
      customerName: text(data['customer_name']),
    );
  }
}
