/// What the backend calls the designer's collections. The app calls them
/// Collections on screen; the backend is renaming its "services" to
/// "collections". Every API path and JSON key for them comes from here, so
/// a different final name is a one-line change.
///
/// Sending uses these names. Reading accepts the new and the old
/// ("services") names, so answers work before and after the rename.
abstract final class ApiNames {
  /// Path segment: `/api/designer/store/collections/:id`.
  static const collections = 'collections';

  /// Photo uploads: `/api/designer/store/collection-images`,
  /// `/api/designer/setup/collection-images`.
  static const collectionImages = 'collection-images';

  /// The list in `POST /api/designer/setup/complete` and in store answers.
  static const collectionsKey = 'collections';

  /// One collection wrapped in an answer (`{ "collection": { … } }`).
  static const collectionKey = 'collection';

  /// Keys read from answers, new name first.
  static const listKeys = [collectionsKey, 'services'];
  static const wrapperKeys = [collectionKey, 'service'];
  static const idKeys = ['id', 'collectionId', 'serviceId'];
}
