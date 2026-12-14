import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/simple_page.dart';
import '../block_store.dart';

/// Customer: stores the user has blocked (Account Settings → Data & Privacy →
/// Blocked Stores). Allows unblocking to restore their posts and reels.
class BlockedStoresScreen extends StatefulWidget {
  const BlockedStoresScreen({super.key});

  @override
  State<BlockedStoresScreen> createState() => _BlockedStoresScreenState();
}

class _BlockedStoresScreenState extends State<BlockedStoresScreen> {
  final _store = BlockedStoresStore.instance;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _store.ensureLoaded().whenComplete(() {
      if (mounted) setState(() => _loaded = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Blocked Designers',
      subtitle:
          'Posts and reels from blocked designers stay hidden. Tap Unblock to '
          'restore them.',
      children: [
        if (!_loaded)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          ListenableBuilder(
            listenable: _store,
            builder: (context, _) {
              final items = _store.entries;
              if (items.isEmpty) {
                return PageCard(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.block_outlined,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'You have not blocked any stores.',
                          style: AppText.body(
                            size: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  for (final entry in items)
                    PageCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      child: InfoRow(
                        icon: AppIcons.store,
                        title: entry.name,
                        detail: 'Blocked ${Formatters.timeAgo(entry.blockedAt)}',
                        trailing: OutlinedButton(
                          onPressed: () async {
                            await _store.unblock(entry.id);
                            if (context.mounted) {
                              showPageToast(
                                context,
                                '${entry.name} unblocked.',
                              );
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(color: AppColors.primary),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Unblock'),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}
