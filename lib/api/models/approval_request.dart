import 'package:owner/core/money.dart';

ApprovalRequestType parseApprovalType(Object? raw) => switch (raw?.toString()) {
      'discount' => ApprovalRequestType.discount,
      'cancel_paid' || 'cancel' => ApprovalRequestType.cancelPaid,
      'refund' => ApprovalRequestType.refund,
      _ => ApprovalRequestType.other,
    };

enum ApprovalRequestType { discount, cancelPaid, refund, other }

class ApprovalRequest {
  const ApprovalRequest({
    required this.uuid,
    required this.type,
    required this.action,
    required this.title,
    required this.amount,
    required this.expiresAt,
    required this.createdAt,
    this.cashier,
    this.branch,
    this.table,
    this.reason,
    this.status = 'pending',
    this.needsBiometric = false,
  });

  final String uuid;
  final ApprovalRequestType type;
  final String action;
  final String title;
  final Money amount;
  final DateTime? expiresAt;
  final DateTime? createdAt;
  final String? cashier;
  final String? branch;
  final String? table;
  final String? reason;

  /// pending | approved | rejected | expired
  final String status;

  /// Cancels and refunds need the owner's fingerprint when the setting is on.
  final bool needsBiometric;

  Duration remaining(DateTime now) {
    final at = expiresAt;
    if (at == null) return Duration.zero;
    final diff = at.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  factory ApprovalRequest.fromJson(Map<String, dynamic> json) {
    final meta = json['meta'] is Map
        ? Map<String, dynamic>.from(json['meta'] as Map)
        : const <String, dynamic>{};
    final type = parseApprovalType(json['action']);
    final orderId = json['order_id'] ?? meta['order_id'];
    final action = (json['action'] ?? '').toString();
    final title = (json['title'] ?? '').toString().isNotEmpty
        ? json['title'].toString()
        : _title(action, orderId);
    return ApprovalRequest(
      uuid: (json['uuid'] ?? json['id'] ?? '').toString(),
      type: type,
      action: action,
      title: title,
      amount: Money.fromApi(json['amount']),
      expiresAt: DateTime.tryParse((json['expires_at'] ?? '').toString()),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()),
      cashier: _text(json['cashier'] ??
          json['requested_by_name'] ??
          (json['requested_by'] is Map
              ? (json['requested_by'] as Map)['name']
              : null)),
      branch: _text(json['branch'] ??
          json['branch_name'] ??
          (json['branch'] is Map ? (json['branch'] as Map)['name'] : null)),
      table: _text(json['table'] ?? meta['table'] ?? meta['table_name']),
      reason: _text(json['reason']),
      status: (json['status'] ?? 'pending').toString(),
      needsBiometric: type == ApprovalRequestType.cancelPaid ||
          type == ApprovalRequestType.refund,
    );
  }

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static String _title(String action, Object? orderId) {
    final suffix = orderId == null ? '' : ' · #$orderId';
    return switch (action) {
      'discount' => 'خصم أكبر من الحد$suffix',
      'cancel_paid' || 'cancel' => 'إلغاء طلب مدفوع$suffix',
      'refund' => 'استرجاع$suffix',
      _ => 'طلب موافقة$suffix',
    };
  }
}

/// What happened when the owner answered a request.
enum ApprovalDecisionResult { approved, rejected, alreadyDecided, expired, failed }
