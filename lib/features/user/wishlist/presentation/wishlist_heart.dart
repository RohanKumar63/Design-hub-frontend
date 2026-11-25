import 'package:flutter/material.dart';

import '../../../../app/di/services.dart';
import '../../auth/presentation/require_account.dart';

/// Every heart in the app calls this: flips [designerId] in the app-wide
/// wishlist and, if the server refuses (the heart flips back), says so.
/// [announce] also confirms success (the store page menu has no heart to
/// look at).
Future<void> toggleWishlist(
  BuildContext context,
  String designerId, {
  bool announce = false,
}) async {
  if (!await requireAccount(context, reason: 'save designers you like')) {
    return;
  }
  if (!context.mounted) return;
  final store = Services.instance.wishlist;
  final messenger = ScaffoldMessenger.maybeOf(context);
  final ok = await store.toggle(designerId);
  if (messenger == null) return;
  if (!ok) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Could not update your wishlist.')),
      );
  } else if (announce) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            store.isSaved(designerId)
                ? 'Saved to wishlist'
                : 'Removed from wishlist',
          ),
        ),
      );
  }
}
