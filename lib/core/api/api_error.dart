class ApiError implements Exception {
  const ApiError({
    required this.message,
    this.status,
    this.code,
    this.errors,
    this.kind = ApiErrorKind.http,
  });

  final String message;
  final int? status;

  /// Machine code from the backend, e.g. account_suspended, plan_expired,
  /// already_decided, expired, approval_not_required.
  final String? code;
  final Map<String, List<String>>? errors;
  final ApiErrorKind kind;

  bool get isNetwork => kind == ApiErrorKind.network;
  bool get isTimeout => kind == ApiErrorKind.timeout;
  bool get isNotFound => status == 404;
  bool get isUnauthorized => status == 401;
  bool get isLockedAccount => code == 'account_suspended';
  bool get isPlanExpired => code == 'plan_expired';

  static ApiError network() => const ApiError(
        message: 'network',
        kind: ApiErrorKind.network,
      );

  static ApiError timeout() => const ApiError(
        message: 'timeout',
        kind: ApiErrorKind.timeout,
      );

  @override
  String toString() => 'ApiError($status, $code, $message)';
}

enum ApiErrorKind { http, network, timeout, parse, unknown }
