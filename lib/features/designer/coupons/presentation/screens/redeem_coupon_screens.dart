import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../../app/di/services.dart';
import '../../../../../app/router/app_routes.dart';
import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/utils/redeem_qr.dart';
import '../../../../../core/widgets/app_icon.dart';
import '../../../../../core/widgets/simple_page.dart';
import '../../../../../core/widgets/state_views.dart';
import '../../../common/presentation/widgets/designer_field.dart';
import '../../domain/designer_coupon.dart';

DesignerCouponRepository get _repo => Services.instance.designerCoupons;

/// Opens the camera to read a coupon QR; returns what it read, or `null`.
/// Tests swap this out (there is no camera).
typedef QrScanner = Future<String?> Function(BuildContext context);

Future<String?> _scanWithCamera(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const QrScanScreen(),
      ),
    );

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}

// ── Redeem Coupon (counter) ────────────────────────────────────────────────

/// DESIGNER: Store Coupons → Redeem. Staff scan the QR on the customer's
/// phone (or type the redemption ID printed under it), then check the bill
/// on the next page. Recently redeemed coupons are listed below.
class RedeemCouponScreen extends StatefulWidget {
  const RedeemCouponScreen({super.key, this.scanner});

  /// Defaults to the camera ([QrScanScreen]).
  final QrScanner? scanner;

  @override
  State<RedeemCouponScreen> createState() => _RedeemCouponScreenState();
}

class _RedeemCouponScreenState extends State<RedeemCouponScreen> {
  final _id = TextEditingController();
  late Future<List<CouponRedemption>> _recent = _repo.loadRedemptions()
    ..ignore();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  void _reloadRecent() => setState(() {
    _recent = _repo.loadRedemptions()..ignore();
  });

  Future<void> _scan() async {
    final raw = await (widget.scanner ?? _scanWithCamera)(context);
    if (raw == null || !mounted) return;
    await _verify(raw);
  }

  Future<void> _verify(String raw) async {
    final key = RedeemQr.parse(raw);
    if (key.isEmpty) {
      setState(
        () => _error = 'Enter the redemption ID, e.g. ${RedemptionId.example}.',
      );
      return;
    }
    // Typed IDs carry a check character: a typo stops here, so it can
    // never open another customer's coupon.
    if (!RedeemQr.isQr(raw) && !RedemptionId.isValid(key)) {
      setState(
        () => _error =
            'This ID is not right. Check each character against the '
            "customer's screen (it looks like ${RedemptionId.example}).",
      );
      return;
    }
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final found = await _repo.findRedemption(key);
      if (!mounted) return;
      HapticFeedback.selectionClick();
      _id.clear();
      await context.push(AppRoutes.designerRedemption(found.id), extra: found);
      if (mounted) _reloadRecent();
    } on RedemptionException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not check this coupon. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SimplePage(
      title: 'Redeem Coupon',
      subtitle:
          'Scan the QR on the customer\'s phone, or type the redemption ID '
          'printed under it.',
      inDesignerShell: true,
      children: [
        _ScanCard(onTap: _busy ? null : _scan),
        const _OrDivider(),
        DesignerField(
          label: 'Redemption ID',
          hint: 'e.g. ${RedemptionId.example}',
          controller: _id,
          style: DesignerFieldStyle.serviceForm,
          iconAsset: AppIcons.ticket,
          textInputAction: TextInputAction.search,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9- ]')),
            LengthLimitingTextInputFormatter(16),
          ],
          errorText: _error,
          onSubmitted: _verify,
        ),
        const SizedBox(height: 12),
        PageButton(
          label: 'Check Coupon',
          outlined: true,
          busy: _busy,
          onPressed: () => _verify(_id.text),
        ),
        const PageSection('Recently Redeemed'),
        AsyncView<List<CouponRedemption>>(
          future: _recent,
          onRetry: _reloadRecent,
          errorMessage: 'Could not load redeemed coupons.',
          builder: (context, items) => items.isEmpty
              ? const EmptyState(
                  icon: AppIcons.receipt,
                  message: 'Coupons you redeem will show here.',
                )
              : PageCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, r) in items.indexed) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            indent: 66,
                            color: AppColors.divider,
                          ),
                        _RecentRow(
                          redemption: r,
                          onTap: () => context.push(
                            AppRoutes.designerRedemption(r.id),
                            extra: r,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

/// The big "scan" target: a dark panel with a viewfinder.
class _ScanCard extends StatelessWidget {
  const _ScanCard({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Scan customer QR',
      excludeSemantics: true,
      child: Material(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  height: 78,
                  child: CustomPaint(
                    painter: const _ViewfinderPainter(
                      color: AppColors.secondaryFill,
                      corner: 18,
                      stroke: 3,
                    ),
                    child: const Center(
                      child: AppIcon(
                        AppIcons.qrCode,
                        size: 34,
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Scan customer\'s QR',
                        style: AppText.heading(
                          size: 19,
                          weight: FontWeight.w600,
                          color: AppColors.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Customer opens My Coupons and shows the QR.',
                        style: AppText.body(
                          size: 12,
                          color: AppColors.onScrimMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryFill,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AppIcon(
                              AppIcons.camera,
                              size: 15,
                              color: AppColors.primaryDark,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Open Camera',
                              style: AppText.body(
                                size: 12,
                                weight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          const Expanded(child: Divider(color: AppColors.border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'OR TYPE THE ID',
              style: AppText.body(
                size: 10.5,
                weight: FontWeight.w600,
                color: AppColors.textHint,
              ).copyWith(letterSpacing: 1.2),
            ),
          ),
          const Expanded(child: Divider(color: AppColors.border)),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.redemption, required this.onTap});

  final CouponRedemption redemption;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = redemption;
    final bill = r.billAmount ?? 0;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            _Initials(name: r.customerName),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '${r.title} · ${r.id}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(
                      size: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '−${Formatters.rupees(r.discountOn(bill))}',
                  style: AppText.body(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: AppColors.success,
                  ),
                ),
                if (r.usedAt case final at?)
                  Text(
                    Formatters.dayMonth(at),
                    style: AppText.body(size: 11, color: AppColors.textHint),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.name, this.size = 40});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.secondaryLight,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials(name),
        style: AppText.body(
          size: size * 0.36,
          weight: FontWeight.w700,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }
}

/// Four corner brackets, like a camera viewfinder.
class _ViewfinderPainter extends CustomPainter {
  const _ViewfinderPainter({
    required this.color,
    required this.corner,
    required this.stroke,
  });

  final Color color;
  final double corner;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final w = size.width;
    final h = size.height;
    final c = corner;
    final path = Path()
      ..moveTo(0, c)
      ..lineTo(0, 0)
      ..lineTo(c, 0)
      ..moveTo(w - c, 0)
      ..lineTo(w, 0)
      ..lineTo(w, c)
      ..moveTo(w, h - c)
      ..lineTo(w, h)
      ..lineTo(w - c, h)
      ..moveTo(c, h)
      ..lineTo(0, h)
      ..lineTo(0, h - c);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_ViewfinderPainter old) =>
      old.color != color || old.corner != corner || old.stroke != stroke;
}

// ── Camera ──────────────────────────────────────────────────────────────────

/// Full-screen camera with a square window; pops with the first QR read.
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final _camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _done = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final raw = b.rawValue;
      if (raw != null && raw.isNotEmpty) {
        _done = true;
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop(raw);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: AppColors.mediaBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _camera,
            onDetect: _onDetect,
            errorBuilder: (context, error) => _CameraError(
              permissionDenied:
                  error.errorCode == MobileScannerErrorCode.permissionDenied,
              message:
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                  ? 'Allow camera access in your phone\'s Settings to scan '
                        'coupons.'
                  : 'The camera could not start.',
            ),
          ),
          LayoutBuilder(
            builder: (context, box) {
              final side = (box.maxWidth * 0.68).clamp(200.0, 300.0);
              return CustomPaint(
                size: Size(box.maxWidth, box.maxHeight),
                painter: _WindowPainter(side: side),
              );
            },
          ),
          Positioned(
            top: pad.top + 8,
            left: 8,
            right: 8,
            child: Row(
              children: [
                _RoundIcon(
                  icon: AppIcons.x,
                  label: 'Close scanner',
                  onTap: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                ValueListenableBuilder<MobileScannerState>(
                  valueListenable: _camera,
                  builder: (context, state, _) {
                    if (state.torchState == TorchState.unavailable) {
                      return const SizedBox.shrink();
                    }
                    final on = state.torchState == TorchState.on;
                    return _RoundIcon(
                      icon: on ? AppIcons.flashlightOff : AppIcons.flashlight,
                      label: on ? 'Turn off torch' : 'Turn on torch',
                      onTap: _camera.toggleTorch,
                    );
                  },
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: pad.bottom + 40,
            child: Column(
              children: [
                Text(
                  'Point at the QR on the customer\'s phone',
                  textAlign: TextAlign.center,
                  style: AppText.body(
                    size: 15,
                    weight: FontWeight.w600,
                    color: AppColors.onPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ask them to turn the screen brightness up if it does '
                  'not read.',
                  textAlign: TextAlign.center,
                  style: AppText.body(size: 12, color: AppColors.onScrimMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.message, this.permissionDenied = false});

  final String message;
  final bool permissionDenied;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.mediaBackground,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                AppIcons.camera,
                size: 40,
                color: AppColors.onScrimMuted,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.body(size: 14, color: AppColors.onPrimary),
              ),
              const SizedBox(height: 16),
              if (permissionDenied)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    onPressed: Geolocator.openAppSettings,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                    ),
                    child: const Text('Open Settings'),
                  ),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Type the ID instead',
                  style: AppText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AppColors.secondaryFill,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Darkens everything but a centred square, with corner brackets on it.
class _WindowPainter extends CustomPainter {
  const _WindowPainter({required this.side});

  final double side;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero).translate(0, -24),
      width: side,
      height: side,
    );
    final window = RRect.fromRectAndRadius(rect, const Radius.circular(20));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRRect(window),
      ),
      Paint()..color = AppColors.scrimStrong,
    );
    canvas.save();
    canvas.translate(rect.left, rect.top);
    _ViewfinderPainter(
      color: AppColors.onPrimary,
      corner: 34,
      stroke: 4,
    ).paint(canvas, rect.size);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WindowPainter old) => old.side != side;
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AppColors.scrim,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: AppIcon(icon, size: 22, color: AppColors.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

// ── One customer's coupon: check the bill, redeem ──────────────────────────

/// DESIGNER: what the scan found. A valid coupon asks for the bill amount,
/// shows the discount and what the customer pays, and Redeem marks this
/// customer's coupon used. A used one shows the receipt of that visit.
class RedemptionScreen extends StatefulWidget {
  const RedemptionScreen({super.key, required this.redemptionId, this.initial});

  final String redemptionId;

  /// Already looked up (from the scan); skips the first load.
  final CouponRedemption? initial;

  @override
  State<RedemptionScreen> createState() => _RedemptionScreenState();
}

class _RedemptionScreenState extends State<RedemptionScreen> {
  final _bill = TextEditingController();
  CouponRedemption? _r;
  bool _loading = false;
  bool _failed = false;
  bool _busy = false;
  bool _justRedeemed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _r = widget.initial;
    if (_r == null) _load();
    _bill.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _bill.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final r = await _repo.findRedemption(widget.redemptionId);
      if (mounted) setState(() => _r = r);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int? get _billValue => int.tryParse(_bill.text);

  String? _billProblem(CouponRedemption r) {
    final bill = _billValue;
    if (bill == null || bill <= 0) return 'Enter the bill amount.';
    if (bill > maxRedeemBill) return 'Check the bill amount.';
    if (bill < r.minOrder) {
      return 'The bill must be at least ${Formatters.rupees(r.minOrder)} '
          'for this coupon.';
    }
    return null;
  }

  Future<void> _redeem(CouponRedemption r) async {
    final problem = _billProblem(r);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final done = await _repo.redeem(r.id, billAmount: _billValue!);
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      FocusScope.of(context).unfocus();
      setState(() {
        _r = done;
        _justRedeemed = true;
      });
    } on RedemptionException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
      // Someone else may have redeemed it meanwhile: show the real state.
      _load();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not redeem. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _r;
    final ready = r?.status == RedemptionStatus.ready;
    return SimplePage(
      title: _justRedeemed ? 'Coupon Redeemed' : 'Check Coupon',
      inDesignerShell: true,
      bottom: r == null
          ? null
          : ready
          ? PageButton(
              label: 'Redeem ${r.title}',
              icon: AppIcons.check,
              busy: _busy,
              onPressed: () => _redeem(r),
            )
          : PageButton(
              label: 'Scan Next Coupon',
              icon: AppIcons.scanLine,
              onPressed: () => context.pop(),
            ),
      children: [
        if (r == null && (_loading || !_failed))
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (r == null)
          ErrorState(message: 'Could not load this coupon.', onRetry: _load)
        else ...[
          _StatusBanner(redemption: r, justRedeemed: _justRedeemed),
          const SizedBox(height: 14),
          _CustomerCard(redemption: r),
          const SizedBox(height: 14),
          if (ready) ...[
            DesignerField(
              label: 'Bill Amount',
              hint: r.minOrder > 0
                  ? 'At least ${Formatters.rupees(r.minOrder)}'
                  : 'Total before discount',
              controller: _bill,
              style: DesignerFieldStyle.serviceForm,
              isRequired: true,
              leadingText: '₹',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(8),
              ],
              errorText: _error,
            ),
            const SizedBox(height: 14),
            if ((_billValue ?? 0) > 0) _BillReceipt(r: r, bill: _billValue!),
          ] else if (r.billAmount case final bill?)
            _BillReceipt(r: r, bill: bill, paidOn: r.usedAt),
        ],
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.redemption, required this.justRedeemed});

  final CouponRedemption redemption;
  final bool justRedeemed;

  @override
  Widget build(BuildContext context) {
    final r = redemption;
    final (bg, fg, icon, title, note) = switch (r.status) {
      RedemptionStatus.ready => (
        AppColors.successBg,
        AppColors.success,
        AppIcons.circleCheck,
        'Valid coupon',
        'Valid till ${Formatters.dateMedium(r.validUntil)}. Enter the bill '
            'to apply it.',
      ),
      RedemptionStatus.used when justRedeemed => (
        AppColors.successBg,
        AppColors.success,
        AppIcons.circleCheck,
        'Redeemed',
        'Give the customer the discount below.',
      ),
      RedemptionStatus.used => (
        AppColors.warningBg,
        AppColors.warningText,
        AppIcons.circleAlert,
        'Already redeemed',
        'Used on ${Formatters.dateMedium(r.usedAt!)} at '
            '${Formatters.time(r.usedAt!)}. Do not apply it again.',
      ),
      RedemptionStatus.expired => (
        AppColors.errorBg,
        AppColors.error,
        AppIcons.circleX,
        'Expired',
        'This coupon ended on ${Formatters.dateMedium(r.validUntil)}.',
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: fg.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(icon, size: 24, color: fg),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.body(
                      size: 15,
                      weight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    note,
                    style: AppText.body(size: 12, color: AppColors.textBody),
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

/// Who the coupon belongs to and its terms, like a slip.
class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.redemption});

  final CouponRedemption redemption;

  @override
  Widget build(BuildContext context) {
    final r = redemption;
    final rows = [
      ('Coupon code', r.code),
      ('Redemption ID', r.id),
      (
        'Minimum bill',
        r.minOrder <= 0 ? 'No minimum' : Formatters.rupees(r.minOrder),
      ),
      ('Applies to', r.applicableOn),
    ];
    return PageCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Initials(name: r.customerName, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.customerName,
                      style: AppText.body(
                        size: 15,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Unlocked on ${Formatters.dateMedium(r.unlockedAt)}',
                      style: AppText.body(
                        size: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                r.title,
                style: AppText.heading(
                  size: 22,
                  weight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 6),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppText.body(
                      size: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.right,
                      style: AppText.body(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: AppColors.textPrimary,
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

/// Bill − discount = what the customer pays, set like a till receipt.
class _BillReceipt extends StatelessWidget {
  const _BillReceipt({required this.r, required this.bill, this.paidOn});

  final CouponRedemption r;
  final num bill;
  final DateTime? paidOn;

  @override
  Widget build(BuildContext context) {
    final off = r.discountOn(bill);
    final short = bill < r.minOrder;
    Widget line(String label, String value, {bool strong = false, Color? c}) {
      final style = AppText.body(
        size: strong ? 16 : 13,
        weight: strong ? FontWeight.w700 : FontWeight.w500,
        color: c ?? AppColors.textPrimary,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            Text(value, style: style),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppIcon(
                AppIcons.receipt,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                paidOn == null
                    ? 'BILL SUMMARY'
                    : 'PAID ON ${Formatters.dateMedium(paidOn!).toUpperCase()}',
                style: AppText.body(
                  size: 10.5,
                  weight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ).copyWith(letterSpacing: 1.1),
              ),
            ],
          ),
          const SizedBox(height: 6),
          line('Bill amount', Formatters.rupees(bill)),
          line(
            'Coupon ${r.code} (${r.discountPercent}%)',
            short ? '—' : '−${Formatters.rupees(off)}',
            c: AppColors.success,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1, color: AppColors.borderStrong),
          ),
          line(
            'Customer pays',
            Formatters.rupees(short ? bill : bill - off),
            strong: true,
          ),
        ],
      ),
    );
  }
}
