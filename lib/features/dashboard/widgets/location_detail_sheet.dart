import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/water_suitability_grade.dart';
import '../../../core/utils/extensions.dart';
import '../../../data/models/location_reading.dart';
import 'blending_calculator_sheet.dart';
import 'status_badge.dart';

class LocationDetailSheet extends StatelessWidget {
  final LocationReading location;
  final VoidCallback? onViewOnMap;

  const LocationDetailSheet({
    super.key,
    required this.location,
    this.onViewOnMap,
  });

  static Future<void> show(
    BuildContext context, {
    required LocationReading location,
    VoidCallback? onViewOnMap,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) =>
          LocationDetailSheet(location: location, onViewOnMap: onViewOnMap),
    );
  }

  @override
  Widget build(BuildContext context) {
    final grade = location.suitabilityGrade;
    final decision = location.irrigationDecision;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.brandBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Site title and status badges
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    location.name,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (location.isPendingSync) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFFF59E0B).withAlpha(140),
                            width: 0.8,
                          ),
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
                    ],
                    StatusBadge(status: location.status),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Metadata Chips: Source & 4-Tier Grade
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                // Water Source Tag
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brandSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.brandBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.water_drop_outlined,
                        size: 13,
                        color: AppColors.brandTeal,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Source: ${location.waterSource.displayName}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brandDark,
                        ),
                      ),
                    ],
                  ),
                ),

                // 4-Tier FAO Suitability Grade Tag
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: grade.backgroundColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: grade.color.withAlpha(80)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_outlined,
                        size: 13,
                        color: grade.color,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${grade.label} • ${grade.percentText.replaceAll("(", "").replaceAll(")", "")}',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: grade.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 3 Core Stats Card (TDS, pH, Temperature)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.brandSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.brandBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _SheetStat(
                    label: 'TDS Salinity',
                    value: '${location.effectiveTds.toStringAsFixed(0)} ppm',
                  ),
                  _SheetStat(
                    label: 'pH Level',
                    value: location.phValue.toStringAsFixed(1),
                  ),
                  _SheetStat(
                    label: 'Water Temp',
                    value: '${location.temperature.toStringAsFixed(1)}°C',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Action Plan & Blending Recommendation Card (Chat 1 & 2)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.agriculture_rounded,
                        size: 18,
                        color: AppColors.brandTeal,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          decision.headline,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    decision.actionPlan,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.brandMuted,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Highlighted & Intuitive Crop Recommendation Callout
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: grade.color.withAlpha(16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: grade.color.withAlpha(60),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.eco_rounded,
                              size: 16,
                              color: grade.color,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Agronomic Crop Advice',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: grade.color,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: grade.color.withAlpha(28),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _getCropBadgeLabel(grade.tier),
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: grade.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          grade.advice,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            height: 1.45,
                            color: AppColors.brandDark,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Suitable: ',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.brandDark.withAlpha(180),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                _getCropSummary(grade.tier),
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: grade.color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Open Blending Calculator Button
                  SizedBox(
                    width: double.infinity,
                    height: 38,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.brandTeal,
                        side: const BorderSide(color: AppColors.brandTeal),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        BlendingCalculatorSheet.show(
                          context,
                          initialTubewellTds: location.effectiveTds,
                        );
                      },
                      icon: const Icon(Icons.blender_rounded, size: 16),
                      label: Text(
                        'Open Water Blending Calculator',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            Text(
              'Coordinates: ${location.latitude.toStringAsFixed(4)}° N, ${location.longitude.toStringAsFixed(4)}° E',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.brandLightMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tested at: ${location.testedAt.formatShort()}',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.brandLightMuted,
              ),
            ),
            if (onViewOnMap != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandTeal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(23),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    onViewOnMap!();
                  },
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('View on Interactive Map'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _getCropBadgeLabel(SuitabilityTier tier) {
    switch (tier) {
      case SuitabilityTier.excellent:
        return 'All Crops';
      case SuitabilityTier.good:
        return 'Standard Crops';
      case SuitabilityTier.marginal:
        return 'Salt-Tolerant Only';
      case SuitabilityTier.unsuitable:
        return 'High Risk';
    }
  }

  static String _getCropSummary(SuitabilityTier tier) {
    switch (tier) {
      case SuitabilityTier.excellent:
        return 'All Crops • Vegetables • Pulses • Nurseries';
      case SuitabilityTier.good:
        return 'Wheat • Cotton • Maize • Sugarcane • Common Orchards';
      case SuitabilityTier.marginal:
        return 'Cotton • Barley • Dates • Mustard (Requires Gypsum)';
      case SuitabilityTier.unsuitable:
        return 'Hazardous for direct irrigation. Burns roots & causes salinity.';
    }
  }
}

class _SheetStat extends StatelessWidget {
  final String label;
  final String value;

  const _SheetStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.brandMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.brandDark,
          ),
        ),
      ],
    );
  }
}
