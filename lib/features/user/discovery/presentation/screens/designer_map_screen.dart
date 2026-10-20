import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/session/session.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/maps_launcher.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../domain/discovery_models.dart';

/// What the search results hand to the map view (`extra`).
class MapViewArgs {
  const MapViewArgs({required this.designers, this.query});

  final List<DesignerSummary> designers;
  final String? query;
}

/// USER: Search results → Map View. The results nearest first, each with
/// Directions in Google Maps, and the whole area opened in Google Maps.
class DesignerMapScreen extends StatelessWidget {
  const DesignerMapScreen({super.key, required this.designers, this.query});

  final List<DesignerSummary> designers;

  /// What was searched (for the Google Maps search), e.g. "bridal".
  final String? query;

  static MapPlace placeOf(DesignerSummary d) => MapPlace(
    name: d.name,
    address: d.city,
    latitude: d.latitude,
    longitude: d.longitude,
  );

  Future<void> _open(BuildContext context, Future<bool> launch) async {
    if (!await launch && context.mounted) {
      showPageToast(context, 'Could not open Google Maps.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final maps = Services.instance.maps;
    final sorted = [...designers]
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    final city = Session.city;
    final what = (query ?? '').trim().isEmpty ? 'Fashion designers' : query!;
    return SimplePage(
      title: 'Map View',
      subtitle: '${sorted.length} designers near $city, nearest first.',
      children: [
        PageButton(
          label: 'Open this area in Google Maps',
          icon: AppIcons.map,
          onPressed: () => _open(context, maps.search('$what in $city')),
        ),
        const SizedBox(height: 16),
        if (sorted.isEmpty)
          Text(
            'No designers to show.',
            style: AppText.body(size: 13, color: AppColors.textSecondary),
          ),
        for (final (i, d) in sorted.indexed)
          PageCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: AppText.body(
                      size: 12,
                      weight: FontWeight.w700,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AppImage(d.imageUrl, width: 52, height: 52),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => context.push(AppRoutes.designerProfile(d.id)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body(
                            size: 14,
                            weight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${d.city} · ${Formatters.distance(d.distanceKm)}',
                          maxLines: 2,
                          style: AppText.body(
                            size: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Directions to ${d.name}',
                  onPressed: () => _open(context, maps.directions(placeOf(d))),
                  icon: const Icon(Icons.directions, color: AppColors.primary),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
