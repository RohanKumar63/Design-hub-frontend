/// Lists the designer forms pick from (design categories, experience ranges,
/// delivery times). They come from the backend so they can change without an
/// app update.
abstract interface class DesignerCatalogRepository {
  Future<List<String>> loadCategories();

  Future<List<String>> loadExperienceRanges();

  Future<List<String>> loadDeliveryTimes();

  /// Job titles for the profile "Profession" picker.
  Future<List<String>> loadProfessions();
}
