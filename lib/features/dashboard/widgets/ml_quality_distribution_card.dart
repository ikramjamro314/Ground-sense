import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/location_reading.dart';

class MlQualityDistributionCard extends StatelessWidget {
  final List<LocationReading> locations;

  const MlQualityDistributionCard({super.key, required this.locations});

  @override
  Widget build(BuildContext context) {
    if (locations.isEmpty) return const SizedBox.shrink();

    final total = locations.length;
    final suitableCount = locations.where((l) => l.status == SalinityStatus.suitable).length;
    final marginalCount = locations.where((l) => l.status == SalinityStatus.marginal).length;
    final unsuitableCount = locations.where((l) => l.status == SalinityStatus.unsuitable).length;

    final safePct = (suitableCount / total * 100).round();
    final modPct = (marginalCount / total * 100).round();
    final unsafePct = (unsuitableCount / total * 100).round();

    return Container(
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
          // Header with Model Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Classification Summary',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ensemble evaluation across $total monitored sites',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.brandMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.brandTeal.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.brandTeal.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      size: 13,
                      color: AppColors.brandTeal,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '98% Acc Model',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandTeal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Horizontal Progress Distribution Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (suitableCount > 0)
                    Expanded(
                      flex: suitableCount,
                      child: Container(color: AppColors.suitable),
                    ),
                  if (marginalCount > 0)
                    Expanded(
                      flex: marginalCount,
                      child: Container(color: AppColors.marginal),
                    ),
                  if (unsuitableCount > 0)
                    Expanded(
                      flex: unsuitableCount,
                      child: Container(color: AppColors.unsuitable),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Three Category Cards
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  title: 'Safe',
                  count: suitableCount,
                  percentage: safePct,
                  color: AppColors.suitable,
                  icon: Icons.check_circle_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  title: 'Moderate',
                  count: marginalCount,
                  percentage: modPct,
                  color: AppColors.marginal,
                  icon: Icons.warning_amber_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  title: 'Unsafe',
                  count: unsuitableCount,
                  percentage: unsafePct,
                  color: AppColors.unsuitable,
                  icon: Icons.dangerous_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String title,
    required int count,
    required int percentage,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$count',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandDark,
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  '($percentage%)',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.brandMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
