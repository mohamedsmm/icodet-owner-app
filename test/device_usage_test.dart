import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/models/license.dart';
import 'package:owner/features/devices/controllers/device_usage.dart';

void main() {
  group('the device usage label', () {
    test('a package with no cap never shows a limit', () {
      const usage = DeviceUsage(devices: 1, limit: null);
      expect(usage.hasLimit, isFalse);
      expect(usage.label, 'جهاز واحد مقترن');
      expect(usage.label.contains('من'), isFalse);
    });

    test('a package with a cap shows both numbers', () {
      const usage = DeviceUsage(devices: 2, limit: 5);
      expect(usage.hasLimit, isTrue);
      expect(usage.label, '2 من 5');
      expect(usage.atLimit, isFalse);
      expect(usage.ratio, 0.4);
    });

    test('reaching the cap is visible', () {
      const usage = DeviceUsage(devices: 2, limit: 2);
      expect(usage.atLimit, isTrue);
      expect(usage.ratio, 1);
    });

    test('Arabic reads right for one, two and many', () {
      expect(const DeviceUsage(devices: 2, limit: null).label,
          'جهازين مقترنين');
      expect(const DeviceUsage(devices: 4, limit: null).label,
          '4 أجهزة مقترنة');
      expect(const DeviceUsage(devices: 12, limit: null).label,
          '12 جهاز مقترن');
      expect(const DeviceUsage(devices: 0, limit: null).label,
          'مفيش أجهزة مقترنة');
    });
  });

  test('the numbers come from the license usage block, revoked rows excluded '
      'by the server', () {
    final license = License.fromJson(const {
      'state': 'active',
      'usage': {'branches': 2, 'devices': 1, 'devices_limit': null, 'staff': 5},
    });
    expect(license.devices, 1);
    expect(license.devicesLimit, isNull);
    final usage = DeviceUsage(devices: license.devices, limit: license.devicesLimit);
    expect(usage.label, 'جهاز واحد مقترن');
  });
}
