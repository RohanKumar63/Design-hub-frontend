import '../../../../core/media/media_picker.dart';

/// Step 1 of store setup.
class StoreBasicInfo {
  const StoreBasicInfo({
    required this.brandName,
    required this.category,
    required this.experience,
    this.tagline = '',
    this.studioAddress = '',
  });

  final String brandName;
  final String category;
  final String experience;
  final String tagline;
  final String studioAddress;
}

/// One service the designer offers (step 2).
class ServiceDraft {
  const ServiceDraft({
    required this.title,
    required this.description,
    required this.priceInr,
    required this.deliveryTime,
    this.priceMaxInr,
    this.images = const [],
  });

  final String title;
  final String description;

  /// Price range in whole rupees: from [priceInr] up to [priceMaxInr].
  final int priceInr;
  final int? priceMaxInr;
  final String deliveryTime;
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

  /// Portfolio images in the order the designer arranged them.
  final List<PickedImage> portfolio;

  StoreSetupDraft copyWith({
    StoreBasicInfo? basicInfo,
    List<ServiceDraft>? services,
    List<PickedImage>? portfolio,
  }) => StoreSetupDraft(
    basicInfo: basicInfo ?? this.basicInfo,
    services: services ?? this.services,
    portfolio: portfolio ?? this.portfolio,
  );
}
