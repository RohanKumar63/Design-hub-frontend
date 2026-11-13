import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/confirm_dialog.dart';
import '../../../../../core/widgets/discard_guard.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../../../../core/widgets/tap_target.dart';
import '../../../../../core/network/api_json.dart';
import '../../../../user/rewards/presentation/coin_widgets.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../domain/designer_coupon.dart';

DesignerCouponRepository get _repo => Services.instance.designerCoupons;

void _toast(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

String _minOrderText(num minOrder) => minOrder <= 0
    ? 'No minimum order'
    : 'Min. order ${Formatters.rupees(minOrder)}';

// ── Store Coupons ───────────────────────────────────────────────────────────

/// DESIGNER: Home → All Actions → Store Coupons. The coupons customers can
/// unlock with the coins they earn by liking this designer's posts and
/// reels: create, edit, pause and delete them.
class DesignerCouponsScreen extends StatefulWidget {
  const DesignerCouponsScreen({super.key});

  @override
  State<DesignerCouponsScreen> createState() => _DesignerCouponsScreenState();
}

class _DesignerCouponsScreenState extends State<DesignerCouponsScreen> {
  List<DesignerCoupon> _coupons = const [];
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
      final items = await _repo.loadCoupons();
      if (!mounted) return;
      setState(() {
        _coupons = items;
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

  void _replace(DesignerCoupon c) => setState(() {
    _coupons = [for (final x in _coupons) x.id == c.id ? c : x];
  });

  Future<void> _open([DesignerCoupon? c]) async {
    final saved = await context.push<DesignerCoupon>(
      c == null
          ? AppRoutes.designerCouponNew
          : AppRoutes.designerCouponEdit(c.id),
    );
    if (saved == null || !mounted) return;
    _toast(context, c == null ? 'Coupon created' : 'Coupon saved');
    _load();
  }

  Future<void> _toggle(DesignerCoupon c, bool active) async {
    setState(() => _busy.add(c.id));
    try {
      _replace(await _repo.setActive(c.id, active: active));
      if (mounted) {
        _toast(
          context,
          active ? '${c.title} is live for customers' : '${c.title} is paused',
        );
      }
    } catch (_) {
      if (mounted) _toast(context, 'Could not update ${c.title}. Try again.');
    } finally {
      if (mounted) setState(() => _busy.remove(c.id));
    }
  }

  Future<void> _delete(DesignerCoupon c) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete coupon?',
      message:
          'Customers will no longer be able to unlock ${c.title}. Coupons '
          'already unlocked can still be used until they expire.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep it',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _busy.add(c.id));
    try {
      await _repo.deleteCoupon(c.id);
      if (!mounted) return;
      setState(() => _coupons = _coupons.where((x) => x.id != c.id).toList());
      _toast(context, '${c.title} deleted');
    } catch (_) {
      if (mounted) _toast(context, 'Could not delete ${c.title}. Try again.');
    } finally {
      if (mounted) setState(() => _busy.remove(c.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = _coupons
        .where((c) => c.status == DesignerCouponStatus.active)
        .length;
    final unlocked = _coupons.fold(0, (a, c) => a + c.unlockedCount);
    final redeemed = _coupons.fold(0, (a, c) => a + c.redeemedCount);
    return SimplePage(
      title: 'Store Coupons',
      subtitle:
          'Customers earn 1 coin each time they like one of your posts or '
          'reels, and spend those coins on these coupons at your store.',
      inDesignerShell: true,
      bottom: _failed
          ? null
          : PageButton(
              label: 'Create Coupon',
              icon: AppIcons.plus,
              onPressed: _loading ? null : () => _open(),
            ),
      children: [
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_failed)
          ErrorState(message: 'Could not load your coupons.', onRetry: _load)
        else if (_coupons.isEmpty)
          const EmptyState(
            message:
                'No coupons yet. Create one, e.g. 20% off on orders over '
                '₹11,999 for 100 coins.',
            icon: AppIcons.badgePercent,
          )
        else ...[
          _RedeemBanner(
            onTap: () async {
              await context.push(AppRoutes.designerCouponRedeem);
              if (mounted) _load();
            },
          ),
          const SizedBox(height: 14),
          StatGrid(
            columns: 3,
            children: [
              StatTile(label: 'Live', value: '$live'),
              StatTile(label: 'Unlocked', value: '$unlocked'),
              StatTile(label: 'Redeemed', value: '$redeemed'),
            ],
          ),
          const PageSection('Your Coupons'),
          for (final c in _coupons)
            _CouponCard(
              coupon: c,
              busy: _busy.contains(c.id),
              onEdit: () => _open(c),
              onDelete: () => _delete(c),
              onToggle: (v) => _toggle(c, v),
            ),
        ],
      ],
    );
  }
}

/// "Customer at the counter?" shortcut to Redeem Coupon.
class _RedeemBanner extends StatelessWidget {
  const _RedeemBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Redeem a customer coupon',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryFill,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const AppIcon(
                    AppIcons.scanLine,
                    size: 22,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Redeem a coupon',
                        style: AppText.body(
                          size: 14,
                          weight: FontWeight.w700,
                          color: AppColors.onPrimary,
                        ),
                      ),
                      Text(
                        'Customer at the counter? Scan their QR.',
                        style: AppText.body(
                          size: 11.5,
                          color: AppColors.onScrimMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 20,
                  color: AppColors.onPrimary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CouponCard extends StatelessWidget {
  const _CouponCard({
    required this.coupon,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  final DesignerCoupon coupon;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    final expired = c.status == DesignerCouponStatus.expired;
    return PageCard(
      padding: EdgeInsets.zero,
      child: Opacity(
        opacity: expired ? 0.7 : 1,
        child: Column(
          children: [
            InkWell(
              onTap: busy ? null : onEdit,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PercentBadge(percent: c.discountPercent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        button: true,
                        label:
                            '${c.title}, ${_minOrderText(c.minOrder)}, '
                            '${c.costCoins} coins, ${c.status.label}, '
                            'valid till ${Formatters.dateMedium(c.validUntil)}',
                        excludeSemantics: true,
                        child: _Terms(coupon: c),
                      ),
                    ),
                    _Toggle(
                      value: c.status == DesignerCouponStatus.active,
                      enabled: !busy && !expired,
                      label: c.title,
                      onChanged: onToggle,
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${c.unlockedCount} unlocked · '
                      '${c.redeemedCount} redeemed',
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit ${c.title}',
                    onPressed: busy ? null : onEdit,
                    icon: const AppIcon(
                      AppIcons.pencil,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Delete ${c.title}',
                    onPressed: busy ? null : onDelete,
                    icon: const AppIcon(
                      AppIcons.trash2,
                      size: 18,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Terms extends StatelessWidget {
  const _Terms({required this.coupon});

  final DesignerCoupon coupon;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    final (bg, fg) = switch (c.status) {
      DesignerCouponStatus.active => (AppColors.successBg, AppColors.success),
      DesignerCouponStatus.paused => (
        AppColors.warningBg,
        AppColors.warningText,
      ),
      DesignerCouponStatus.expired => (
        AppColors.surfaceVariant,
        AppColors.textSecondary,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              c.title,
              style: AppText.heading(
                size: 18,
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                c.status.label,
                style: AppText.body(
                  size: 11,
                  weight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _minOrderText(c.minOrder),
          style: AppText.body(size: 13, color: AppColors.textBody),
        ),
        const SizedBox(height: 6),
        CoinAmount(
          coins: c.costCoins,
          size: 13,
          style: AppText.body(
            size: 13,
            weight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${c.status == DesignerCouponStatus.expired ? 'Ended' : 'Valid till'}'
          ' ${Formatters.dateMedium(c.validUntil)} · Code ${c.code}',
          style: AppText.body(size: 12, color: AppColors.textSecondary),
        ),
        if (c.applicableOn.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            'On ${c.applicableOn}',
            style: AppText.body(size: 12, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _PercentBadge extends StatelessWidget {
  const _PercentBadge({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = couponTierColors(percent);
    return Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(
            '$percent%',
            style: AppText.heading(
              size: 18,
              weight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small on / off switch: live for customers or paused.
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
      label: 'Show $label to customers',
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
                color: value ? AppColors.primary : AppColors.borderStrong,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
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

// ── Create / Edit Coupon ────────────────────────────────────────────────────

/// DESIGNER: Store Coupons → Create Coupon / edit. Discount, minimum order,
/// coins needed, last valid day and what it applies to, with a live preview
/// of the coupon customers will see. Pops with the saved [DesignerCoupon].
class CouponFormScreen extends StatefulWidget {
  const CouponFormScreen({super.key, this.couponId});

  /// `null` = create a new coupon.
  final String? couponId;

  @override
  State<CouponFormScreen> createState() => _CouponFormScreenState();
}

class _CouponFormScreenState extends State<CouponFormScreen> {
  bool get _isEdit => widget.couponId != null;

  late Future<void> _ready = _load()..ignore();
  final _percent = TextEditingController();
  final _minOrder = TextEditingController();
  final _coins = TextEditingController();
  final _validText = TextEditingController();
  final _applies = TextEditingController();
  DateTime? _validUntil;
  bool _active = true;
  bool _busy = false;
  bool _dirty = false;
  bool _submitted = false;

  static DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    for (final c in [_percent, _minOrder, _coins, _applies]) {
      c.addListener(_markDirty);
    }
  }

  @override
  void dispose() {
    for (final c in [_percent, _minOrder, _coins, _validText, _applies]) {
      c.dispose();
    }
    super.dispose();
  }

  // Rebuilds on every edit so the preview and errors follow the typing.
  void _markDirty() => setState(() => _dirty = true);

  Future<void> _load() async {
    if (_isEdit) {
      final c = await _repo.loadCoupon(widget.couponId!);
      _percent.text = '${c.discountPercent}';
      _minOrder.text = '${c.minOrder.round()}';
      _coins.text = '${c.costCoins}';
      _applies.text = c.applicableOn;
      _active = c.status != DesignerCouponStatus.paused;
      // An expired coupon must get a new date before it can be saved.
      _setDate(c.validUntil.isAfter(_today) ? c.validUntil : null);
    } else {
      _setDate(DateTime(_today.year, _today.month + 1, _today.day));
    }
    _dirty = false;
  }

  void _setDate(DateTime? d) {
    _validUntil = d == null ? null : DateTime(d.year, d.month, d.day);
    _validText.text = d == null ? '' : Formatters.dateMedium(d);
  }

  // ---- Validation (shown after the first Save tap) ----

  int? get _percentValue => int.tryParse(_percent.text);
  int? get _minOrderValue =>
      _minOrder.text.isEmpty ? 0 : int.tryParse(_minOrder.text);
  int? get _coinsValue => int.tryParse(_coins.text);

  String? get _percentError {
    final v = _percentValue;
    if (v == null || v < minCouponPercent || v > maxCouponPercent) {
      return 'Enter a discount from $minCouponPercent% to $maxCouponPercent%';
    }
    return null;
  }

  String? get _minOrderError {
    final v = _minOrderValue;
    if (v == null || v > maxCouponMinOrder) {
      return 'Enter up to ${Formatters.rupees(maxCouponMinOrder)}';
    }
    return null;
  }

  String? get _coinsError {
    final v = _coinsValue;
    if (v == null || v < minCouponCoins || v > maxCouponCoins) {
      return 'Enter $minCouponCoins to $maxCouponCoins coins';
    }
    return null;
  }

  String? get _dateError =>
      _validUntil == null ? 'Choose the last day it can be used' : null;

  bool get _valid =>
      _percentError == null &&
      _minOrderError == null &&
      _coinsError == null &&
      _dateError == null;

  Future<void> _pickDate() async {
    final first = _today.add(const Duration(days: 1));
    final last = _today.add(maxCouponValidity);
    final current = _validUntil;
    final picked = await showDatePicker(
      context: context,
      helpText: 'Valid until',
      initialDate: current == null || current.isBefore(first)
          ? first
          : (current.isAfter(last) ? last : current),
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _setDate(picked);
      _dirty = true;
    });
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_valid) {
      return _toast(context, 'Please check the highlighted fields.');
    }
    setState(() => _busy = true);
    final draft = CouponDraft(
      discountPercent: _percentValue!,
      minOrder: _minOrderValue!,
      costCoins: _coinsValue!,
      validUntil: _validUntil!,
      applicableOn: _applies.text.trim(),
      active: _active,
    );
    try {
      final saved = _isEdit
          ? await _repo.updateCoupon(widget.couponId!, draft)
          : await _repo.createCoupon(draft);
      if (mounted) context.pop(saved);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      // The server's own reason (e.g. a duplicate offer) when it gives one.
      _toast(context, errorMessage(e, 'Could not save the coupon. Try again.'));
    }
  }

  void _leave() =>
      context.canPop() ? context.pop() : context.go(AppRoutes.designerCoupons);

  Future<void> _back() => leaveForm(context, isDirty: _dirty, onLeave: _leave);

  @override
  Widget build(BuildContext context) {
    return DiscardGuard(
      isDirty: () => _dirty,
      onLeave: _leave,
      child: FutureBuilder<void>(
        future: _ready,
        builder: (context, snap) {
          final loading = snap.connectionState != ConnectionState.done;
          return SimplePage(
            title: _isEdit ? 'Edit Coupon' : 'Create Coupon',
            subtitle:
                'Set the discount and how many of your coins a customer '
                'needs to unlock it.',
            inDesignerShell: true,
            onBack: _back,
            bottom: loading || snap.hasError
                ? null
                : PageButton(
                    label: _isEdit ? 'Save Changes' : 'Create Coupon',
                    busy: _busy,
                    onPressed: _save,
                  ),
            children: [
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snap.hasError)
                snap.error is CouponNotFoundException
                    ? EmptyState(
                        message: 'This coupon no longer exists.',
                        icon: AppIcons.badgePercent,
                        actionLabel: 'Back to coupons',
                        onAction: _leave,
                      )
                    : ErrorState(
                        message: 'Could not load the coupon.',
                        onRetry: () =>
                            setState(() => _ready = _load()..ignore()),
                      )
              else
                ..._form(),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _form() {
    final style = DesignerFieldStyle.serviceForm;
    final digits = [FilteringTextInputFormatter.digitsOnly];
    const gap = SizedBox(height: 16);
    return [
      _Preview(
        percent: _percentValue,
        minOrder: _minOrderValue,
        coins: _coinsValue,
        validUntil: _validUntil,
        appliesTo: _applies.text.trim(),
      ),
      const SizedBox(height: 20),
      DesignerField(
        label: 'Discount',
        hint: 'e.g. 20',
        controller: _percent,
        style: style,
        isRequired: true,
        iconAsset: AppIcons.badgePercent,
        trailingText: '% OFF',
        keyboardType: TextInputType.number,
        inputFormatters: [...digits, LengthLimitingTextInputFormatter(2)],
        errorText: _submitted ? _percentError : null,
      ),
      gap,
      DesignerField(
        label: 'Minimum Order',
        hint: 'e.g. 11999 (empty = no minimum)',
        controller: _minOrder,
        style: style,
        leadingText: '₹',
        keyboardType: TextInputType.number,
        inputFormatters: [...digits, LengthLimitingTextInputFormatter(7)],
        errorText: _submitted ? _minOrderError : null,
      ),
      gap,
      DesignerField(
        label: 'Coins Needed',
        hint: 'e.g. 100',
        controller: _coins,
        style: style,
        isRequired: true,
        iconAsset: AppIcons.coins,
        trailingText: 'coins',
        keyboardType: TextInputType.number,
        inputFormatters: [...digits, LengthLimitingTextInputFormatter(5)],
        errorText: _submitted ? _coinsError : null,
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          'Customers earn 1 coin from you per post or reel they like.',
          style: AppText.body(size: 12, color: AppColors.textSecondary),
        ),
      ),
      gap,
      DesignerField(
        label: 'Valid Until',
        hint: 'Choose a date',
        controller: _validText,
        style: style,
        isRequired: true,
        iconAsset: AppIcons.calendar,
        onTap: _pickDate,
        showChevron: true,
        errorText: _submitted ? _dateError : null,
      ),
      gap,
      DesignerField(
        label: 'Applies To',
        hint: 'All new arrivals',
        controller: _applies,
        style: style,
        isOptional: true,
        iconAsset: AppIcons.tag,
        maxLength: maxCouponApplicableOn,
      ),
      gap,
      PageCard(
        padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Live for customers',
                    style: AppText.body(
                      size: 14,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    _active
                        ? 'Customers can unlock it now.'
                        : 'Saved but hidden from customers.',
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            _Toggle(
              value: _active,
              enabled: !_busy,
              label: 'this coupon',
              onChanged: (v) => setState(() {
                _active = v;
                _dirty = true;
              }),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
      if (_isEdit)
        Text(
          'Changes apply to new unlocks. Customers who already unlocked '
          'this coupon keep the terms they unlocked.',
          style: AppText.body(size: 12, color: AppColors.textSecondary),
        ),
    ];
  }
}

/// What the customer will see in their wallet, updated while typing.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.percent,
    required this.minOrder,
    required this.coins,
    required this.validUntil,
    required this.appliesTo,
  });

  final int? percent;
  final int? minOrder;
  final int? coins;
  final DateTime? validUntil;
  final String appliesTo;

  @override
  Widget build(BuildContext context) {
    final p = percent ?? 0;
    final (bg, fg) = couponTierColors(p == 0 ? 20 : p);
    return Semantics(
      container: true,
      label: 'Preview',
      child: PageCard(
        margin: EdgeInsets.zero,
        color: bg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(AppIcons.ticket, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  'Customer preview',
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              p == 0 ? '–% OFF' : '$p% OFF',
              style: AppText.heading(
                size: 28,
                weight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${_minOrderText(minOrder ?? 0)} · '
              '${appliesTo.isEmpty ? 'All collections' : appliesTo}',
              style: AppText.body(size: 13, color: AppColors.textBody),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CoinAmount(
                      coins: coins ?? 0,
                      size: 14,
                      style: AppText.body(
                        size: 14,
                        weight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'coins to unlock',
                      style: AppText.body(
                        size: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (validUntil != null)
                  Text(
                    'Valid till ${Formatters.dateMedium(validUntil!)}',
                    style: AppText.body(
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
