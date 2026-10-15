import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/widgets/soon_badge.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../../../../core/widgets/hide_on_scroll.dart';
import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../common/presentation/widgets/designer_load_states.dart';
import '../../../shell/presentation/widgets/designer_top_bar.dart';
import '../../domain/designer_service.dart';

/// Filter tabs; [status] null = all services.
enum _Filter {
  all('All Services', null),
  active('Active', ServiceStatus.active),
  inactive('Inactive', ServiceStatus.inactive),
  drafts('Drafts', ServiceStatus.draft);

  const _Filter(this.label, this.status);

  final String label;
  final ServiceStatus? status;
}

/// DESIGNER services tab: list, filter, switch on/off and delete services
/// (Figma 125:481).
class ManageServicesScreen extends StatefulWidget {
  const ManageServicesScreen({super.key, this.repository});

  /// `null` = the app-wide one from [Services] (mock or API).
  final DesignerServiceRepository? repository;

  @override
  State<ManageServicesScreen> createState() => _ManageServicesScreenState();
}

class _ManageServicesScreenState extends State<ManageServicesScreen> {
  DesignerServiceRepository get _repository =>
      widget.repository ?? Services.instance.designerServices;

  _Filter _filter = _Filter.all;
  List<DesignerService> _services = const [];
  final Set<String> _busy = {};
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
      final items = await _repository.loadServices();
      if (!mounted) return;
      setState(() {
        _services = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  void _replace(DesignerService s) => setState(() {
    _services = [for (final x in _services) x.id == s.id ? s : x];
  });

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Optimistic: flips the switch at once and rolls back if the call fails.
  Future<void> _toggle(DesignerService s, bool active) async {
    final before = s;
    _replace(
      s.copyWith(
        status: active ? ServiceStatus.active : ServiceStatus.inactive,
      ),
    );
    setState(() => _busy.add(s.id));
    try {
      _replace(await _repository.setActive(s.id, active: active));
    } catch (_) {
      if (!mounted) return;
      _replace(before);
      _snack('Could not update "${s.title}". Try again.');
    } finally {
      if (mounted) setState(() => _busy.remove(s.id));
    }
  }

  Future<void> _delete(DesignerService s) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete service?',
      message: '"${s.title}" will be removed from your store.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep it',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy.add(s.id));
    try {
      await _repository.deleteService(s.id);
      if (!mounted) return;
      setState(() => _services = _services.where((x) => x.id != s.id).toList());
      _snack('"${s.title}" deleted');
    } catch (_) {
      if (mounted) _snack('Could not delete "${s.title}". Try again.');
    } finally {
      if (mounted) setState(() => _busy.remove(s.id));
    }
  }

  Future<void> _showMore(DesignerService s) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetItem(
              icon: AppIcons.pencil,
              label: 'Edit service',
              onTap: () => Navigator.pop(sheet, 'edit'),
            ),
            _SheetItem(
              icon: AppIcons.trash2,
              label: 'Delete service',
              color: AppColors.inactiveText,
              onTap: () => Navigator.pop(sheet, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'edit':
        _openForm(s.id);
      case 'delete':
        _delete(s);
    }
  }

  void _soon(String what) => showDesignerComingSoon(context, what);

  /// Add ([id] null) or edit a service; reloads and confirms when saved.
  Future<void> _openForm([String? id]) async {
    final saved = await context.push<Object?>(
      id == null
          ? AppRoutes.designerServiceNew
          : AppRoutes.designerServiceEdit(id),
    );
    if (saved == null || !mounted) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(id == null ? 'Service added' : 'Service updated'),
        ),
      );
  }

  int _count(ServiceStatus status) =>
      _services.where((s) => s.status == status).length;

  @override
  Widget build(BuildContext context) {
    final visible = _filter.status == null
        ? _services
        : _services.where((s) => s.status == _filter.status).toList();
    return ColoredBox(
      color: AppColors.panelBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const HideOnScrollHeader(
              child: DesignerTopBar(padding: EdgeInsets.fromLTRB(24, 8, 24, 8)),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.servicesGreen,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(
                    top: 16,
                    bottom: designerNavClearance(context),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _Title(onAdd: _openForm),
                    ),
                    const SizedBox(height: 24),
                    _Filters(
                      selected: _filter,
                      counts: {
                        for (final f in _Filter.values)
                          if (f.status != null) f: _count(f.status!),
                      },
                      onChanged: (f) => setState(() => _filter = f),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _loading
                          ? const DesignerLoading(
                              color: AppColors.servicesGreen,
                            )
                          : _failed
                          ? DesignerMessage(
                              text: 'Could not load your services.',
                              actionLabel: 'Retry',
                              onAction: _load,
                              color: AppColors.servicesGreen,
                            )
                          : visible.isEmpty
                          ? DesignerMessage(
                              text: _services.isEmpty
                                  ? 'No services yet. Add your first one.'
                                  : 'No ${_filter.label.toLowerCase()} services.',
                            )
                          : Column(
                              children: [
                                for (final s in visible) ...[
                                  _ServiceCard(
                                    service: s,
                                    busy: _busy.contains(s.id),
                                    onToggle: (v) => _toggle(s, v),
                                    onMore: () => _showMore(s),
                                    onEdit: () => _openForm(s.id),
                                    onView: () => _soon('Service preview'),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                              ],
                            ),
                    ),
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

class _Title extends StatelessWidget {
  const _Title({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Manage Services',
                style: AppText.heading(
                  size: 28,
                  weight: FontWeight.w700,
                  color: AppColors.servicesInk,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.servicesGreen,
              borderRadius: BorderRadius.circular(100),
              child: InkWell(
                onTap: onAdd,
                borderRadius: BorderRadius.circular(100),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIcon(
                        AppIcons.plus,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Add New\nService',
                        textAlign: TextAlign.center,
                        style: AppText.body(
                          size: 10,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Add, edit or remove your services. Showcase what you do best.',
          style: AppText.body(
            size: 12,
            weight: FontWeight.w500,
            color: AppColors.servicesMuted,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  final _Filter selected;
  final Map<_Filter, int> counts;
  final ValueChanged<_Filter> onChanged;

  static (Color, Color) _badgeColors(ServiceStatus s) => switch (s) {
    ServiceStatus.active => (AppColors.activeBg, AppColors.activeText),
    ServiceStatus.inactive => (AppColors.inactiveBg, AppColors.inactiveText),
    ServiceStatus.draft => (AppColors.draftBg, AppColors.chipStoneText),
  };

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          for (final f in _Filter.values) ...[
            if (f.index > 0) const SizedBox(width: 8),
            Semantics(
              button: true,
              selected: f == selected,
              child: GestureDetector(
                onTap: () => onChanged(f),
                child: MinTapArea(
                  minWidth: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: f == selected
                          ? AppColors.servicesGreen
                          : AppColors.chipStone,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          f.label,
                          style: AppText.body(
                            size: 12,
                            weight: f == selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: f == selected
                                ? Colors.white
                                : AppColors.chipStoneText,
                          ),
                        ),
                        if (f.status != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _badgeColors(f.status!).$1,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${counts[f] ?? 0}',
                              style: AppText.body(
                                size: 10,
                                weight: FontWeight.w700,
                                color: _badgeColors(f.status!).$2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.busy,
    required this.onToggle,
    required this.onMore,
    required this.onEdit,
    required this.onView,
  });

  final DesignerService service;
  final bool busy;
  final ValueChanged<bool> onToggle;
  final VoidCallback onMore;
  final VoidCallback onEdit;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final s = service;
    final (badgeBg, badgeFg) = _Filters._badgeColors(s.status);
    final meta = AppText.body(
      size: 12,
      weight: FontWeight.w500,
      color: AppColors.servicesMuted,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.servicesLine),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AppImage(
                  s.imageUrl,
                  width: 100,
                  height: 110,
                  semanticLabel: s.title,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Takes the free space; on narrow phones the badge
                        // shrinks instead of pushing the switch off the card.
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  s.status.label,
                                  style: AppText.body(
                                    size: 11,
                                    weight: FontWeight.w700,
                                    color: badgeFg,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Drafts must be completed before they can go live.
                        _Toggle(
                          value: s.status == ServiceStatus.active,
                          enabled: !busy && s.status != ServiceStatus.draft,
                          label: s.title,
                          onChanged: onToggle,
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: busy ? null : onMore,
                          tooltip: 'More options',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: const AppIcon(
                            AppIcons.ellipsis,
                            size: 18,
                            color: AppColors.servicesMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading(
                        size: 16,
                        weight: FontWeight.w700,
                        color: AppColors.servicesInk,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AppColors.servicesMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Meta(
                icon: AppIcons.tag,
                text: Formatters.rupees(s.price),
                style: meta.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.servicesInk,
                ),
              ),
              const _Divider(),
              _Meta(
                icon: AppIcons.clock,
                text: Formatters.days(s.deliveryDays),
                style: meta,
              ),
              const _Divider(),
              _Meta(icon: AppIcons.layers, text: s.category, style: meta),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _CardButton(
                  icon: AppIcons.pencil,
                  label: 'Edit',
                  outlined: true,
                  onTap: onEdit,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _CardButton(
                  icon: AppIcons.eye,
                  label: 'View',
                  soon: true,
                  outlined: false,
                  onTap: onView,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact switch from the design (36 × 20).
class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.value,
    required this.enabled,
    required this.label,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: 'Show $label to clients',
      child: GestureDetector(
        onTap: enabled ? () => onChanged(!value) : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: MinTapArea(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 36,
              height: 20,
              padding: const EdgeInsets.all(2),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? AppColors.servicesGreen : AppColors.toggleOff,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text, required this.style});

  final String icon;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 14, color: AppColors.servicesMuted),
        const SizedBox(width: 4),
        Text(text, style: style),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 10, color: AppColors.servicesLine);
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.icon,
    required this.label,
    required this.outlined,
    required this.onTap,
    this.soon = false,
  });

  final String icon;

  /// Feature not built yet: shows a "Soon" tag.
  final bool soon;

  final String label;
  final bool outlined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: outlined ? Colors.white : AppColors.viewBtnBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: outlined
            ? const BorderSide(color: AppColors.servicesGreen)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(icon, size: 14, color: AppColors.servicesGreen),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppText.body(
                  size: 13,
                  weight: FontWeight.w600,
                  color: AppColors.servicesGreen,
                ),
              ),
              if (soon) ...[const SizedBox(width: 6), const SoonBadge()],
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetItem extends StatelessWidget {
  const _SheetItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.servicesInk,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: AppIcon(icon, size: 20, color: color),
      title: Text(
        label,
        style: AppText.body(size: 14, weight: FontWeight.w600, color: color),
      ),
      onTap: onTap,
    );
  }
}
