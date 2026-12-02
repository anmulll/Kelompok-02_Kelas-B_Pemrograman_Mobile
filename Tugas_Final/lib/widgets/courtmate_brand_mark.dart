import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Logo resmi CourtMate (ikon garis lapangan neon lime di atas permukaan solid)
/// yang dipakai konsisten di Splash, Login, Register, Header Customer, dan Header Admin.
class CourtMateBrandMark extends StatelessWidget {
  const CourtMateBrandMark({
    super.key,
    this.size = 38,
    this.borderRadius,
  });

  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? (size * 0.25).clamp(8.0, 14.0);
    final innerPadding = (size * 0.22).clamp(7.0, 14.0);

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(innerPadding),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border),
      ),
      child: CustomPaint(
        painter: _CourtMateLogoPainter(
          strokeWidth: (size * 0.042).clamp(1.5, 2.2),
        ),
      ),
    );
  }
}

class _CourtMateLogoPainter extends CustomPainter {
  const _CourtMateLogoPainter({required this.strokeWidth});

  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Outline lapangan.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1, 1.5, size.width - 2, size.height - 3),
        const Radius.circular(2.5),
      ),
      strokePaint,
    );

    // Garis tengah lapangan.
    canvas.drawLine(
      Offset(size.width / 2, 1.5),
      Offset(size.width / 2, size.height - 1.5),
      strokePaint,
    );

    // Lingkaran tengah.
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.16,
      strokePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CourtMateLogoPainter oldDelegate) =>
      oldDelegate.strokeWidth != strokeWidth;
}
