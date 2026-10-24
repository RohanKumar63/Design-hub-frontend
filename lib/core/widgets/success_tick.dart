import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Animated "done" tick, like payment / delivery apps: a green circle pops
/// in, the white tick draws itself, a ring pulses outward and a few dots
/// burst around it. Drive it with [progress] (0 → 1).
class SuccessTick extends StatelessWidget {
  const SuccessTick({super.key, required this.progress, this.size = 120});

  final Animation<double> progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Room around the circle for the ring and dots.
    return SizedBox(
      width: size * 2,
      height: size * 2,
      child: CustomPaint(painter: _TickPainter(progress, size)),
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.t, this.size) : super(repaint: t);

  final Animation<double> t;
  final double size;

  /// Part of [t] between [a] and [b], as 0 → 1, with [curve].
  double _part(double a, double b, [Curve curve = Curves.linear]) =>
      curve.transform(((t.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size box) {
    final c = box.center(Offset.zero);
    final r = size / 2;

    // 1. Ring pulsing out (behind), 0.15–0.75.
    final ring = _part(0.15, 0.75, Curves.easeOut);
    if (ring > 0 && ring < 1) {
      canvas.drawCircle(
        c,
        r * (1 + 0.75 * ring),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.primary.withValues(alpha: 0.35 * (1 - ring)),
      );
    }

    // 2. Dots bursting outward, 0.35–0.85.
    final burst = _part(0.35, 0.85, Curves.easeOut);
    if (burst > 0 && burst < 1) {
      final dot = Paint()
        ..color = AppColors.secondaryFill.withValues(alpha: 1 - burst);
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4 + math.pi / 8;
        final dist = r * (1.15 + 0.55 * burst);
        canvas.drawCircle(
          c + Offset(math.cos(angle), math.sin(angle)) * dist,
          3.5 * (1 - burst * 0.6),
          dot,
        );
      }
    }

    // 3. Circle popping in with a little overshoot, 0–0.3.
    final pop = _part(0, 0.3, Curves.easeOutBack);
    if (pop > 0) {
      canvas.drawCircle(c, r * pop, Paint()..color = AppColors.primary);
    }

    // 4. Tick drawing itself, 0.25–0.6.
    final draw = _part(0.25, 0.6, Curves.easeInOut);
    if (draw > 0) {
      final path = Path()
        ..moveTo(c.dx - r * 0.38, c.dy + r * 0.02)
        ..lineTo(c.dx - r * 0.1, c.dy + r * 0.3)
        ..lineTo(c.dx + r * 0.42, c.dy - r * 0.28);
      final metric = path.computeMetrics().first;
      canvas.drawPath(
        metric.extractPath(0, metric.length * draw),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.onPrimary,
      );
    }
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.size != size || old.t != t;
}
