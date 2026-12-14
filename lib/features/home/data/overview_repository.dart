import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/owner_api.dart';
import '../../../core/providers.dart';
import '../domain/overview.dart';

final ownerOverviewRepositoryProvider = Provider<OverviewRepository>(
  (ref) => OverviewRepository(ref.watch(ownerApiProvider)),
);

class OverviewRepository {
  OverviewRepository(this._api);

  final OwnerApi _api;

  Future<OverviewResult> fetch({int? branchId}) async {
    final result = await _api.get(
      '/owner/overview',
      query: {'branch_id': ?branchId},
    );
    return OverviewResult(
      overview: Overview.fromJson(result.data),
      mocked: result.mocked,
      raw: result.data,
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
