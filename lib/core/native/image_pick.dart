import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// One picture chosen from the phone's gallery, already in memory so the screen
/// can weigh it before it goes anywhere.
class PickedImage {
  const PickedImage({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Picking a picture from the gallery.
///
/// A provider so a test can hand the screen a picture without the platform
/// picker, and so the picker itself stays out of the widgets.
final imagePickProvider = Provider<Future<PickedImage?> Function()>((ref) {
  return () async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    return PickedImage(name: file.name, bytes: await file.readAsBytes());
  };
});
