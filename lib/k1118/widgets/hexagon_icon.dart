import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 六边形图标组件（用于设置按钮）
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

/// 六边形绘制器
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

    // 绘制外六边形
    final outerPath = _createHexagonPath(center, radius);
    canvas.drawPath(outerPath, paint);

    // 绘制内六边形
    final innerPath = _createHexagonPath(center, innerRadius);
    canvas.drawPath(innerPath, innerPaint);
  }

  /// 创建六边形路径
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

