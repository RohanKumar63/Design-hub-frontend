import 'dart:typed_data';

/// Pictures held in memory under a `memory://…` address, so a just-picked
/// photo can be shown anywhere `AppImage` is used before (or instead of) an
/// upload. The mock repositories "upload" here; the real API returns URLs.
abstract final class MemoryImages {
  static const scheme = 'memory://';
  static final Map<String, Uint8List> _images = {};
  static int _next = 1;

  /// Stores [bytes] and returns its address.
  static String put(Uint8List bytes) {
    final address = '$scheme${_next++}';
    _images[address] = bytes;
    return address;
  }

  /// `null` when the address is unknown (e.g. after an app restart).
  static Uint8List? get(String address) => _images[address];
}
