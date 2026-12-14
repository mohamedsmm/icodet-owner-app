import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import 'package:owner/api/guard_write.dart';
import 'package:owner/api/messages.dart';
import 'package:owner/api/models/session.dart';
import 'package:owner/api/owner_api.dart';
import 'package:owner/api/result.dart';
import 'package:owner/core/providers.dart';

final settingsApiProvider = Provider<SettingsApi>((ref) {
  final session = ref.watch(sessionProvider);
  return SettingsApi(
    ref.watch(ownerApiProvider),
    () => ref.read(selectedBranchProvider) ??
        session?.branchId ??
        session?.branches.firstOrNull?.id,
  );
});

/// The owner settings are small maps of scalars, one per section, so they are
/// kept as maps with typed readers instead of a class per section.
///
/// Every method returns an [ApiResult]: the sentence a screen shows comes with
/// the failure, so no screen has to word its own.
class SettingsApi {
  SettingsApi(this._api, this._branchId);

  final OwnerApi _api;
  final int? Function() _branchId;

  Map<String, dynamic>? get _query {
    final branch = _branchId();
    return branch == null ? null : {'branch_id': branch};
  }

  Future<ApiResult<Map<String, dynamic>>> load(String section) =>
      guard<Map<String, dynamic>>(
        () async =>
            (await _api.get('/owner/settings/$section', query: _query)).data,
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  Future<ApiResult<void>> save(
    String section,
    Map<String, dynamic> values,
  ) =>
      guardWrite(
        () => _api.put('/owner/settings/$section', body: values, query: _query),
      );

  /// Per-role approval limits: what each role may do alone, at this branch.
  Future<ApiResult<Map<String, dynamic>>> approvalLimits() =>
      guard<Map<String, dynamic>>(
        () async => (await _api.get(
          '/owner/settings/approval-limits',
          query: _query,
        ))
            .data,
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  /// One PUT replaces the whole screen: a row the server is not sent is
  /// deleted, so the caller sends every role, operation and scope.
  Future<ApiResult<void>> saveApprovalLimits(Map<String, dynamic> body) =>
      guardWrite(() => _api.put('/owner/settings/approval-limits', body: body));

  Future<ApiResult<List<Map<String, dynamic>>>> approvers() =>
      guard<List<Map<String, dynamic>>>(
        () async {
          final result =
              await _api.get('/owner/settings/approvers', query: _query);
          return _maps(result.data);
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  Future<ApiResult<void>> saveApprovers(
    List<Map<String, dynamic>> approvers,
  ) =>
      guardWrite(() => _api.put(
            '/owner/settings/approvers',
            body: {'approvers': approvers},
            query: _query,
          ));

  /// The signed-in devices. There is no `/owner/sessions` route; the devices
  /// endpoint is what the server answers with, so the security section reads
  /// that and suspends a device instead of revoking a token that does not exist.
  Future<ApiResult<List<Map<String, dynamic>>>> sessions() =>
      guard<List<Map<String, dynamic>>>(
        () async => _maps((await _api.get('/owner/devices')).data),
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  Future<ApiResult<void>> revokeSession(String deviceId) => guardWrite(
        () => _api.post('/owner/devices/$deviceId/suspend'),
      );

  // ---------------------------------------------------------- restaurant

  /// `GET /pos/restaurant` — the restaurant profile plus its settings flags.
  Future<ApiResult<OwnerResult>> restaurant() => guard<OwnerResult>(
        () => _api.get('/pos/restaurant'),
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
        mocked: (value) => value.mocked,
      );

  /// `PUT /pos/restaurant` with only the fields the endpoint accepts.
  Future<ApiResult<void>> saveRestaurant(Map<String, dynamic> values) =>
      guardWrite(() => _api.put('/pos/restaurant', body: values));

  Future<ApiResult<OwnerResult>> taxSettings() => guard<OwnerResult>(
        () => _api.get('/pos/tax-settings'),
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
        mocked: (value) => value.mocked,
      );

  Future<ApiResult<void>> saveTaxSettings(Map<String, dynamic> values) =>
      guardWrite(() => _api.put('/pos/tax-settings', body: values));

  /// `GET /platform/receipt-settings` answers with the object itself, not
  /// `data`. The bare `/receipt-settings` path does not exist (404).
  Future<ApiResult<OwnerResult>> receiptSettings() => guard<OwnerResult>(
        () => _api.get('/platform/receipt-settings'),
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
        mocked: (value) => value.mocked,
      );

  Future<ApiResult<void>> saveReceiptSettings(Map<String, dynamic> values) =>
      guardWrite(() => _api.put('/platform/receipt-settings', body: values));

  /// `POST /platform/receipt-settings/payment-qr` — multipart field `image`,
  /// png/jpg/jpeg/webp up to 2 MB, at least 200×200. The branch comes from the
  /// token, and the answer carries the final url, so nothing is guessed.
  Future<ApiResult<String>> uploadPaymentQr({
    required Uint8List bytes,
    required String filename,
  }) =>
      _upload('/platform/receipt-settings/payment-qr',
          bytes: bytes, filename: filename);

  /// `POST /platform/restaurant/logo` — same shape, up to 1 MB, restaurant level
  /// rather than branch. Answers with the logo url.
  Future<ApiResult<String>> uploadLogo({
    required Uint8List bytes,
    required String filename,
  }) =>
      _upload('/platform/restaurant/logo', bytes: bytes, filename: filename);

  Future<ApiResult<String>> _upload(
    String path, {
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      final result = await _api.postMultipart(
        path,
        form: FormData.fromMap({
          'image': MultipartFile.fromBytes(
            bytes,
            filename: filename,
            contentType: _mediaType(filename),
          ),
        }),
      );
      // The answer is {"success": true, "url": "..."}; `postMultipart` already
      // unwrapped a nested `data` when the server sends one.
      final url = (result.data['url'] ?? '').toString().trim();
      if (url.isEmpty) {
        return const ApiFailure<String>(
          ApiError(message: 'missing url'),
          'السيرفر مردّش برابط الصورة. جرّب تاني.',
        );
      }
      return ApiOk<String>(url);
    } on ApiError catch (error) {
      if (error.isNetwork || error.isTimeout) {
        return ApiFailure<String>(error, ApiMessages.network);
      }
      // The server's own sentence is the useful one on an upload (a size rule, a
      // missing branch), so it is shown as it arrived.
      final reason = error.message.trim();
      return ApiFailure<String>(
        error,
        reason.isEmpty || reason == 'request failed'
            ? ApiMessages.generic
            : reason,
      );
    } on Object catch (error) {
      return ApiFailure<String>(
        ApiError(message: error.toString()),
        ApiMessages.generic,
      );
    }
  }

  static DioMediaType? _mediaType(String filename) {
    final dot = filename.lastIndexOf('.');
    final extension = dot < 0 ? '' : filename.substring(dot + 1).toLowerCase();
    return switch (extension) {
      'png' => DioMediaType('image', 'png'),
      'jpg' || 'jpeg' => DioMediaType('image', 'jpeg'),
      'webp' => DioMediaType('image', 'webp'),
      _ => null,
    };
  }

  /// `GET /pos/branches` answers with a bare array of branches.
  Future<ApiResult<List<Branch>>> branches() => guard<List<Branch>>(
        () async {
          final result = await _api.get('/pos/branches');
          final raw =
              result.data['branches'] ?? result.data['data'] ?? result.data;
          if (raw is! List) return const [];
          return raw
              .map(Branch.fromJson)
              .whereType<Branch>()
              .toList(growable: false);
        },
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  /// `GET /platform/config` — branch and restaurant numbers for the edit sheet.
  Future<ApiResult<Map<String, dynamic>>> platformConfig() => guard(
        () async => (await _api.get('/platform/config')).data,
        networkMessage: ApiMessages.network,
        genericMessage: ApiMessages.generic,
      );

  /// `PUT /platform/branch` edits the signed-in user's own branch.
  Future<ApiResult<void>> saveBranch(Map<String, dynamic> values) =>
      guardWrite(() => _api.put('/platform/branch', body: values));

  static List<Map<String, dynamic>> _maps(Map<String, dynamic> data) {
    final raw = data['approvers'] ??
        data['devices'] ??
        data['sessions'] ??
        data['data'] ??
        data;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }
}

/// Typed readers for the settings maps.
String asString(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  final text = value.toString().trim();
  return text.isEmpty ? fallback : text;
}

int asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is bool) return value ? 1 : 0;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

/// A number the server may not have set at all. Missing, null and an empty
/// string all mean «never set», which is not the same as zero.
num? asNumberOrNull(Object? value) {
  if (value == null) return null;
  if (value is num) return value;
  final text = value.toString().trim();
  if (text.isEmpty) return null;
  return num.tryParse(text);
}

double asDouble(Object? value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

bool asBool(Object? value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = value?.toString().toLowerCase();
  if (text == 'true' || text == '1') return true;
  if (text == 'false' || text == '0') return false;
  return fallback;
}
