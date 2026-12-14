import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/services.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/share_launcher.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../reporting/domain/content_report.dart';
import '../../../reporting/presentation/block_store.dart';
import '../../../reporting/presentation/report_sheet.dart';
import '../../domain/reel.dart';
import '../widgets/reel_view.dart';
import '../../../user/rewards/presentation/like_rewards.dart';
import '../../../user/auth/presentation/require_account.dart';

/// Full-screen vertical reel player, shared by both sides of the app.
/// Only [scope] differs:
/// - [AllReels]: user Reels tab, every designer's reels.
/// - [DesignerReels]: opened from a store's Reels section, that designer only.
/// - [MyReels]: designer side, the signed-in designer's own reels. They can
///   delete them but not like them, and there is no "View Store".
class ReelsScreen extends StatefulWidget {
  const ReelsScreen({
    super.key,
    required this.scope,
    this.startReelId,
    this.repository,
  });

  final ReelScope scope;

  /// The reel that was tapped; the player starts there.
  final String? startReelId;

  /// `null` = the app-wide one from [Services] (mock or API).
  final ReelRepository? repository;

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  ReelRepository get _repository =>
      widget.repository ?? Services.instance.reels;

  final _pages = PageController();
  final List<Reel> _reels = [];
  String? _cursor;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  int _current = 0;

  /// Bumped on every reload so a slow old response is ignored.
  int _generation = 0;

  bool get _isOwner => widget.scope is MyReels;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ReelsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The Reels tab is reused when Home opens it at another reel.
    if (oldWidget.scope != widget.scope ||
        oldWidget.startReelId != widget.startReelId) {
      _load();
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    if (!_loading || _error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final page = await _repository.loadReels(
        widget.scope,
        startReelId: widget.startReelId,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        final blocked = BlockedStoresStore.instance;
        _reels
          ..clear()
          ..addAll(
            widget.scope is AllReels
                ? page.reels.where((r) => !blocked.isBlocked(r.designerId))
                : page.reels,
          );
        _cursor = page.nextCursor;
        _current = 0;
        _loading = false;
      });
      if (_pages.hasClients) _pages.jumpToPage(0);
    } catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    final cursor = _cursor;
    if (cursor == null || _loadingMore) return;
    final generation = _generation;
    _loadingMore = true;
    try {
      final page = await _repository.loadReels(
        widget.scope,
        startReelId: widget.startReelId,
        cursor: cursor,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        final blocked = BlockedStoresStore.instance;
        final known = {for (final r in _reels) r.id};
        _reels.addAll(
          page.reels.where(
            (r) =>
                !known.contains(r.id) &&
                (widget.scope is! AllReels || !blocked.isBlocked(r.designerId)),
          ),
        );
        _cursor = page.nextCursor;
      });
    } catch (_) {
      // Keep what is shown; the next swipe near the end tries again.
    } finally {
      _loadingMore = false;
    }
  }

  void _onPage(int index) {
    // Rebuild so only the reel on screen plays.
    setState(() => _current = index);
    if (index >= _reels.length - 2) _loadMore();
  }

  void _replace(Reel reel) {
    final i = _reels.indexWhere((r) => r.id == reel.id);
    if (i >= 0) setState(() => _reels[i] = reel);
  }

  /// Big-heart plays per reel id (bumped = play once more).
  final _hearts = <String, int>{};

  void _heart(String reelId) =>
      setState(() => _hearts[reelId] = (_hearts[reelId] ?? 0) + 1);

  /// Optimistic like; rolled back with a message if the server refuses.
  ///
  /// The first coin of the app run shows the "+1 Coin Earned!" popup; every
  /// other like (button or double tap) plays the Instagram-style big heart.
  Future<void> _toggleLike(Reel reel) async {
    // Guests browse only: liking (and its coin) needs an account.
    if (!await requireAccount(context, reason: 'like reels and earn coins')) {
      return;
    }
    if (!mounted) return;
    final liked = !reel.isLiked;
    // Popup already used this run: no coin popup can come, heart at once.
    final popupUsed = LikeRewards.celebratedThisRun;
    if (liked && popupUsed) _heart(reel.id);
    _replace(
      reel.copyWith(
        isLiked: liked,
        likeCount: reel.likeCount + (liked ? 1 : -1),
      ),
    );
    try {
      await _repository.setLiked(reel.id, liked: liked);
    } catch (_) {
      if (!mounted) return;
      _replace(reel);
      _toast('Could not update. Try again.');
      return;
    }
    // 1 coin from this designer (once per reel); the first coin after the
    // app starts shows the "+1 Coin Earned!" popup.
    if (liked && mounted) {
      final popup = await LikeRewards.onLiked(
        context,
        designerId: reel.designerId,
        contentId: reel.id,
        isReel: true,
      );
      // No coin this time (already earned for this reel): the heart.
      if (!popup && !popupUsed && mounted) _heart(reel.id);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---- Navigation (the only place the scopes behave differently) ----

  void _back() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(switch (widget.scope) {
      AllReels() => AppRoutes.home,
      DesignerReels(:final designerId) => AppRoutes.designerProfile(
        designerId,
        tab: 'reels',
      ),
      MyReels() => AppRoutes.designerHome,
    });
  }

  /// `null` hides "View Store" (a designer is already in their own store).
  VoidCallback? _storeOpener(Reel reel) => switch (widget.scope) {
    AllReels() => () => context.push(AppRoutes.reelsDesigner(reel.designerId)),
    // Opened from this store: go back to it rather than stacking a copy.
    DesignerReels() =>
      () => context.canPop()
          ? context.pop()
          : context.go(AppRoutes.designerProfile(reel.designerId)),
    MyReels() => null,
  };

  Future<void> _more() async {
    if (_reels.isEmpty) return;
    final reel = _reels[_current.clamp(0, _reels.length - 1)];
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isOwner)
                _SheetAction(
                  icon: AppIcons.trash2,
                  label: 'Delete reel',
                  color: AppColors.error,
                  onTap: () => Navigator.pop(context, 'delete'),
                )
              else ...[
                _SheetAction(
                  icon: AppIcons.share,
                  label: 'Share reel',
                  onTap: () => Navigator.pop(context, 'share'),
                ),
                _SheetAction(
                  icon: AppIcons.store,
                  label: 'View store',
                  onTap: () => Navigator.pop(context, 'store'),
                ),
                _SheetAction(
                  icon: AppIcons.flag,
                  label: 'Report reel',
                  color: AppColors.error,
                  onTap: () => Navigator.pop(context, 'report'),
                ),
                _SheetAction(
                  icon: AppIcons.userX,
                  label: 'Block store',
                  color: AppColors.error,
                  onTap: () => Navigator.pop(context, 'block'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'share':
        await _share(reel);
      case 'store':
        _storeOpener(reel)?.call();
      case 'report':
        await _report(reel);
      case 'block':
        await _block(reel);
      case 'delete':
        await _delete(reel);
    }
  }

  Future<void> _block(Reel reel) async {
    final blocked = await confirmAndBlockDesigner(
      context,
      designerId: reel.designerId,
      designerName: reel.designerName,
      postId: reel.id,
      contentType: ReportContentType.reel,
    );
    if (!blocked || !mounted) return;
    setState(() {
      _reels.removeWhere((r) => r.designerId == reel.designerId);
      _current = _current.clamp(0, _reels.isEmpty ? 0 : _reels.length - 1);
    });
  }

  Future<void> _share(Reel reel) async {
    final title = reel.caption.trim().isEmpty
        ? reel.designerName
        : reel.caption.trim();
    final handle = reel.designerHandle.isEmpty ? '' : ' by @${reel.designerHandle}';
    final ok = await Services.instance.share.shareText(
      '$title$handle on Flaunze\n${ShareLinks.reel(reel.id)}',
      subject: reel.designerName,
    );
    if (!ok && mounted) _toast('Could not open the share sheet.');
  }

  Future<void> _report(Reel reel) async {
    await showReportContentSheet(
      context,
      designerId: reel.designerId,
      postId: reel.id,
      contentType: ReportContentType.reel,
    );
  }

  Future<void> _delete(Reel reel) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this reel?'),
        content: const Text('It will be removed from your store.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    try {
      await _repository.delete(reel.id);
      if (!mounted) return;
      setState(() {
        _reels.removeWhere((r) => r.id == reel.id);
        _current = _current.clamp(0, _reels.isEmpty ? 0 : _reels.length - 1);
      });
      _toast('Reel deleted');
    } catch (_) {
      if (mounted) _toast('Could not delete. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Room for the system bar (the Reels tab hides the bottom nav).
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final page = AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.mediaBackground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            _body(bottomInset),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: ReelsTopBar(
                  onBack: _back,
                  onMore: _reels.isEmpty ? null : _more,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    // The Reels tab has no bottom nav: the system back gesture goes Home
    // (like the Back button) instead of closing the app. Only while this
    // page is on screen; hidden tabs and pushed players are left alone.
    if (widget.scope is! AllReels || Router.maybeOf(context) == null) {
      return page;
    }
    return BackButtonListener(
      onBackButtonPressed: () async {
        if (!mounted || !TickerMode.getValuesNotifier(context).value.enabled) {
          return false;
        }
        _back();
        return true;
      },
      child: page,
    );
  }

  Widget _body(double bottomInset) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.surface),
      );
    }
    if (_error != null) {
      return _Message(
        text: 'Could not load reels.',
        actionLabel: 'Retry',
        onAction: _load,
      );
    }
    if (_reels.isEmpty) {
      return _Message(
        text: _isOwner ? 'You have not posted any reels yet.' : 'No reels yet.',
      );
    }
    return PageView.builder(
      controller: _pages,
      scrollDirection: Axis.vertical,
      onPageChanged: _onPage,
      itemCount: _reels.length,
      itemBuilder: (_, i) {
        final reel = _reels[i];
        final openStore = _storeOpener(reel);
        return ReelView(
          key: ValueKey(reel.id),
          reel: reel,
          bottomInset: bottomInset,
          active: i == _current,
          onLike: _isOwner ? null : () => _toggleLike(reel),
          heartTrigger: _hearts[reel.id] ?? 0,
          onDesigner: openStore,
          onViewStore: openStore,
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.body(size: 14, color: AppColors.onScrimMuted),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.onPrimary,
                  side: const BorderSide(color: AppColors.onPrimary),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.primaryDark,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: AppIcon(icon, size: 22, color: color),
      title: Text(
        label,
        style: AppText.body(size: 15, weight: FontWeight.w500, color: color),
      ),
      onTap: onTap,
    );
  }
}
