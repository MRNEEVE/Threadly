import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ThreadlyLogo extends StatelessWidget {
  const ThreadlyLogo({
    super.key,
    this.size = 36,
    this.color = AppColors.forestDark,
    this.innerColor = Colors.white,
  });

  final double size;
  final Color color;
  final Color innerColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ThreadlyLogoPainter(color: color, innerColor: innerColor),
      ),
    );
  }
}

class _ThreadlyLogoPainter extends CustomPainter {
  _ThreadlyLogoPainter({required this.color, required this.innerColor});

  final Color color;
  final Color innerColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100.0;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Hanger hook
    final hookPath = Path()
      ..moveTo(50 * s, 35 * s)
      ..cubicTo(50 * s, 25 * s, 60 * s, 25 * s, 60 * s, 15 * s)
      ..cubicTo(60 * s, 5 * s, 50 * s, 5 * s, 50 * s, 15 * s);
    canvas.drawPath(hookPath, strokePaint);

    // Left tent flap
    final leftFlap = Path()
      ..moveTo(50 * s, 35 * s)
      ..lineTo(10 * s, 85 * s)
      ..lineTo(50 * s, 85 * s)
      ..close();
    canvas.drawPath(
      leftFlap,
      Paint()..color = color.withValues(alpha: 0.9),
    );

    // Right tent flap
    final rightFlap = Path()
      ..moveTo(50 * s, 35 * s)
      ..lineTo(90 * s, 85 * s)
      ..lineTo(50 * s, 85 * s)
      ..close();
    canvas.drawPath(
      rightFlap,
      Paint()..color = color.withValues(alpha: 0.7),
    );

    // Outer hanger triangle outline
    final outline = Path()
      ..moveTo(50 * s, 35 * s)
      ..lineTo(10 * s, 85 * s)
      ..lineTo(90 * s, 85 * s)
      ..close();
    canvas.drawPath(outline, strokePaint);

    // Inner opening slit
    final slit = Path()
      ..moveTo(50 * s, 85 * s)
      ..lineTo(50 * s, 60 * s)
      ..lineTo(40 * s, 85 * s)
      ..close();
    canvas.drawPath(slit, Paint()..color = innerColor);
  }

  @override
  bool shouldRepaint(covariant _ThreadlyLogoPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.innerColor != innerColor;
}
