import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_dot.dart';

/// 4-Tier Suitability Table based on FAO & WAPDA standards.
class FourTierSuitabilityCard extends StatelessWidget {
  const FourTierSuitabilityCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_rounded,
                size: 18,
                color: AppColors.brandTeal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '4-Tier Groundwater Suitability (FAO Standards)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _TierRow(
            tier: 'Excellent',
            percent: '100% Highly Suitable',
            tds: '0 – 450 ppm',
            ph: '6.5 – 7.5',
            color: Color(0xFF059669),
            crops: 'All crops, vegetables, fruits & nurseries.',
          ),
          const Divider(height: 14, thickness: 0.5, color: Color(0xFFEEEEEE)),
          const _TierRow(
            tier: 'Good',
            percent: '75%–90% Suitable',
            tds: '450 – 1000 ppm',
            ph: '6.0–6.4 / 7.6–8.4',
            color: AppColors.brandTeal,
            crops: 'Wheat, cotton, maize, sugarcane, orchards.',
          ),
          const Divider(height: 14, thickness: 0.5, color: Color(0xFFEEEEEE)),
          const _TierRow(
            tier: 'Marginal',
            percent: '40%–60% Borderline',
            tds: '1000 – 2000 ppm',
            ph: '5.5–5.9 / 8.5–8.9',
            color: Color(0xFFF59E0B),
            crops:
                'Salt-tolerant crops (cotton, barley, dates). Gypsum required.',
          ),
          const Divider(height: 14, thickness: 0.5, color: Color(0xFFEEEEEE)),
          const _TierRow(
            tier: 'Unsuitable',
            percent: '0% Hazardous',
            tds: '> 2000 ppm',
            ph: '< 5.5 / > 9.0',
            color: Color(0xFFEF4444),
            crops: 'Hazardous. Direct use burns roots and hardens soil.',
          ),
        ],
      ),
    );
  }
}

class _TierRow extends StatelessWidget {
  final String tier;
  final String percent;
  final String tds;
  final String ph;
  final String crops;
  final Color color;

  const _TierRow({
    required this.tier,
    required this.percent,
    required this.tds,
    required this.ph,
    required this.crops,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                StatusDot(color: color, size: 8),
                const SizedBox(width: 6),
                Text(
                  tier,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
            Flexible(
              child: Text(
                percent,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandDark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: Text(
                'TDS: $tds • pH: $ph',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.brandMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          crops,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: AppColors.brandLightMuted,
          ),
        ),
      ],
    );
  }
}
