import 'package:local_auth/local_auth.dart';

/// What happened when we asked for a fingerprint/face check.
enum BiometricOutcome {
  /// The device checked the owner and it matched.
  confirmed,

  /// The owner cancelled or the check failed: do not continue.
  rejected,

  /// No hardware, nothing enrolled, or no device credentials at all: the caller
  /// falls back to a plain confirmation sheet instead of blocking the owner.
  unavailable,
}

/// Thin wrapper over local_auth so the approval flow stays testable.
class Biometrics {
  const Biometrics._();

  static final LocalAuthentication _auth = LocalAuthentication();

  static const Set<LocalAuthExceptionCode> _unavailableCodes = {
    LocalAuthExceptionCode.noBiometricHardware,
    LocalAuthExceptionCode.noBiometricsEnrolled,
    LocalAuthExceptionCode.noCredentialsSet,
    LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable,
  };

  static Future<bool> canUse() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } on Object {
      return false;
    }
  }

  static Future<BiometricOutcome> confirm(String reason) async {
    if (!await canUse()) return BiometricOutcome.unavailable;
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
      return ok ? BiometricOutcome.confirmed : BiometricOutcome.rejected;
    } on LocalAuthException catch (error) {
      return _unavailableCodes.contains(error.code)
          ? BiometricOutcome.unavailable
          : BiometricOutcome.rejected;
    } on Object {
      return BiometricOutcome.unavailable;
    }
  }
}
