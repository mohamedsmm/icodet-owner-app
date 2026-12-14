import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/models/license.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/providers.dart';

final licenseApiProvider = Provider<LicenseApi>(
  (ref) => LicenseApi(ref.watch(ownerApiProvider)),
);

/// `GET /owner/license` — the restaurant's subscription.
///
/// Returns an [ApiResult]: the screen renders [ApiResult.failureMessage] as-is
/// instead of catching an exception and inventing its own wording.
class LicenseApi {
  LicenseApi(this._api);

  final OwnerApi _api;

  Future<ApiResult<LicenseLoaded>> load({
    required String networkMessage,
    required String genericMessage,
    Map<String, String> codes = const {},
  }) {
    return guard<LicenseLoaded>(
      () async {
        final result = await _api.get('/owner/license');
        return LicenseLoaded(
          License.fromJson(result.data),
          mocked: result.mocked,
        );
      },
      networkMessage: networkMessage,
      genericMessage: genericMessage,
      codes: codes,
      mocked: (value) => value.mocked,
    );
  }
}

class LicenseLoaded {
  const LicenseLoaded(this.license, {required this.mocked});

  final License license;
  final bool mocked;
}
