import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/water_decision_engine.dart';
import '../../../core/widgets/app_card.dart';

/// Clean, high-impact Blending Ratio card following human-centered interaction design.
class BlendingRatioCard extends StatelessWidget {
  final BlendingResult blending;

  const BlendingRatioCard({super.key, required this.blending});

  /// Calculates an intuitive, memorable rule-of-thumb ratio for field workers (e.g. 2:1 or 3:1)
  String _getFieldRuleOfThumb(int goodPct, int badPct) {
    if (badPct <= 0) return 'Use 100% Canal freshwater directly';
    if (goodPct <= 0) return 'Cannot achieve target TDS with current sources';
    final double ratio = goodPct / badPct;
    if (ratio >= 2.5) return 'Field Rule: ~3 parts Canal to 1 part Tubewell';
    if (ratio >= 1.5) return 'Field Rule: ~2 parts Canal to 1 part Tubewell';
    if (ratio >= 0.8) return 'Field Rule: ~1 part Canal to 1 part Tubewell (50/50)';
    return 'Field Rule: High freshwater volume required';
  }

  @override
  Widget build(BuildContext context) {
    final ruleOfThumb = _getFieldRuleOfThumb(
      blending.goodWaterPercent,
      blending.badWaterPercent,
    );

    return AppCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row with Target Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recommended Mixing Formula',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Dilute saline well to safe crop tolerance',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.brandMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Text(
                  'Target: ≤ ${blending.targetTds.toInt()} ppm',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Two Prominent Ratio Stat Cards (Canal vs Tubewell)
          Row(
            children: [
              Expanded(
                flex: blending.goodWaterPercent,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                  decoration: BoxDecoration(
                    color: AppColors.brandTeal,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandTeal.withAlpha(50),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${blending.goodWaterPercent}%',
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Canal Water',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withAlpha(220),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (blending.badWaterPercent > 0)
                Expanded(
                  flex: blending.badWaterPercent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD97706),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD97706).withAlpha(50),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${blending.badWaterPercent}%',
                          style: GoogleFonts.inter(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Tubewell',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withAlpha(220),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Visual proportional split progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Row(
              children: [
                Expanded(
                  flex: blending.goodWaterPercent,
                  child: Container(
                    height: 8,
                    color: AppColors.brandTeal,
                  ),
                ),
                const SizedBox(width: 2),
                if (blending.badWaterPercent > 0)
                  Expanded(
                    flex: blending.badWaterPercent,
                    child: Container(
                      height: 8,
                      color: const Color(0xFFD97706),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Actionable summary & easy-to-remember practical rule
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.brandSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorderLight),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 16,
                  color: AppColors.brandTeal,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ruleOfThumb,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        blending.summary,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          height: 1.35,
                          color: AppColors.brandMuted,
                        ),
                      ),
                    ],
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
