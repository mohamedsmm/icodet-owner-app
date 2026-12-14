import 'package:owner/api/messages.dart';
import 'package:owner/api/result.dart';

/// Wraps a write so it returns an [ApiResult] instead of throwing.
///
/// Every write in the API layer uses this, so a screen or controller never has
/// to know whether a call failed by exception or by result.
Future<ApiResult<void>> guardWrite(Future<Object?> Function() work) =>
    guard<void>(
      () async {
        await work();
      },
      networkMessage: ApiMessages.network,
      genericMessage: ApiMessages.generic,
    );
