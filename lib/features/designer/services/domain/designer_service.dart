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
  });

  final String id;
  final String title;
  final String description;

  /// Whole rupees; shown with `Formatters.rupees`.
  final num price;
  final int deliveryDays;
  final String category;
  final ServiceStatus status;

  /// Cover picture URL from the backend (mock uses an asset path).
  final String? imageUrl;

  DesignerService copyWith({ServiceStatus? status}) => DesignerService(
    id: id,
    title: title,
    description: description,
    price: price,
    deliveryDays: deliveryDays,
    category: category,
    status: status ?? this.status,
    imageUrl: imageUrl,
  );
}

/// The designer's own services. Mock now, backend later.
abstract interface class DesignerServiceRepository {
  Future<List<DesignerService>> loadServices();

  /// Turns a service on or off for clients. Returns the updated service.
  Future<DesignerService> setActive(String id, {required bool active});

  Future<void> deleteService(String id);
}
