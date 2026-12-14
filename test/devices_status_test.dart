import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/models/pos_device.dart';

PosDevice _device(String status) => PosDevice.fromJson({
      'id': 64,
      'name': 'كاشير 1',
      'status': status,
      'branch': 'الفرع الرئيسي',
    });

void main() {
  test('a revoked device is read as revoked, not as unknown', () {
    expect(_device('revoked').status, DeviceStatus.revoked);
    expect(_device('revoked').isAlive, isFalse);
  });

  test('a declined device is gone too', () {
    expect(_device('declined').isAlive, isFalse);
  });

  test('an active or suspended device still belongs to the plan', () {
    expect(_device('active').isAlive, isTrue);
    expect(_device('suspended').isAlive, isTrue);
    expect(_device('offline').isAlive, isTrue);
  });
}
