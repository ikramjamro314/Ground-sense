import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../viewmodels/dashboard_viewmodel.dart';

class WaterHealthGaugeCard extends StatelessWidget {
  final DashboardState state;

  const WaterHealthGaugeCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final total = state.totalCount == 0 ? 1 : state.totalCount;
    final suitableRatio = state.suitableCount / total;
    final marginalRatio = state.marginalCount / total;
    final unsuitableRatio = state.unsuitableCount / total;
    final suitablePercent = (suitableRatio * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorderLight, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Title
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Salinity Health Index',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandDark,
                ),
              ),
              Text(
                '${state.totalCount} Sites',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Main Stat
          Text(
            '$suitablePercent% Safe',
            style: GoogleFonts.inter(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.brandDark,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 16),

          // Smooth Radial Semi-Circular Arc Gauge
          Center(
            child: SizedBox(
              width: 220,
              height: 110,
              child: CustomPaint(
                painter: _RadialArcGaugePainter(
                  suitableRatio: suitableRatio,
                  marginalRatio: marginalRatio,
                  unsuitableRatio: unsuitableRatio,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Legend Chips Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _StatusPill(
                color: AppColors.suitable,
                label: '${state.suitableCount} Suitable',
              ),
              _StatusPill(
                color: AppColors.marginal,
                label: '${state.marginalCount} Marginal',
              ),
              _StatusPill(
                color: AppColors.unsuitable,
                label: '${state.unsuitableCount} Unsuitable',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final Color color;
  final String label;

  const _StatusPill({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.brandMuted,
          ),
        ),
      ],
    );
  }
}

class _RadialArcGaugePainter extends CustomPainter {
  final double suitableRatio;
  final double marginalRatio;
  final double unsuitableRatio;

  const _RadialArcGaugePainter({
    required this.suitableRatio,
    required this.marginalRatio,
    required this.unsuitableRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2 - 14;
    const strokeWidth = 14.0;

    final backgroundPaint = Paint()
      ..color = const Color(0xFFEAF1EF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Draw background 180° arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi,
      false,
      backgroundPaint,
    );

    // Segment sweeps
    double startAngle = math.pi;

    void drawSegment(double ratio, Color color) {
      if (ratio <= 0.001) return;
      final sweepAngle = ratio * math.pi;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        paint,
      );
      startAngle += sweepAngle;
    }

    // Draw from unsuitable -> marginal -> suitable (or suitable -> marginal -> unsuitable)
    drawSegment(suitableRatio, AppColors.suitable);
    drawSegment(marginalRatio, AppColors.marginal);
    drawSegment(unsuitableRatio, AppColors.unsuitable);
  }

  @override
  bool shouldRepaint(covariant _RadialArcGaugePainter oldDelegate) =>
      oldDelegate.suitableRatio != suitableRatio ||
      oldDelegate.marginalRatio != marginalRatio ||
      oldDelegate.unsuitableRatio != unsuitableRatio;
}
