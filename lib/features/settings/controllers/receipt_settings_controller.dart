import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:owner/api/api_error.dart';
import 'package:owner/api/messages.dart';
import 'package:owner/api/models/receipt_settings.dart';
import 'package:owner/api/result.dart';
import 'package:owner/api/settings_api.dart';
import 'package:owner/core/providers.dart';

/// The receipt editor: one draft, one saved copy, and an explicit save.
///
/// Nothing here saves on its own. The screen shows «حفظ» only while the draft
/// differs from the saved copy, and a failed save keeps the draft so nothing the
/// owner typed is lost.
class ReceiptEditorState {
  const ReceiptEditorState({
    required this.draft,
    required this.saved,
    required this.readOnly,
    this.saving = false,
  });

  final ReceiptSettings draft;
  final ReceiptSettings saved;

  /// True when the account may not write settings: the screen still reads.
  final bool readOnly;
  final bool saving;

  /// Deep comparison: the payload holds lists and nested maps, and `==` on
  /// those is identity, so a shallow compare reported every draft as changed.
  bool get dirty =>
      jsonEncode(draft.toServer()) != jsonEncode(saved.toServer());

  ReceiptEditorState copyWith({
    ReceiptSettings? draft,
    ReceiptSettings? saved,
    bool? readOnly,
    bool? saving,
  }) =>
      ReceiptEditorState(
        draft: draft ?? this.draft,
        saved: saved ?? this.saved,
        readOnly: readOnly ?? this.readOnly,
        saving: saving ?? this.saving,
      );
}

final receiptSettingsControllerProvider =
    AsyncNotifierProvider<ReceiptSettingsController, ReceiptEditorState>(
        ReceiptSettingsController.new);

class ReceiptSettingsController extends AsyncNotifier<ReceiptEditorState> {
  @override
  Future<ReceiptEditorState> build() async {
    final session = await ref.watch(authControllerProvider.future);
    if (session == null) {
      throw StateError('not_signed_in');
    }
    final result = await ref.read(settingsApiProvider).receiptSettings();
    final settings = ReceiptSettings(result.unwrap().data);
    return ReceiptEditorState(
      draft: settings,
      saved: settings,
      readOnly: !session.isOwner,
    );
  }

  ReceiptEditorState? get _state => state.value;

  /// Replaces the draft. The screen builds the next [ReceiptSettings] from the
  /// current one, so every edit stays a pure value change.
  void edit(ReceiptSettings Function(ReceiptSettings draft) change) {
    final current = _state;
    if (current == null || current.readOnly) return;
    state = AsyncData(current.copyWith(draft: change(current.draft)));
  }

  void discard() {
    final current = _state;
    if (current == null) return;
    state = AsyncData(current.copyWith(draft: current.saved));
  }

  /// Sends the draft. Returns false and keeps the draft when the server refuses.
  Future<bool> save() async {
    final current = _state;
    if (current == null || current.readOnly || current.saving) return false;
    state = AsyncData(current.copyWith(saving: true));
    try {
      final result = await ref
          .read(settingsApiProvider)
          .saveReceiptSettings(current.draft.toServer());
      result.unwrap();
      final saved = current.copyWith(
        saved: current.draft,
        saving: false,
      );
      state = AsyncData(saved);
      return true;
    } on Object {
      state = AsyncData(current.copyWith(saving: false));
      return false;
    }
  }

  /// Uploads one of the two pictures on the receipt and keeps the url the
  /// server answered with. The draft and the saved copy both take it, so a
  /// later discard or reload cannot bring the old picture back, and a failed
  /// upload leaves both untouched.
  Future<ApiResult<String>> uploadImage({
    required Uint8List bytes,
    required String filename,
    required bool paymentQr,
  }) async {
    final current = _state;
    if (current == null) {
      return const ApiFailure<String>(
          ApiError(message: 'not_loaded'), ApiMessages.generic);
    }
    if (current.readOnly) {
      return const ApiFailure<String>(
        ApiError(message: 'read_only'),
        'محتاج صلاحية إعدادات عشان ترفع صورة.',
      );
    }
    final api = ref.read(settingsApiProvider);
    final result = paymentQr
        ? await api.uploadPaymentQr(bytes: bytes, filename: filename)
        : await api.uploadLogo(bytes: bytes, filename: filename);
    final url = result.valueOrNull;
    if (url == null) return result;
    final latest = _state ?? current;
    state = AsyncData(latest.copyWith(
      draft: paymentQr
          ? latest.draft.withPaymentQrUrl(url)
          : latest.draft.withLogoUrl(url),
      saved: paymentQr
          ? latest.saved.withPaymentQrUrl(url)
          : latest.saved.withLogoUrl(url),
    ));
    return result;
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}
