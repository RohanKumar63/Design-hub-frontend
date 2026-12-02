import 'package:flutter/material.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/config/app_features.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/photo_viewer.dart';
import '../../domain/designer_profile.dart';
import 'service_widgets.dart';

/// Opens the service popup (Figma 267:2007) over a dark green scrim.
/// [onBook] runs after the popup closes; `null` hides Book Now (the
/// designer viewing their own service).
Future<void> showServiceDetail(
  BuildContext context, {
  required DesignerService service,
  required VoidCallback? onBook,
}) async {
  // No Book Now while booking is switched off.
  if (!AppFeatures.instance.booking) onBook = null;
  final book = await showDialog<bool>(
    context: context,
    barrierColor: AppColors.photoScrim,
    barrierLabel: 'Close',
    builder: (_) =>
        ServiceDetailDialog(service: service, canBook: onBook != null),
  );
  if (book == true) onBook?.call();
}

/// Gallery with thumbnails, title, price / delivery, about, Book Now.
/// Pops `true` when Book Now is tapped.
class ServiceDetailDialog extends StatefulWidget {
  const ServiceDetailDialog({
    super.key,
    required this.service,
    this.canBook = true,
  });

  final DesignerService service;
  final bool canBook;

  @override
  State<ServiceDetailDialog> createState() => _ServiceDetailDialogState();
}

class _ServiceDetailDialogState extends State<ServiceDetailDialog> {
  final _pages = PageController();
  int _photo = 0;

  List<String> get _photos => widget.service.gallery;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index) {
    if (index < 0 || index >= _photos.length) return;
    _pages.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    return Dialog(
      backgroundColor: AppColors.background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390, maxHeight: 820),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _Gallery(
                photos: _photos,
                controller: _pages,
                index: _photo,
                onPage: (i) => setState(() => _photo = i),
                onPrevious: () => _go(_photo - 1),
                onNext: () => _go(_photo + 1),
                onOpen: (i) => showPhotoViewer(
                  context,
                  photos: _photos,
                  initialIndex: i,
                  title: s.title,
                ),
              ),
              if (_photos.length > 1) ...[
                const SizedBox(height: 8),
                _Thumbnails(photos: _photos, selected: _photo, onTap: _go),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  ServiceIconBadge(
                    iconKey: s.iconKey,
                    size: 48,
                    iconSize: 28,
                    color: AppColors.primaryLight,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.title,
                          style: AppText.heading(
                            size: 20,
                            weight: FontWeight.w600,
                            color: AppColors.primary,
                            height: 26 / 20,
                          ),
                        ),
                        if (s.description.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            s.description,
                            style: AppText.body(
                              size: 12,
                              color: AppColors.textSecondary,
                              height: 16 / 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _Facts(service: s),
              if (s.about.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'About this New Arrival',
                  style: AppText.heading(
                    size: 18,
                    weight: FontWeight.w600,
                    color: AppColors.primary,
                    height: 24 / 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.about,
                  style: AppText.body(
                    size: 12,
                    color: AppColors.textBody,
                    height: 19 / 12,
                  ),
                ),
              ],
              if (widget.canBook) ...[
                const SizedBox(height: 24),
                _BookNowButton(onTap: () => Navigator.pop(context, true)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.photos,
    required this.controller,
    required this.index,
    required this.onPage,
    required this.onPrevious,
    required this.onNext,
    required this.onOpen,
  });

  final List<String> photos;
  final PageController controller;
  final int index;
  final ValueChanged<int> onPage;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// Tap on a photo: open it full screen.
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 240,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photos.isEmpty)
              const AppImage(null)
            else
              PageView.builder(
                controller: controller,
                onPageChanged: onPage,
                itemCount: photos.length,
                itemBuilder: (_, i) => Semantics(
                  button: true,
                  label: 'View photo ${i + 1} full screen',
                  child: GestureDetector(
                    onTap: () => onOpen(i),
                    child: AppImage(photos[i]),
                  ),
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: _CircleButton(
                icon: AppIcons.x,
                tooltip: 'Close',
                color: AppColors.background,
                iconColor: AppColors.primary,
                iconSize: 18,
                onTap: () => Navigator.pop(context, false),
              ),
            ),
            if (photos.length > 1) ...[
              if (index > 0)
                Positioned(
                  left: 10,
                  top: 100,
                  child: _CircleButton(
                    icon: AppIcons.chevronLeft,
                    tooltip: 'Previous photo',
                    onTap: onPrevious,
                  ),
                ),
              if (index < photos.length - 1)
                Positioned(
                  right: 10,
                  top: 100,
                  child: _CircleButton(
                    icon: AppIcons.chevronRight,
                    tooltip: 'Next photo',
                    onTap: onNext,
                  ),
                ),
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.photoScrim,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${index + 1}/${photos.length}',
                    style: AppText.body(
                      size: 11,
                      color: AppColors.background,
                      height: 16 / 11,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppColors.photoScrim,
    this.iconColor = AppColors.onPrimary,
    this.iconSize = 20,
  });

  final String icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;
  final Color iconColor;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: AppIcon(icon, size: iconSize, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumbnails extends StatelessWidget {
  const _Thumbnails({
    required this.photos,
    required this.selected,
    required this.onTap,
  });

  final List<String> photos;
  final int selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: LayoutBuilder(
        builder: (context, c) {
          // Five fit across, like the design; more scroll sideways.
          final width = (c.maxWidth - 6 * 4) / 5;
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photos.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) => Semantics(
              button: true,
              selected: i == selected,
              label: 'Photo ${i + 1}',
              child: GestureDetector(
                onTap: () => onTap(i),
                child: Container(
                  width: width,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: i == selected
                          ? AppColors.primary
                          : AppColors.border,
                      width: i == selected ? 2 : 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: AppImage(photos[i]),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "Starting from ₹… | Delivery Time … Days".
class _Facts extends StatelessWidget {
  const _Facts({required this.service});

  final DesignerService service;

  @override
  Widget build(BuildContext context) {
    Widget fact(String icon, String label, String value) => Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIcon(icon, size: 24, color: AppColors.primary),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppText.body(size: 11, color: AppColors.textSecondary),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 16,
                    weight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            fact(
              AppIcons.indianRupee,
              'Price Range',
              Formatters.priceRange(
                service.price,
                service.priceMax,
                compact: true,
              ),
            ),
            Container(width: 1, color: AppColors.imagePlaceholder),
            fact(
              AppIcons.clock,
              'Delivery Time',
              Formatters.days(service.turnaroundDays),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookNowButton extends StatelessWidget {
  const _BookNowButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Book Now',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primary,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 54,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: [
                  const Spacer(),
                  const AppIcon(
                    AppIcons.calendar,
                    size: 20,
                    color: AppColors.background,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Book Now',
                    style: AppText.body(
                      size: 15,
                      weight: FontWeight.w600,
                      color: AppColors.background,
                    ),
                  ),
                  const Spacer(),
                  const AppIcon(
                    AppIcons.arrowRight,
                    size: 20,
                    color: AppColors.background,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
