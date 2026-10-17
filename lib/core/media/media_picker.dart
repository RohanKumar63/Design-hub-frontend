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

/// A video chosen by the user. Only the name and path are kept (videos are
/// too large to hold in memory); the API layer uploads from [path].
class PickedVideo {
  const PickedVideo({required this.name, required this.path});

  final String name;
  final String path;
}

/// Gallery access behind an interface so screens can be tested without a
/// platform plugin.
abstract interface class MediaPicker {
  /// Lets the user pick up to [limit] images. Returns an empty list when the
  /// user cancels.
  Future<List<PickedImage>> pickImages({required int limit});

  /// Lets the user pick one video; `null` when they cancel.
  Future<PickedVideo?> pickVideo();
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

  @override
  Future<PickedVideo?> pickVideo() async {
    final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    return file == null ? null : PickedVideo(name: file.name, path: file.path);
  }
}
