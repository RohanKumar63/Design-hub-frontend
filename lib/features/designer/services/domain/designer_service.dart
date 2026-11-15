import '../../content/domain/content_models.dart';

/// Whether clients can see and book a service.
enum ServiceStatus {
  active('Active'),
  inactive('Inactive'),
  draft('Draft');

  const ServiceStatus(this.label);

  final String label;
}

/// One service the designer offers in their store.
class DesignerService {
  const DesignerService({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.deliveryDays,
    required this.category,
    required this.status,
    this.imageUrl,
    this.photoUrls = const [],
    this.priceMax,
  });

  final String id;
  final String title;
  final String description;

  /// Lowest price, whole rupees. Shown with [priceMax] as a range
  /// (`Formatters.priceRange`).
  final num price;

  /// Highest price; `null` or equal to [price] = one fixed price.
  final num? priceMax;
  final int deliveryDays;
  final String category;
  final ServiceStatus status;

  /// Cover picture URL from the backend (mock uses an asset path).
  final String? imageUrl;

  /// All service pictures (cover first); empty = [imageUrl] only.
  final List<String> photoUrls;

  DesignerService copyWith({ServiceStatus? status}) => DesignerService(
    id: id,
    title: title,
    description: description,
    price: price,
    priceMax: priceMax,
    deliveryDays: deliveryDays,
    category: category,
    status: status ?? this.status,
    imageUrl: imageUrl,
    photoUrls: photoUrls,
  );
}

/// What the Add / Edit Service form sends (Figma 125:811).
class ServiceDraft {
  const ServiceDraft({
    required this.title,
    required this.category,
    required this.description,
    required this.price,
    required this.deliveryDays,
    this.priceMax,
    this.images = const [],
    this.publish = true,
  });

  final String title;
  final String category;
  final String description;

  /// Price range in rupees: from [price] up to [priceMax].
  final num price;
  final num? priceMax;
  final int deliveryDays;

  /// Up to [maxServiceImages]; the first is the cover.
  final List<DraftMedia> images;

  /// true = visible to clients now (active); false = saved as a draft.
  final bool publish;
}

/// Field limits shared by the form and the (mock) server.
const maxServiceTitle = 100;
const maxServiceDescription = 500;
const maxServiceImages = 5;

/// Lowest price (₹) a service can be listed at.
const minServicePrice = 2000;

/// Longest delivery time a service can promise.
const maxDeliveryDays = 365;

/// Most New Arrivals one store can have, counting drafts and switched-off
/// ones. The server must refuse the 11th too.
const maxStoreServices = 10;

/// Shown when the store already has [maxStoreServices] New Arrivals.
const serviceLimitMessage =
    'You can add up to $maxStoreServices new arrivals. '
    'Delete one to add another.';

/// Creating a service when the store already has [maxStoreServices].
class ServiceLimitException implements Exception {
  const ServiceLimitException();

  String get message => serviceLimitMessage;
}

/// The service is gone (deleted elsewhere) or not this designer's.
class ServiceNotFoundException implements Exception {
  const ServiceNotFoundException(this.id);

  final String id;
}

/// The designer's own services. Mock now, backend later.
abstract interface class DesignerServiceRepository {
  Future<List<DesignerService>> loadServices();

  /// Turns a service on or off for clients. Returns the updated service.
  Future<DesignerService> setActive(String id, {required bool active});

  Future<void> deleteService(String id);

  /// Categories the designer can pick for a service.
  Future<List<String>> loadCategories();

  Future<DesignerService> loadService(String id);

  /// Creates a service; returns it (status from [ServiceDraft.publish]).
  Future<DesignerService> createService(ServiceDraft draft);

  Future<DesignerService> updateService(String id, ServiceDraft draft);
}
