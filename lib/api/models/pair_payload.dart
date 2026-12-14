/// A device pairing QR payload: `icodet://pair?r=REQUEST_UUID&c=CHALLENGE`.
class PairPayload {
  const PairPayload({required this.requestUuid, required this.challenge});

  final String requestUuid;
  final String challenge;

  static const scheme = 'icodet';
  static const host = 'pair';

  /// Returns null for anything that is not an iCodet pairing code.
  static PairPayload? tryParse(String raw) {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != scheme || uri.host != host) return null;
    final requestUuid = uri.queryParameters['r'];
    final challenge = uri.queryParameters['c'];
    if (requestUuid == null ||
        requestUuid.isEmpty ||
        challenge == null ||
        challenge.isEmpty) {
      return null;
    }
    return PairPayload(requestUuid: requestUuid, challenge: challenge);
  }
}
