import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// An image chosen by the user. Bytes are kept in memory so it renders on
/// every platform (mobile and web).
class PickedImage {
  const PickedImage({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  int get sizeInBytes => bytes.length;
}

/// Gallery access behind an interface so screens can be tested without a
/// platform plugin.
abstract interface class MediaPicker {
  /// Lets the user pick up to [limit] images. Returns an empty list when the
  /// user cancels.
  Future<List<PickedImage>> pickImages({required int limit});
}

class GalleryMediaPicker implements MediaPicker {
  const GalleryMediaPicker();

  @override
  Future<List<PickedImage>> pickImages({required int limit}) async {
    final files = await ImagePicker().pickMultiImage(limit: limit);
    return [
      for (final f in files)
        PickedImage(name: f.name, bytes: await f.readAsBytes()),
    ];
  }
}
