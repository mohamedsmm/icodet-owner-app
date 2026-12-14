/// One row of `GET /pos/notifications`.
///
/// The endpoint is a bare Laravel paginator and each row is a database
/// notification: `id` (uuid), `type` (a PHP class name), `data` (an object whose
/// keys depend on the type), `read_at` (null means unread) and `created_at`.
class OwnerAlert {
  const OwnerAlert({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.branch,
    required this.createdAt,
    required this.read,
    required this.url,
    this.data = const {},
  });

  final String id;

  /// Short, stable key derived from the PHP class name, e.g. `new_order`.
  final String type;
  final String title;
  final String body;
  final String? branch;
  final DateTime? createdAt;
  final bool read;

  /// A link the server attached to the notification, when it sent one.
  final String? url;

  /// The notification's own payload, kept so a row can show the number the POS
  /// shows instead of the internal code the server writes in its text.
  final Map<String, dynamic> data;

  /// Types that belong to the tills, not the owner app.
  static const tillTypes = {'new_order', 'order_paid', 'kitchen_ticket'};

  bool get isOwnerAlert => !tillTypes.contains(type);

  bool get needsAnswer => switch (type) {
        'approval' || 'approval_request' || 'cashier_request' => true,
        'device' || 'device_offline' => true,
        _ => false,
      };

  /// Where tapping the alert should land.
  String get location => switch (type) {
        'approval' || 'approval_request' || 'cashier_request' => '/approvals',
        'device' || 'device_offline' => '/more/devices',
        'shift' || 'shift_close' => '/more/shifts',
        'report' || 'daily_report' || 'sales_drop' || 'trend' => '/reports',
        'license' || 'plan_expired' || 'account_suspended' => '/more/license',
        'stock' => '/menu',
        _ => '/today',
      };

  Map<String, dynamic> get _inner => data['data'] is Map
      ? Map<String, dynamic>.from(data['data'] as Map)
      : const <String, dynamic>{};

  String _field(String key) =>
      (data[key] ?? _inner[key])?.toString().trim() ?? '';

  /// The POS's own key for the order, e.g. `ORD_2026_12_14_1714_00005`.
  String get orderNumber => _field('order_number');

  /// The customer the order was taken for. The server sends an empty string for
  /// a cash sale, so an empty value is a cash sale, not a missing name.
  String get customerName => _field('customer_name');

  /// `ORD_...` is the POS's own key. Where the server puts it inside a sentence
  /// it is stripped, so a row never prints it twice or half of it.
  static final _internalCode = RegExp(r'#?\s*ORD_[A-Za-z0-9_]+');

  static String _clean(String text) => text
      .replaceAll(_internalCode, ' ')
      .replaceAll(RegExp(r'\s*#\s*'), ' ')
      .replaceAll(RegExp(r'\s{2,}'), ' ')
      .trim();

  bool get _isOrder => type == 'new_order' || type == 'order_paid';

  /// What the card prints first: the friendly order line for an order alert,
  /// the server's own title for everything else.
  String get displayTitle {
    if (!_isOrder) return _clean(title);
    final base = type == 'order_paid' ? 'أوردر اتدفع' : 'أوردر جديد';
    final customer = customerName;
    // An order with no customer is a cash sale; the row says so instead of
    // printing an empty gap.
    return customer.isEmpty
        ? '$base · عميل نقدي'
        : '$base · \u2066$customer\u2069';
  }

  /// The second line: the order number the till shows, isolated so the Arabic
  /// around it cannot cut its first digit, and empty when there is none.
  String get displayBody {
    if (!_isOrder) return _clean(body);
    final number = orderNumber;
    if (number.isEmpty) return '';
    return 'رقم الأوردر \u2066$number\u2069';
  }

  OwnerAlert copyWith({bool? read}) => OwnerAlert(
        id: id,
        type: type,
        title: title,
        body: body,
        branch: branch,
        createdAt: createdAt,
        read: read ?? this.read,
        url: url,
        data: data,
      );

  /// `App\Notifications\OwnerApprovalRequestNotification` → `owner_approval_request`.
  static String typeKey(String rawType) {
    final short = rawType.split(r'\').last;
    final withoutSuffix = short.endsWith('Notification')
        ? short.substring(0, short.length - 'Notification'.length)
        : short;
    final snake = withoutSuffix
        .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (m) => '${m[1]}_${m[2]}')
        .toLowerCase()
        // `OwnerApprovalRequest` and `ApprovalRequest` mean the same alert.
        .replaceFirst(RegExp('^owner_'), '');
    // The owner app already speaks in short names for the common ones.
    return switch (snake) {
      'new_order' => 'new_order',
      'owner_approval_request' || 'approval_request' => 'approval',
      'owner_device_offline' || 'device_offline' => 'device_offline',
      'owner_daily_report' || 'daily_report' => 'daily_report',
      _ => snake,
    };
  }

  factory OwnerAlert.fromJson(Map<String, dynamic> json) {
    String text(Object? value) {
      final result = value?.toString().trim();
      return result == null || result.isEmpty ? '' : result;
    }

    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : const <String, dynamic>{};
    final nested = data['data'] is Map
        ? Map<String, dynamic>.from(data['data'] as Map)
        : const <String, dynamic>{};
    final type = typeKey(text(json['type']));
    final readAt = json['read_at'];

    // Generic pushes carry title/body; the order notification carries message.
    return OwnerAlert(
      id: text(json['id']),
      type: type,
      title: text(data['title']).isNotEmpty
          ? text(data['title'])
          : text(data['message']).isNotEmpty
              ? text(data['message']).split('\n').first
              : type.replaceAll('_', ' '),
      body: text(data['body']).isNotEmpty
          ? text(data['body'])
          : text(data['message']),
      branch: text(data['branch'] ?? data['branch_name'] ?? nested['branch'])
              .isEmpty
          ? null
          : text(data['branch'] ?? data['branch_name'] ?? nested['branch']),
      createdAt: DateTime.tryParse(text(json['created_at'])),
      read: readAt != null && readAt.toString().isNotEmpty,
      url: text(data['url']).isEmpty ? null : text(data['url']),
      data: data,
    );
  }
}
