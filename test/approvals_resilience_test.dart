import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/approvals_api.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/approval_request.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/money.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/features/approvals/controllers/approvals_controller.dart';

/// «مفيش داتا» and «السيرفر مش راد» must never read the same on screen.
void main() {
  test('a failing decided list does not take the pending list down', () async {
    final container = ProviderContainer(overrides: [
      approvalsApiProvider.overrideWithValue(_HalfBrokenApi()),
      authControllerProvider.overrideWith(_SignedIn.new),
    ]);
    addTearDown(container.dispose);
    // A listener keeps the provider alive while the future settles.
    final sub = container.listen(approvalsControllerProvider, (_, _) {});
    addTearDown(sub.close);

    final state = await container.read(approvalsControllerProvider.future);
    expect(state.pending, hasLength(1));
    expect(state.pending.first.uuid, 'a-1');
    // The list that failed is reported as unavailable, not as empty.
    expect(state.decided, isEmpty);
    expect(state.decidedUnavailable, isTrue);
  });

}

final _samplePending = ApprovalRequest(
  uuid: 'a-1',
  type: ApprovalRequestType.discount,
  action: 'discount',
  title: 'خصم 15%',
  amount: const Money(42000),
  expiresAt: null,
  createdAt: null,
);

const _failure = ApiFailure<ApprovalsResult>(
  ApiError(message: 'boom', status: 500),
  'حدث خطأ. حاول مرة أخرى',
);

OwnerApi _unusedOwnerApi() => OwnerApi(ApiClient(), null);

class _SignedIn extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 't',
        userName: 'محمد عبده',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
      );
}

class _HalfBrokenApi extends ApprovalsApi {
  _HalfBrokenApi() : super(_unusedOwnerApi());

  @override
  Future<ApiResult<ApprovalsResult>> pending() async =>
      ApiOk(ApprovalsResult(requests: [_samplePending], mocked: false));

  @override
  Future<ApiResult<ApprovalsResult>> decided() async => _failure;
}

