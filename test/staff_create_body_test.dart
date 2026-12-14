import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/staff_api.dart';

/// Records the raw request the app really sends.
class _Adapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '{"success":true,"message":"Success","data":{}}',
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
  test('the create request: path, root keys and types', () async {
    final adapter = _Adapter();
    final dio = Dio(BaseOptions(
      baseUrl: 'https://pos.example.test/api/application-integration',
      validateStatus: (_) => true,
    ))
      ..httpClientAdapter = adapter;
    final api = StaffApi(OwnerApi(
      ApiClient(dio: dio),
      const Session(
        token: 't',
        userName: 'أحمد',
        restaurantName: 'مطعم الريف',
        branchId: 3,
      ),
    ));

    await api.create(
      name: 'محمود سيد',
      email: 'mahmoud@example.com',
      phone: '01000000000',
      password: 'password1',
      roleId: 2,
      branchId: 3,
      posPin: '1234',
    );

    final request = adapter.requests.single;
    final body = request.data as Map;

    // ignore: avoid_print
    print('PATH ${request.method} ${request.path}');
    // ignore: avoid_print
    print('BODY ${jsonEncode(body)}');

    expect(request.method, 'POST');
    expect(request.path, '/pos/staff');
    // The server reads the root, so every key must sit there.
    expect(body.keys.toSet(), {
      'name',
      'email',
      'phone_number',
      'password',
      'role_id',
      'branch_id',
      'pos_pin',
    });
    expect(body['name'], 'محمود سيد');
    expect(body['role_id'], isA<int>());
    expect(body['branch_id'], isA<int>());
    expect(body['pos_pin'], '1234');
    expect(body.containsKey('data'), isFalse);
    expect(body.containsKey('staff'), isFalse);
  });
}
