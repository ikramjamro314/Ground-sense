import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class GroundSenseLogo extends StatelessWidget {
  final double size;
  final double borderRadius;
  final Color backgroundColor;
  final Color dropColor;

  const GroundSenseLogo({
    super.key,
    this.size = 56,
    this.borderRadius = 16,
    this.backgroundColor = AppColors.brandTeal,
    this.dropColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size(size * 0.46, size * 0.56),
        painter: WaterDropPainter(color: dropColor),
      ),
    );
  }
}

class WaterDropPainter extends CustomPainter {
  final Color color;

  const WaterDropPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()..fillType = PathFillType.evenOdd;

    // Outer water droplet shape
    path.moveTo(w * 0.5, 0);
    path.cubicTo(w * 0.38, h * 0.20, w * 0.05, h * 0.48, w * 0.05, h * 0.70);
    path.cubicTo(w * 0.05, h * 0.88, w * 0.25, h, w * 0.5, h);
    path.cubicTo(w * 0.75, h, w * 0.95, h * 0.88, w * 0.95, h * 0.70);
    path.cubicTo(w * 0.95, h * 0.48, w * 0.62, h * 0.20, w * 0.5, 0);
    path.close();

    // Circular inner cutout hole
    final cutoutCenter = Offset(w * 0.5, h * 0.69);
    final cutoutRadius = w * 0.24;
    path.addOval(Rect.fromCircle(center: cutoutCenter, radius: cutoutRadius));

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant WaterDropPainter oldDelegate) =>
      oldDelegate.color != color;
}
