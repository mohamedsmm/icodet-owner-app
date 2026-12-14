import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/api_error.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/staff_api.dart';
import 'package:owner/core/auth/auth_controller.dart';
import 'package:owner/core/providers.dart';
import 'package:owner/features/staff/controllers/staff_controller.dart';

class _Api extends StaffApi {
  _Api({this.error}) : super(OwnerApi(ApiClient(), null));

  final ApiError? error;

  @override
  Future<ApiResult<StaffResult>> list() async =>
      const ApiOk<StaffResult>(StaffResult(staff: [], mocked: false));

  @override
  Future<ApiResult<void>> create({
    required String name,
    required String email,
    required String phone,
    required String password,
    required int roleId,
    required int branchId,
    String? posPin,
  }) async {
    final failure = error;
    if (failure != null) return ApiFailure<void>(failure, failure.message);
    return const ApiOk<void>(null);
  }
}

class _Session extends AuthController {
  @override
  Future<Session?> build() async => const Session(
        token: 't',
        userName: 'محمد عبده',
        restaurantName: 'مطعم الريف',
        role: 'Admin',
      );
}

Future<ProviderContainer> _container(StaffApi api) async {
  final container = ProviderContainer(overrides: [
    staffApiProvider.overrideWithValue(api),
    authControllerProvider.overrideWith(_Session.new),
  ]);
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return container;
}

void main() {
  test('a refused add carries the field the server refused', () async {
    final container = await _container(_Api(
      error: const ApiError(
        message: 'The given data was invalid.',
        status: 422,
        errors: {
          'pos_pin': ['The pos pin field is required.'],
        },
      ),
    ));

    final result = await container.read(staffControllerProvider.notifier).add(
          name: 'محمود',
          email: 'm@example.com',
          phone: '01000000000',
          password: 'password1',
          roleId: 2,
          branchId: 3,
        );

    expect(result.ok, isFalse);
    expect(result.message, contains('pos_pin'));
    expect(result.message, contains('required'));
  });

  test('a network failure leaves the wording to the screen', () async {
    final container = await _container(_Api(error: ApiError.network()));

    final result = await container.read(staffControllerProvider.notifier).add(
          name: 'محمود',
          email: 'm@example.com',
          phone: '01000000000',
          password: 'password1',
          roleId: 2,
          branchId: 3,
        );

    expect(result.ok, isFalse);
    expect(result.message, isNull);
  });

  test('a plain refusal shows the server sentence, not a generic one',
      () async {
    final container = await _container(_Api(
      error: const ApiError(
        message: 'الفرع ده مش متاح لحسابك',
        status: 403,
      ),
    ));

    final result = await container.read(staffControllerProvider.notifier).add(
          name: 'محمود',
          email: 'm@example.com',
          phone: '01000000000',
          password: 'password1',
          roleId: 2,
          branchId: 3,
        );

    expect(result.message, 'الفرع ده مش متاح لحسابك');
  });
}
