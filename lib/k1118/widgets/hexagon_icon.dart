import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Hexagon icon widget (used for settings button)
class HexagonIcon extends StatelessWidget {
  final double size;
  final Color color;

  const HexagonIcon({
    super.key,
    this.size = 24,
    this.color = Colors.black87,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.w,
      height: size.w,
      child: CustomPaint(
        painter: _HexagonPainter(color: color, size: size.w),
      ),
    );
  }
}

/// Custom hexagon painter
class _HexagonPainter extends CustomPainter {
  final Color color;
  final double size;

  _HexagonPainter({required this.color, required this.size});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final innerPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final center = Offset(this.size / 2, this.size / 2);
    final radius = this.size / 2 * 0.8;
    final innerRadius = this.size / 2 * 0.5;

    // Draw outer hexagon
    final outerPath = _createHexagonPath(center, radius);
    canvas.drawPath(outerPath, paint);

    // Draw inner hexagon
    final innerPath = _createHexagonPath(center, innerRadius);
    canvas.drawPath(innerPath, innerPaint);
  }

  /// Creates a hexagon path
  Path _createHexagonPath(Offset center, double radius) {
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (i * 60 - 30) * math.pi / 180;
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

