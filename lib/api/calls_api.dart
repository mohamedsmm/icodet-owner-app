import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/messages.dart';
import 'package:owner/api/models/calls_report.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/providers.dart';

final callsApiProvider = Provider<CallsApi>(
  (ref) => CallsApi(ref.watch(ownerApiProvider)),
);

/// `GET /owner/reports/calls?period=&from=&to=&branch_id=`
///
/// Deliberately never falls back to the mock: until the endpoint is live the
/// screen shows its empty state or the error card, never invented numbers.
class CallsApi {
  CallsApi(this._api);

  final OwnerApi _api;

  Future<ApiResult<CallsReport>> load({
    required String period,
    DateTime? from,
    DateTime? to,
    int? branchId,
  }) {
    return guard<CallsReport>(
      () async {
        final result = await _api.get(
          '/owner/reports/calls',
          query: {
            'period': period,
            if (period == 'custom') 'from': _date(from),
            if (period == 'custom') 'to': _date(to),
            'branch_id': ?branchId,
          },
          allowMock: false,
        );
        return CallsReport.fromJson(result.data);
      },
      networkMessage: ApiMessages.network,
      genericMessage: ApiMessages.generic,
    );
  }

  static String? _date(DateTime? value) => value == null
      ? null
      : '${value.year.toString().padLeft(4, '0')}-'
          '${value.month.toString().padLeft(2, '0')}-'
          '${value.day.toString().padLeft(2, '0')}';
}
