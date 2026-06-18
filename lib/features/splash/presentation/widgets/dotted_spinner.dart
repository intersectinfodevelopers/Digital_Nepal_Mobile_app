import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';

/// A twelve-spoke activity indicator whose spokes fade from light grey to
/// the brand blue as they sweep around, matching the splash mock-up.
class DottedSpinner extends StatefulWidget {
  const DottedSpinner({super.key, this.size = 56});

  final double size;

  @override
  State<DottedSpinner> createState() => _DottedSpinnerState();
}

class _DottedSpinnerState extends State<DottedSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) => CustomPaint(
          painter: _SpinnerPainter(_controller.value),
        ),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  _SpinnerPainter(this.progress);

  final double progress;
  static const int _count = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double outer = size.width / 2;
    final double inner = outer * 0.55;
    const double step = 2 * math.pi / _count;

    // Which spoke is currently the "head" (full blue).
    final int head = (progress * _count).floor() % _count;

    final Paint paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.075;

    for (int i = 0; i < _count; i++) {
      // Distance behind the head, 0 = brightest.
      final int behind = (head - i) % _count;
      final double t = behind / (_count - 1);
      paint.color = Color.lerp(
        AppColors.navy,
        const Color(0xFFD9DEE8),
        t,
      )!;

      final double a = -math.pi / 2 + i * step;
      final Offset dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(center + dir * inner, center + dir * outer, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpinnerPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
