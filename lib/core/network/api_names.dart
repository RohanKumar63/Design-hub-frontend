/// What the backend calls the designer's collections. The app calls them
/// Collections on screen; the backend is renaming its "services" to
/// "collections". Every API path and JSON key for them comes from here, so
/// a different final name is a one-line change.
///
/// Sending uses these names. They are the live server's names
/// (`services`, checked in its Swagger): the rename is not deployed yet, and
/// `collections` paths answer "Route not found". When it is, change the
/// four constants below. Reading accepts both names either way.
abstract final class ApiNames {
  /// Path segment: `/api/designer/store/services/:id`
  /// (after the rename: `collections`).
  static const collections = 'services';

  /// Photo uploads: `/api/designer/store/service-images`,
  /// `/api/designer/setup/service-images` (after: `collection-images`).
  static const collectionImages = 'service-images';

  /// The list in `POST /api/designer/setup/complete` and in store answers
  /// (after: `collections`).
  static const collectionsKey = 'services';

  /// One collection wrapped in an answer (`{ "service": { … } }`).
  static const collectionKey = 'service';

  /// Keys read from answers, both names.
  static const listKeys = ['collections', 'services'];
  static const wrapperKeys = ['collection', 'service'];
  static const idKeys = ['id', 'collectionId', 'serviceId'];
}
