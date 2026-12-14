import 'api_error.dart';

/// One typed outcome for every API call, so the UI never sees a raw exception.
///
/// `ApiOk` carries the parsed value and whether it came from the mock;
/// `ApiFailure` carries the [ApiError] plus the Arabic sentence to show.
sealed class ApiResult<T> {
  const ApiResult();

  bool get isOk => this is ApiOk<T>;

  T? get valueOrNull => switch (this) {
        ApiOk<T>(:final value) => value,
        ApiFailure<T>() => null,
      };

  /// The message to show when this call failed, null when it succeeded.
  String? get failureMessage => switch (this) {
        ApiOk<T>() => null,
        ApiFailure<T>(:final message) => message,
      };
}

class ApiOk<T> extends ApiResult<T> {
  const ApiOk(this.value, {this.mocked = false});

  final T value;
  final bool mocked;
}

class ApiFailure<T> extends ApiResult<T> {
  const ApiFailure(this.error, this.message);

  final ApiError error;

  /// Already in Arabic and safe to render as-is.
  final String message;
}

/// Runs [work] and turns any thrown error into an [ApiFailure].
///
/// [messages] supplies the Arabic wording: a network/timeout sentence, a
/// generic failure sentence, and per-code overrides such as `account_suspended`.
Future<ApiResult<T>> guard<T>(
  Future<T> Function() work, {
  required String networkMessage,
  required String genericMessage,
  Map<String, String> codes = const {},
  bool Function(T value)? mocked,
}) async {
  try {
    final value = await work();
    return ApiOk<T>(value, mocked: mocked?.call(value) ?? false);
  } on ApiError catch (error) {
    final message = codes[error.code ?? ''] ??
        (error.isNetwork || error.isTimeout ? networkMessage : genericMessage);
    return ApiFailure<T>(error, message);
  } on Object catch (error) {
    return ApiFailure<T>(
      ApiError(message: error.toString()),
      genericMessage,
    );
  }
}

/// Thrown by a controller when an [ApiResult] failed, carrying the sentence the
/// screen should show. Screens read it with a pattern match, never `toString`.
class ApiMessage implements Exception {
  const ApiMessage(this.message, {this.error});

  final String message;
  final ApiError? error;

  @override
  String toString() => message;
}

extension ApiResultUnwrap<T> on ApiResult<T> {
  /// The value, or the failure's [ApiError] thrown.
  ///
  /// Existing call sites already catch [ApiError] and word their own message, so
  /// a converted API keeps behaving the same for them while the layer itself no
  /// longer returns raw exceptions.
  T unwrap() => switch (this) {
        ApiOk<T>(:final value) => value,
        ApiFailure<T>(:final error) => throw error,
      };
}
