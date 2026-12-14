import 'package:flutter_test/flutter_test.dart';
import 'package:owner/api/client.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/reports_api.dart';
import 'package:owner/api/settings_api.dart';

/// The live audit on pos.icodet.net found four paths the app asked for wrongly.
/// These tests pin the corrected requests so they cannot drift back.
class _Recorder extends OwnerApi {
  _Recorder() : super(ApiClient(), null);

  final List<String> calls = [];
  Map<String, dynamic> response = const {};

  @override
  Future<OwnerResult> get(
    String path, {
    Map<String, dynamic>? query,
    bool allowMock = true,
  }) async {
    calls.add('GET $path ${query ?? const {}}');
    return OwnerResult(response, mocked: false);
  }

  @override
  Future<OwnerResult> put(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) async {
    calls.add('PUT $path ${query ?? const {}}');
    return OwnerResult(response, mocked: false);
  }

  @override
  Future<OwnerResult> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Map<String, String>? headers,
  }) async {
    calls.add('POST $path');
    return OwnerResult(response, mocked: false);
  }
}

void main() {
  test('the day report asks the server for today', () async {
    final recorder = _Recorder();
    recorder.response = const {
      'from': '2026-12-14',
      'to': '2026-12-14',
      'label': 'today',
      'totals': {},
    };
    await ReportsApi(recorder).sales(period: 'day');
    expect(recorder.calls.single, contains('period: today'));
    expect(recorder.calls.single, isNot(contains('period: day ')));
  });

  test('week and month keep their own names', () async {
    final recorder = _Recorder();
    recorder.response = const {'from': '', 'to': '', 'label': 'w', 'totals': {}};
    await ReportsApi(recorder).sales(period: 'week');
    await ReportsApi(recorder).sales(period: 'month');
    expect(recorder.calls[0], contains('period: week'));
    expect(recorder.calls[1], contains('period: month'));
  });

  test('the receipt settings live under platform', () async {
    final recorder = _Recorder();
    await SettingsApi(recorder, () => 3).receiptSettings();
    expect(recorder.calls.single, startsWith('GET /platform/receipt-settings'));
  });

  test('the security section reads devices and suspends one', () async {
    final recorder = _Recorder();
    final api = SettingsApi(recorder, () => 3);
    await api.sessions();
    await api.revokeSession('12');
    expect(recorder.calls, [
      'GET /owner/devices {}',
      'POST /owner/devices/12/suspend',
    ]);
  });

  test('owner settings always carry the branch', () async {
    final recorder = _Recorder();
    await SettingsApi(recorder, () => 3).load('approvals');
    expect(recorder.calls.single, contains('branch_id: 3'));
  });
}
