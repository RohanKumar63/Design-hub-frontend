import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/content/app_banners.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../domain/designer_profile.dart';
import '../../domain/designer_repository.dart';
import '../widgets/service_detail_dialog.dart';
import '../widgets/service_widgets.dart';

/// A designer's full service list, "Our Services" (Figma 267:1792).
/// Tapping a service opens its popup (Figma 267:2007); Book Now opens the
/// booking page with that service picked. Pushed from the store page.
class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key, required this.designerId, this.repository});

  final String designerId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerRepository? repository;

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  DesignerRepository get _repository =>
      widget.repository ?? Services.instance.designers;

  late Future<List<DesignerService>> _services = _load();
  String _query = '';

  Future<List<DesignerService>> _load() =>
      _repository.loadServices(widget.designerId);

  void _retry() => setState(() => _services = _load());

  void _back() => context.canPop()
      ? context.pop()
      : context.go(AppRoutes.designerProfile(widget.designerId));

  void _open(DesignerService service) => showServiceDetail(
    context,
    service: service,
    onBook: () => context.push(
      AppRoutes.bookAppointment(widget.designerId, serviceId: service.id),
    ),
  );

  List<DesignerService> _filter(List<DesignerService> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where(
          (s) =>
              s.title.toLowerCase().contains(q) ||
              s.description.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<List<DesignerService>>(
          future: _services,
          builder: (context, snapshot) {
            final Widget list;
            if (snapshot.connectionState != ConnectionState.done) {
              list = const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              );
            } else if (snapshot.hasError) {
              list = _MessageSliver(
                text: snapshot.error is DesignerNotFoundException
                    ? 'This designer is no longer available.'
                    : 'Could not load new arrivals.',
                actionLabel: snapshot.error is DesignerNotFoundException
                    ? null
                    : 'Retry',
                onAction: _retry,
              );
            } else {
              final all = snapshot.requireData;
              final shown = _filter(all);
              list = SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(child: _ListHeader(count: all.length)),
                  if (shown.isEmpty)
                    _MessageSliver(
                      text: all.isEmpty
                          ? 'No new arrivals yet.'
                          : 'No new arrivals match "${_query.trim()}".',
                    )
                  else
                    SliverList.separated(
                      itemCount: shown.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => ServiceListCard(
                        service: shown[i],
                        onTap: () => _open(shown[i]),
                      ),
                    ),
                ],
              );
            }
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _BackLink(onTap: _back)),
                const SliverToBoxAdapter(child: _Hero()),
                SliverToBoxAdapter(
                  child: _SearchField(
                    onChanged: (q) => setState(() => _query = q),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    0,
                    20,
                    24 + MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: list,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BackLink extends StatelessWidget {
  const _BackLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 9, 0, 0),
        child: Semantics(
          button: true,
          label: 'Back',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(
                      AppIcons.chevronLeft,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Back',
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "OUR SERVICES / Crafted for Every Occasion" card. The picture is a
/// changeable banner (backend may replace it).
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          color: AppColors.surfaceVariant,
          height: 170,
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 18, right: 8),
                  // Laid out at the design width and scaled down on narrow
                  // phones, so the text never grows taller than the card.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 196,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'OUR SERVICES',
                            style: AppText.body(
                              size: 10,
                              weight: FontWeight.w500,
                              color: AppColors.textBody,
                              letterSpacing: 2,
                              height: 12 / 9,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Crafted for\nEvery Occasion',
                            style: AppText.heading(
                              size: 24,
                              weight: FontWeight.w600,
                              color: AppColors.primary,
                              height: 28 / 24,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Explore our range of premium new arrivals to create '
                            'your perfect look.',
                            style: AppText.body(
                              size: 11,
                              color: AppColors.textBody,
                              height: 15 / 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(80),
                ),
                child: const SizedBox(
                  width: 140,
                  height: 170,
                  child: BannerImage(BannerSlot.servicesHero),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const AppIcon(
              AppIcons.search,
              size: 20,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                onChanged: onChanged,
                textInputAction: TextInputAction.search,
                style: AppText.body(size: 13, color: AppColors.primary),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: 'Search new arrivals...',
                  hintStyle: AppText.body(
                    size: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              'Our New Arrivals',
              style: AppText.heading(
                size: 22,
                weight: FontWeight.w600,
                color: AppColors.primary,
                height: 28 / 22,
              ),
            ),
          ),
          Text(
            '$count ${count == 1 ? 'New Arrival' : 'New Arrivals'}',
            style: AppText.body(size: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MessageSliver extends StatelessWidget {
  const _MessageSliver({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.body(size: 14, color: AppColors.textHint),
            ),
            if (actionLabel != null)
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ),
      ),
    );
  }
}
