import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/salinity_thresholds.dart';
import '../../../data/models/location_reading.dart';

class TubewellFieldCard extends StatelessWidget {
  final LocationReading location;
  final VoidCallback? onTap;

  const TubewellFieldCard({
    super.key,
    required this.location,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (location.status) {
      SalinityStatus.suitable => AppColors.suitable,
      SalinityStatus.marginal => AppColors.marginal,
      SalinityStatus.unsuitable => AppColors.unsuitable,
    };

    final statusText = switch (location.status) {
      SalinityStatus.suitable => SalinityThresholds.suitableLabel,
      SalinityStatus.marginal => SalinityThresholds.marginalLabel,
      SalinityStatus.unsuitable => SalinityThresholds.unsuitableLabel,
    };

    // Clean name without prefixes
    final cleanName = location.name
        .replaceAll('Tube-Well — ', '')
        .replaceAll('Water Site — ', '')
        .replaceAll('Tube-well — ', '');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 184,
        decoration: BoxDecoration(
          color: AppColors.cardLight,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.cardBorderLight, width: 1.2),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Field / Zone Visual Preview
            Container(
              height: 104,
              width: double.infinity,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                gradient: LinearGradient(
                  colors: [
                    statusColor.withValues(alpha: 0.28),
                    statusColor.withValues(alpha: 0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  // Abstract agricultural plot grid lines
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _FieldPatternPainter(statusColor: statusColor),
                    ),
                  ),

                  // Status Badge in top-left
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x12000000),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            statusText,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Pending Sync indicator in top-right for un-synced ESP32 local queue records
                  if (location.isPendingSync)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFF59E0B).withAlpha(140),
                            width: 0.8,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0C000000),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: Color(0xFFD97706),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Pending',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF92400E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Bottom Content
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cleanName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${location.effectiveTds.toStringAsFixed(0)} ppm • pH ${location.phValue.toStringAsFixed(1)}',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.brandMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Dark circular arrow button matching reference
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: AppColors.brandDark,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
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

class _FieldPatternPainter extends CustomPainter {
  final Color statusColor;

  const _FieldPatternPainter({required this.statusColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = statusColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Draw field boundary geometry
    final path = Path();
    path.moveTo(size.width * 0.1, size.height * 0.85);
    path.lineTo(size.width * 0.45, size.height * 0.2);
    path.lineTo(size.width * 0.9, size.height * 0.4);
    path.lineTo(size.width * 0.8, size.height * 0.9);
    path.close();

    canvas.drawPath(path, paint);

    // Subtle internal grid
    canvas.drawLine(
      Offset(size.width * 0.45, size.height * 0.2),
      Offset(size.width * 0.4, size.height * 0.88),
      paint..strokeWidth = 0.8,
    );
  }

  @override
  bool shouldRepaint(covariant _FieldPatternPainter oldDelegate) =>
      oldDelegate.statusColor != statusColor;
}
