import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/utils/text_scale.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/dashed_border.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_portfolio.dart';
import '../widgets/portfolio_dialogs.dart';

/// DESIGNER Portfolio tab: their categories, laid out like the store's
/// Portfolio page customers see (cover, name, photo count). Tap a category
/// to manage its pictures, "…" to rename or delete it, Add New to create
/// one. No limit on categories or pictures.
class MyPortfolioScreen extends StatefulWidget {
  const MyPortfolioScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerPortfolioRepository? repository;

  @override
  State<MyPortfolioScreen> createState() => _MyPortfolioScreenState();
}

class _MyPortfolioScreenState extends State<MyPortfolioScreen> {
  DesignerPortfolioRepository get _repository =>
      widget.repository ?? Services.instance.designerPortfolio;

  List<PortfolioCategory> _categories = const [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final categories = await _repository.loadCategories();
      if (mounted) setState(() => _categories = categories);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    final saved = await context.push<Object?>(AppRoutes.designerPortfolioNew);
    if (saved != null && mounted) {
      await _load();
      _toast('Category added to your portfolio');
    }
  }

  /// The category page can add, remove, rename or delete.
  Future<void> _open(PortfolioCategory category) async {
    await context.push(AppRoutes.designerPortfolioCategory(category.id));
    if (mounted) _load();
  }

  Future<void> _menu(PortfolioCategory category) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const AppIcon(AppIcons.imagePlus, size: 20),
                title: const Text('Add images'),
                onTap: () => Navigator.pop(sheet, 'open'),
              ),
              ListTile(
                leading: const AppIcon(AppIcons.pencil, size: 20),
                title: const Text('Rename category'),
                onTap: () => Navigator.pop(sheet, 'rename'),
              ),
              ListTile(
                leading: const AppIcon(
                  AppIcons.trash2,
                  size: 20,
                  color: AppColors.portfolioFormStar,
                ),
                title: const Text('Delete category'),
                onTap: () => Navigator.pop(sheet, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'open':
        await _open(category);
      case 'rename':
        final renamed = await renamePortfolioCategory(
          context,
          _repository,
          category,
        );
        if (renamed != null && mounted) {
          await _load();
          _toast('Category renamed');
        }
      case 'delete':
        final deleted = await deletePortfolioCategory(
          context,
          _repository,
          category,
        );
        if (deleted && mounted) {
          await _load();
          _toast('Category deleted');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = _categories.fold(0, (n, c) => n + c.photoCount);
    return ColoredBox(
      color: AppColors.portfolioPageBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            HideOnScrollHeader(
              child: DesignerTopBar(
                leading: DesignerBackLink(
                  onTap: () => context.go(AppRoutes.designerHome),
                  color: AppColors.portfolioTeal,
                ),
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                avatarSize: 32,
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.portfolioTeal,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    designerNavClearance(context),
                  ),
                  children: [
                    _Header(onAdd: _add),
                    const SizedBox(height: 18),
                    _Summary(categories: _categories.length, photos: photos),
                    const SizedBox(height: 16),
                    if (_loading && _categories.isEmpty)
                      const DesignerLoading(color: AppColors.portfolioTeal)
                    else if (_failed && _categories.isEmpty)
                      DesignerMessage(
                        text: 'Could not load your portfolio.',
                        actionLabel: 'Retry',
                        onAction: _load,
                        color: AppColors.portfolioTeal,
                      )
                    else
                      _Grid(
                        categories: _categories,
                        onOpen: _open,
                        onMenu: _menu,
                        onAdd: _add,
                      ),
                    const SizedBox(height: 18),
                    const _Tips(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My Portfolio',
                style: AppText.heading(
                  size: 30,
                  weight: FontWeight.w700,
                  color: AppColors.portfolioTeal,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Showcase your best work and attract more clients.',
                style: AppText.body(
                  size: 13,
                  color: AppColors.portfolioFormMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        FilledButton.icon(
          onPressed: onAdd,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.portfolioTeal,
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const AppIcon(AppIcons.plus, size: 16, color: Colors.white),
          label: Text(
            'Add New',
            style: AppText.body(
              size: 13,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

/// "Group your work into categories" + how much is in the portfolio.
class _Summary extends StatelessWidget {
  const _Summary({required this.categories, required this.photos});

  final int categories;
  final int photos;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.portfolioTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.portfolioFormLine),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Center(
              child: AppIcon(
                AppIcons.image,
                size: 18,
                color: AppColors.portfolioTeal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Group your designs into categories',
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppColors.portfolioFormInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Add as many images as you like to each category. JPG or '
                  'PNG, maximum 5 MB per image.',
                  style: AppText.body(
                    size: 11,
                    color: AppColors.portfolioFormMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Text(
                '$photos',
                style: AppText.heading(
                  size: 20,
                  weight: FontWeight.w700,
                  color: AppColors.portfolioFormInk,
                ),
              ),
              Text(
                photos == 1 ? 'image' : 'images',
                style: AppText.body(
                  size: 10,
                  color: AppColors.portfolioFormMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.categories,
    required this.onOpen,
    required this.onMenu,
    required this.onAdd,
  });

  final List<PortfolioCategory> categories;
  final ValueChanged<PortfolioCategory> onOpen;
  final ValueChanged<PortfolioCategory> onMenu;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      // 136 px picture + a caption that grows with the system text size.
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        // Same card as the store's Portfolio page.
        childAspectRatio: 178 / (136 + 49 * textGrowth(context)),
      ),
      itemCount: categories.length + 1,
      itemBuilder: (_, i) => i == categories.length
          ? _AddTile(onTap: onAdd)
          : _CategoryCard(
              category: categories[i],
              onOpen: () => onOpen(categories[i]),
              onMenu: () => onMenu(categories[i]),
            ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.onOpen,
    required this.onMenu,
  });

  final PortfolioCategory category;
  final VoidCallback onOpen;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final c = category;
    final count = '${c.photoCount} ${c.photoCount == 1 ? 'Photo' : 'Photos'}';
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.portfolioFormLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Open ${c.title}, $count',
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onOpen,
                child: AppImage(c.coverUrl),
              ),
            ),
          ),
          SizedBox(
            height: 49 * textGrowth(context),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onOpen,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.heading(
                              size: 14,
                              weight: FontWeight.w700,
                              color: AppColors.portfolioInk,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            count,
                            style: AppText.body(
                              size: 11,
                              color: AppColors.photoCount,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Options for ${c.title}',
                  excludeSemantics: true,
                  child: InkResponse(
                    onTap: onMenu,
                    radius: 22,
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: AppIcon(
                        AppIcons.ellipsisVertical,
                        size: 18,
                        color: AppColors.portfolioFormInk,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add Category',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: DashedBorder(
          color: AppColors.portfolioFormMuted,
          radius: 14,
          fill: AppColors.portfolioPageBg,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: AppColors.portfolioTeal,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: AppIcon(
                      AppIcons.plus,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add Category',
                  style: AppText.body(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.portfolioFormInk,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tips extends StatelessWidget {
  const _Tips();

  // Fixed help copy of the app, not backend data.
  static const _tips = [
    'Upload clear, high-quality images',
    'Show different types of designs',
    'Include close-up shots to highlight details',
    'Keep your portfolio updated regularly',
  ];

  @override
  Widget build(BuildContext context) {
    final body = AppText.body(size: 11, color: AppColors.portfolioFormInk);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.portfolioTint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.portfolioFormLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: AppIcon(
                    AppIcons.lightbulb,
                    size: 16,
                    color: AppColors.portfolioTeal,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Tips for a Great Portfolio',
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: AppColors.portfolioFormInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final tip in _tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: body),
                  Expanded(child: Text(tip, style: body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
