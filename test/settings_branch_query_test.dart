import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/settings_api.dart';

/// Records every request the settings repository makes.
class _CapturingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '{"data":{"blind_count":true}}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _CapturingAdapter adapter;
  late SettingsApi repository;

  setUp(() {
    adapter = _CapturingAdapter();
    final dio = Dio(BaseOptions(
      baseUrl: 'https://pos.example.test/api',
      validateStatus: (_) => true,
    ))
      ..httpClientAdapter = adapter;
    final api = OwnerApi(
      ApiClient(dio: dio),
      const Session(
        token: 'test-token',
        userName: 'أحمد',
        restaurantName: 'مطعم الريف',
        branchId: 7,
      ),
    );
    repository = SettingsApi(api, () => 7);
  });

  test('settings load carries branch_id', () async {
    await repository.load('approvals');
    expect(adapter.requests.single.path, '/owner/settings/approvals');
    expect(adapter.requests.single.uri.queryParameters['branch_id'], '7');
  });

  test('settings save carries branch_id', () async {
    await repository.save('cash', {'blind_count': true});
    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/owner/settings/cash');
    expect(request.uri.queryParameters['branch_id'], '7');
  });

  test('the approvals save sends the cashier discount threshold', () async {
    await repository.save('approvals', {
      'discount_threshold_percent': 20,
      'approval_wait_minutes': 5,
    });
    final request = adapter.requests.single;
    expect(request.method, 'PUT');
    expect(request.path, '/owner/settings/approvals');
    expect(request.uri.queryParameters['branch_id'], '7');
    final body = request.data as Map;
    expect(body['discount_threshold_percent'], 20);
  });

  test('approvers load and save carry branch_id', () async {
    await repository.approvers();
    await repository.saveApprovers(const []);
    expect(adapter.requests.length, 2);
    for (final request in adapter.requests) {
      expect(request.path, '/owner/settings/approvers');
      expect(request.uri.queryParameters['branch_id'], '7');
    }
  });

  test('no branch id means no query parameter', () async {
    final dio = Dio(BaseOptions(
      baseUrl: 'https://pos.example.test/api',
      validateStatus: (_) => true,
    ))
      ..httpClientAdapter = adapter;
    final api = OwnerApi(ApiClient(dio: dio), const Session(
      token: 'test-token',
      userName: 'أحمد',
      restaurantName: 'مطعم الريف',
    ));
    final repo = SettingsApi(api, () => null);
    await repo.load('notifications');
    expect(adapter.requests.single.uri.queryParameters.containsKey('branch_id'),
        isFalse);
  });
}
