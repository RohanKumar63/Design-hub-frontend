import '../../../../core/media/media_picker.dart';

/// Step 1 of store setup.
class StoreBasicInfo {
  const StoreBasicInfo({
    required this.brandName,
    required this.category,
    required this.experience,
    required this.mobile,
    this.tagline = '',
    this.studioAddress = '',
  });

  final String brandName;
  final String category;
  final String experience;

  /// The designer's 10-digit Indian mobile number. Private: sent to the
  /// admin for the store review, never shown on the store.
  final String mobile;
  final String tagline;
  final String studioAddress;
}

/// One collection the designer offers (step 2). Same fields and rules as
/// Add / Edit Collection, so a collection made here opens there unchanged.
class ServiceDraft {
  const ServiceDraft({
    required this.title,
    required this.description,
    required this.priceInr,
    required this.deliveryDays,
    this.category = '',
    this.priceMaxInr,
    this.images = const [],
  });

  final String title;

  /// Defaults to the store's category from step 1.
  final String category;
  final String description;

  /// Price range in whole rupees: from [priceInr] up to [priceMaxInr].
  final int priceInr;
  final int? priceMaxInr;
  final int deliveryDays;
  final List<PickedImage> images;
}

/// One collection block on step 2 exactly as typed, including half-filled
/// fields, so the step can be put back after Previous or an app restart.
class ServiceFormValues {
  const ServiceFormValues({
    this.title = '',
    this.category = '',
    this.description = '',
    this.price = '',
    this.priceMax = '',
    this.delivery = '',
    this.images = const [],
  });

  final String title;
  final String category;
  final String description;
  final String price;
  final String priceMax;
  final String delivery;
  final List<PickedImage> images;
}

/// One portfolio category (step 3), as on Add New Portfolio: a name and
/// its images.
class PortfolioDraft {
  const PortfolioDraft({required this.title, this.images = const []});

  final String title;
  final List<PickedImage> images;
}

/// Everything collected so far while setting up the store. It is passed
/// forward from screen to screen and sent to the backend on the last step.
class StoreSetupDraft {
  const StoreSetupDraft({
    this.basicInfo,
    this.services = const [],
    this.portfolio = const [],
  });

  final StoreBasicInfo? basicInfo;
  final List<ServiceDraft> services;

  /// Portfolio categories in the order the designer added them.
  final List<PortfolioDraft> portfolio;

  /// Every portfolio image, category by category.
  List<PickedImage> get portfolioImages => [
    for (final c in portfolio) ...c.images,
  ];

  StoreSetupDraft copyWith({
    StoreBasicInfo? basicInfo,
    List<ServiceDraft>? services,
    List<PortfolioDraft>? portfolio,
  }) => StoreSetupDraft(
    basicInfo: basicInfo ?? this.basicInfo,
    services: services ?? this.services,
    portfolio: portfolio ?? this.portfolio,
  );
}
