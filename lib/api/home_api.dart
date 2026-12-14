import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/messages.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/api/models/overview.dart';

final ownerOverviewRepositoryProvider = Provider<HomeApi>(
  (ref) => HomeApi(ref.watch(ownerApiProvider)),
);

class HomeApi {
  HomeApi(this._api);

  final OwnerApi _api;

  Future<ApiResult<OverviewResult>> fetch({int? branchId}) {
    return guard<OverviewResult>(
      () async {
        final result = await _api.get(
          '/owner/overview',
          query: {'branch_id': ?branchId},
        );
        return OverviewResult(
          overview: Overview.fromJson(result.data),
          mocked: result.mocked,
          raw: result.data,
        );
      },
      networkMessage: ApiMessages.network,
      genericMessage: ApiMessages.generic,
      mocked: (value) => value.mocked,
    );
  }
}

class OverviewResult {
  const OverviewResult({
    required this.overview,
    required this.mocked,
    required this.raw,
  });

  final Overview overview;
  final bool mocked;
  final Map<String, dynamic> raw;
}
