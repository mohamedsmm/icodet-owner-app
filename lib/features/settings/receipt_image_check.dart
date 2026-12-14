import 'dart:typed_data';
import 'dart:ui' as ui;

/// The server's own limits for the two pictures on the receipt.
///
/// `POST /platform/receipt-settings/payment-qr` takes up to 2 MB and wants at
/// least 200×200; `POST /platform/restaurant/logo` takes up to 1 MB and sets no
/// size rule. Checking here means a refused picture never leaves the phone.
const int paymentQrMaxBytes = 2 * 1024 * 1024;
const int logoMaxBytes = 1024 * 1024;
const int paymentQrMinSide = 200;

const Set<String> _allowedExtensions = {'png', 'jpg', 'jpeg', 'webp'};

/// Null when the picture may be uploaded, otherwise the Arabic sentence the
/// screen shows in place of the upload.
String? checkReceiptImage({
  required Uint8List bytes,
  required String name,
  required int maxBytes,
  int? minSide,
}) {
  final dot = name.lastIndexOf('.');
  final extension = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  if (!_allowedExtensions.contains(extension)) {
    return 'الصورة لازم تكون PNG أو JPG أو WebP.';
  }
  if (bytes.isEmpty) return 'الملف فاضي. اختار صورة تانية.';
  if (bytes.length > maxBytes) {
    final limit = maxBytes == paymentQrMaxBytes ? '2' : '1';
    return 'حجم الصورة أكبر من $limit ميجا.';
  }
  if (minSide != null) {
    final size = imageSize(bytes);
    if (size == null) return 'مقدرناش نقرا الصورة. جرّب صورة تانية.';
    if (size.width < minSide || size.height < minSide) {
      return 'أبعاد كود الدفع لازم تكون \u2066$minSide×$minSide\u2069 بكسل على الأقل.';
    }
  }
  return null;
}

/// The picture's pixel size read from its own header, or null when the bytes
/// are not one of the three formats the server accepts.
///
/// Read rather than decoded: the answer is the same, it costs nothing on the
/// phone, and it works the same in a test as on a device.
ui.Size? imageSize(Uint8List bytes) =>
    _pngSize(bytes) ?? _jpegSize(bytes) ?? _webpSize(bytes);

ui.Size? _pngSize(Uint8List bytes) {
  const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (bytes.length < 24) return null;
  for (var i = 0; i < signature.length; i++) {
    if (bytes[i] != signature[i]) return null;
  }
  // IHDR always comes first: length, type, then width and height.
  if (bytes[12] != 0x49 || bytes[13] != 0x48 || bytes[14] != 0x44 ||
      bytes[15] != 0x52) {
    return null;
  }
  return ui.Size(
    _uint32(bytes, 16).toDouble(),
    _uint32(bytes, 20).toDouble(),
  );
}

ui.Size? _jpegSize(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xFF || bytes[1] != 0xD8) return null;
  var i = 2;
  while (i + 9 < bytes.length) {
    if (bytes[i] != 0xFF) {
      i++;
      continue;
    }
    final marker = bytes[i + 1];
    // Start-of-frame markers carry the picture's size.
    final isFrame = (marker >= 0xC0 && marker <= 0xC3) ||
        (marker >= 0xC5 && marker <= 0xC7) ||
        (marker >= 0xC9 && marker <= 0xCB) ||
        (marker >= 0xCD && marker <= 0xCF);
    if (isFrame) {
      final height = (bytes[i + 5] << 8) | bytes[i + 6];
      final width = (bytes[i + 7] << 8) | bytes[i + 8];
      return ui.Size(width.toDouble(), height.toDouble());
    }
    final length = (bytes[i + 2] << 8) | bytes[i + 3];
    if (length < 2) return null;
    i += 2 + length;
  }
  return null;
}

ui.Size? _webpSize(Uint8List bytes) {
  if (bytes.length < 30) return null;
  if (bytes[0] != 0x52 || bytes[1] != 0x49 || bytes[2] != 0x46 ||
      bytes[3] != 0x46) {
    return null;
  }
  if (bytes[8] != 0x57 || bytes[9] != 0x45 || bytes[10] != 0x42 ||
      bytes[11] != 0x50) {
    return null;
  }
  final chunk = String.fromCharCodes(bytes.sublist(12, 16));
  switch (chunk) {
    case 'VP8X':
      final width = _uint24(bytes, 24) + 1;
      final height = _uint24(bytes, 27) + 1;
      return ui.Size(width.toDouble(), height.toDouble());
    case 'VP8 ':
      // 3-byte frame tag, 3-byte start code, then 14-bit width and height.
      final width = ((bytes[27] << 8) | bytes[26]) & 0x3FFF;
      final height = ((bytes[29] << 8) | bytes[28]) & 0x3FFF;
      return ui.Size(width.toDouble(), height.toDouble());
    case 'VP8L':
      final bits = bytes[22] |
          (bytes[23] << 8) |
          (bytes[24] << 16) |
          (bytes[25] << 24);
      final width = (bits & 0x3FFF) + 1;
      final height = ((bits >> 14) & 0x3FFF) + 1;
      return ui.Size(width.toDouble(), height.toDouble());
  }
  return null;
}

int _uint32(Uint8List bytes, int at) =>
    (bytes[at] << 24) | (bytes[at + 1] << 16) | (bytes[at + 2] << 8) |
    bytes[at + 3];

int _uint24(Uint8List bytes, int at) =>
    bytes[at] | (bytes[at + 1] << 8) | (bytes[at + 2] << 16);
