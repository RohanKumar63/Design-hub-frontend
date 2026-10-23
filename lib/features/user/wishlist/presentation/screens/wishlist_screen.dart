import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../../discovery/domain/discovery_models.dart';
import '../../../discovery/presentation/widgets/home_cards.dart';
import '../wishlist_store.dart';

/// Profile → Wishlist: the designers the customer saved with a heart, most
/// recent first. Un-hearting a card removes it straight away.
class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key, this.store});

  /// `null` = the app-wide one from [Services].
  final WishlistStore? store;

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  WishlistStore get _store => widget.store ?? Services.instance.wishlist;

  late Future<List<DesignerSummary>> _items = _load();

  Future<List<DesignerSummary>> _load() async {
    await _store.ensureLoaded();
    return _store.repository.loadWishlist();
  }

  void _retry() => setState(() {
    _items = _load();
  });

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Wishlist',
      subtitle: 'Designers you saved. Tap the heart to remove one.',
      children: [
        AsyncView<List<DesignerSummary>>(
          future: _items,
          onRetry: _retry,
          builder: (context, items) => ListenableBuilder(
            listenable: _store,
            builder: (context, _) {
              // Live: a heart tapped here (or anywhere) updates the list.
              final saved = [
                for (final d in items)
                  if (_store.isSaved(d.id)) d,
              ];
              if (saved.isEmpty) {
                return EmptyState(
                  icon: AppIcons.heart,
                  message:
                      'No saved designers yet.\nTap the heart on a store to '
                      'save it here.',
                  actionLabel: 'Explore designers',
                  onAction: () => context.go(AppRoutes.home),
                );
              }
              return Column(
                children: [
                  for (final d in saved) ...[
                    StoreListCard(
                      key: ValueKey(d.id),
                      store: d,
                      onTap: () =>
                          context.push(AppRoutes.designerProfile(d.id)),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
