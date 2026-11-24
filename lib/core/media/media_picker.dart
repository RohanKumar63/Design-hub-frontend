import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Thrown when the photo library cannot be opened (e.g. permission denied).
class MediaPickerException implements Exception {
  const MediaPickerException(this.message);

  final String message;

  @override
  String toString() => message;
}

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
  const PickedVideo({required this.name, required this.path, this.bytes});

  final String name;
  final String path;

  /// File size; `null` when unknown.
  final int? bytes;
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

  /// Longest side of an uploaded photo, in pixels. Camera photos (4000 px,
  /// 3–8 MB each) are scaled down on the phone so 5 photos upload in
  /// seconds (~20 MB → under 1.5 MB); the server converts them to WebP.
  static const maxPhotoSide = 1920.0;

  /// JPEG quality (0–100) after scaling: no visible loss on a phone screen.
  static const photoQuality = 80;

  @override
  Future<List<PickedImage>> pickImages({required int limit}) async {
    try {
      // Scaled and re-compressed while picking (image_picker does it on the
      // phone; smaller photos are left as they are).
      final files = await ImagePicker().pickMultiImage(
        limit: limit,
        maxWidth: maxPhotoSide,
        maxHeight: maxPhotoSide,
        imageQuality: photoQuality,
      );
      return [
        for (final f in files)
          PickedImage(name: f.name, bytes: await f.readAsBytes()),
      ];
    } on PlatformException catch (e) {
      throw _deniedOrError(e);
    }
  }

  @override
  Future<PickedVideo?> pickVideo() async {
    try {
      final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (file == null) return null;
      int? bytes;
      try {
        bytes = await file.length();
      } catch (_) {
        // Unknown: the server still checks it.
      }
      return PickedVideo(name: file.name, path: file.path, bytes: bytes);
    } on PlatformException catch (e) {
      throw _deniedOrError(e);
    }
  }

  static MediaPickerException _deniedOrError(PlatformException e) {
    final code = e.code.toLowerCase();
    if (code.contains('denied') || code.contains('access')) {
      return const MediaPickerException(
        'Allow photo library access in your phone\'s Settings to choose '
        'photos or videos.',
      );
    }
    return const MediaPickerException(
      'Could not open your photo library. Please try again.',
    );
  }
}
