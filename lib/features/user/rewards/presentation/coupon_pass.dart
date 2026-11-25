import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/redeem_qr.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/tap_target.dart';
import '../domain/wallet.dart';
import 'coin_widgets.dart';

/// An unlocked coupon drawn like a paper pass: the offer on a coloured
/// stub, a perforated tear line with side notches, then the QR the store
/// scans, the shared code and this customer's own redemption ID. Once
/// redeemed (or expired) the QR fades under a rubber stamp.
class CouponPass extends StatelessWidget {
  const CouponPass({super.key, required this.coupon});

  final Coupon coupon;

  static const _notch = 11.0;
  static const _radius = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    final (bg, fg) = couponTierColors(c.discountPercent);
    return Column(
      children: [
        _TicketPiece(
          seamAtTop: false,
          color: bg,
          child: _OfferStub(coupon: c, fg: fg),
        ),
        _TicketPiece(
          seamAtTop: true,
          color: AppColors.surface,
          child: _RedeemPart(coupon: c),
        ),
      ],
    );
  }
}

class _OfferStub extends StatelessWidget {
  const _OfferStub({required this.coupon, required this.fg});

  final Coupon coupon;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipOval(child: AppImage(c.logoUrl, width: 34, height: 34)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  c.designerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    size: 13,
                    weight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              _StateTag(state: c.state, color: fg),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${c.discountPercent}%',
                style: AppText.heading(
                  size: 46,
                  weight: FontWeight.w700,
                  color: fg,
                ).copyWith(height: 1),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'OFF',
                  style: AppText.body(
                    size: 15,
                    weight: FontWeight.w800,
                    color: fg,
                  ).copyWith(letterSpacing: 2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            c.minOrder <= 0
                ? 'No minimum order'
                : 'On a bill of ${Formatters.rupees(c.minOrder)} or more',
            style: AppText.body(size: 12, color: AppColors.textBody),
          ),
        ],
      ),
    );
  }
}

class _StateTag extends StatelessWidget {
  const _StateTag({required this.state, required this.color});

  final CouponState state;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final (label, c) = switch (state) {
      CouponState.active => ('ACTIVE', color),
      CouponState.used => ('USED', AppColors.textSecondary),
      CouponState.expired => ('EXPIRED', AppColors.error),
      CouponState.available => ('LOCKED', AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: c),
      ),
      child: Text(
        label,
        style: AppText.body(
          size: 10,
          weight: FontWeight.w700,
          color: c,
        ).copyWith(letterSpacing: 1.2),
      ),
    );
  }
}

class _RedeemPart extends StatelessWidget {
  const _RedeemPart({required this.coupon});

  final Coupon coupon;

  @override
  Widget build(BuildContext context) {
    final c = coupon;
    final token = c.qrToken;
    final live = c.state == CouponState.active;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
      child: Column(
        children: [
          if (token != null)
            Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: live ? 1 : 0.12,
                  child: Semantics(
                    label: live
                        ? 'QR code for redemption ${c.redemptionId}. Show '
                              'it at the store.'
                        : 'QR code, no longer valid',
                    child: QrImageView(
                      data: RedeemQr.encode(token),
                      size: 184,
                      padding: EdgeInsets.zero,
                      backgroundColor: AppColors.surface,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: AppColors.textPrimary,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                if (!live)
                  _Stamp(
                    text: c.state == CouponState.used ? 'REDEEMED' : 'EXPIRED',
                    date: c.state == CouponState.used ? c.usedAt : c.validUntil,
                    color: c.state == CouponState.used
                        ? AppColors.success
                        : AppColors.error,
                  ),
              ],
            ),
          if (c.redemptionId case final id?) ...[
            const SizedBox(height: 12),
            Semantics(
              label: 'Redemption ID ${id.split('').join(' ')}',
              excludeSemantics: true,
              child: Text(
                id,
                style: AppText.body(
                  size: 17,
                  weight: FontWeight.w700,
                  color: live ? AppColors.textPrimary : AppColors.textHint,
                ).copyWith(letterSpacing: 2.2),
              ),
            ),
            Text(
              'REDEMPTION ID',
              style: AppText.body(
                size: 9.5,
                weight: FontWeight.w600,
                color: AppColors.textHint,
              ).copyWith(letterSpacing: 1.4),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            live
                ? 'Show this QR at the counter'
                : c.state == CouponState.used
                ? 'This coupon has been used'
                : 'This coupon has expired',
            style: AppText.body(size: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Field(
                  label: 'COUPON CODE',
                  value: c.code ?? '',
                  trailing: live && c.code != null
                      ? _CopyButton(text: c.code!)
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Field(
                  label: 'VALID TILL',
                  value: Formatters.dateMedium(c.validUntil),
                  small: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: _Field(
              label: 'APPLIES TO',
              value: c.applicableOn,
              small: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    this.trailing,
    this.small = false,
  });

  final String label;
  final String value;
  final Widget? trailing;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.body(
            size: 10,
            weight: FontWeight.w600,
            color: AppColors.textHint,
          ).copyWith(letterSpacing: 1.1),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Flexible(
              child: Text(
                value,
                style: AppText.body(
                  size: small ? 12.5 : 15,
                  weight: small ? FontWeight.w500 : FontWeight.w700,
                  color: AppColors.textPrimary,
                ).copyWith(letterSpacing: small ? 0 : 1),
              ),
            ),
            ?trailing,
          ],
        ),
      ],
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Copy code $text',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          Clipboard.setData(ClipboardData(text: text));
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('Code copied')));
        },
        child: const MinTapArea(
          child: Padding(
            padding: EdgeInsets.only(left: 6),
            child: AppIcon(AppIcons.copy, size: 15, color: AppColors.primary),
          ),
        ),
      ),
    );
  }
}

/// Tilted ink stamp over a used or expired QR.
class _Stamp extends StatelessWidget {
  const _Stamp({required this.text, required this.color, this.date});

  final String text;
  final Color color;
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.2,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 2),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: color),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                style: AppText.body(
                  size: 20,
                  weight: FontWeight.w800,
                  color: color,
                ).copyWith(letterSpacing: 3),
              ),
              if (date case final d?)
                Text(
                  Formatters.dateMedium(d),
                  style: AppText.body(
                    size: 11,
                    weight: FontWeight.w600,
                    color: color,
                  ).copyWith(letterSpacing: 1),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Half of the pass: rounded on its outer side, with half-circle notches
/// at the tear line and a hairline outline. The lower half draws the
/// perforation.
class _TicketPiece extends StatelessWidget {
  const _TicketPiece({
    required this.seamAtTop,
    required this.color,
    required this.child,
  });

  final bool seamAtTop;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _PieceOutline(seamAtTop: seamAtTop),
      child: ClipPath(
        clipper: _PieceClipper(seamAtTop: seamAtTop),
        child: ColoredBox(
          color: color,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

Path _piecePath(Size s, {required bool seamAtTop, required bool withSeam}) {
  const n = CouponPass._notch;
  const r = CouponPass._radius;
  final w = s.width;
  final h = s.height;
  final p = Path();
  if (!seamAtTop) {
    p
      ..moveTo(0, h - n)
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, h - n)
      ..arcToPoint(
        Offset(w - n, h),
        radius: const Radius.circular(n),
        clockwise: false,
      );
    withSeam ? p.lineTo(n, h) : p.moveTo(n, h);
    p.arcToPoint(
      Offset(0, h - n),
      radius: const Radius.circular(n),
      clockwise: false,
    );
  } else {
    p
      ..moveTo(0, n)
      ..arcToPoint(
        const Offset(n, 0),
        radius: const Radius.circular(n),
        clockwise: false,
      );
    withSeam ? p.lineTo(w - n, 0) : p.moveTo(w - n, 0);
    p
      ..arcToPoint(
        Offset(w, n),
        radius: const Radius.circular(n),
        clockwise: false,
      )
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, n);
  }
  if (withSeam) p.close();
  return p;
}

class _PieceClipper extends CustomClipper<Path> {
  const _PieceClipper({required this.seamAtTop});

  final bool seamAtTop;

  @override
  Path getClip(Size size) =>
      _piecePath(size, seamAtTop: seamAtTop, withSeam: true);

  @override
  bool shouldReclip(_PieceClipper old) => old.seamAtTop != seamAtTop;
}

class _PieceOutline extends CustomPainter {
  const _PieceOutline({required this.seamAtTop});

  final bool seamAtTop;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawPath(
      _piecePath(size, seamAtTop: seamAtTop, withSeam: false),
      line,
    );
    if (!seamAtTop) return;
    // Perforation between the notches.
    final dash = Paint()
      ..color = AppColors.borderStrong
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    const n = CouponPass._notch;
    for (var x = n + 8; x < size.width - n - 8; x += 9) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), dash);
    }
  }

  @override
  bool shouldRepaint(_PieceOutline old) => old.seamAtTop != seamAtTop;
}

/// "How it works at the store" under the pass.
class RedeemSteps extends StatelessWidget {
  const RedeemSteps({super.key});

  static const _steps = [
    'Visit the store and shop as usual.',
    'Before paying, show this QR (or read out the redemption ID).',
    'Staff scan it, check the bill and apply your discount.',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, s) in _steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: AppText.body(
                      size: 11,
                      weight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      s,
                      style: AppText.body(size: 13, color: AppColors.textBody),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
