import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/salinity_thresholds.dart';

class SalinityLegendCard extends StatelessWidget {
  const SalinityLegendCard({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.criteriaTitle,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            const _Row(
              color: AppColors.suitable,
              label: AppStrings.statusSuitable,
              tds: '< ${SalinityThresholds.tdsSuitableMax} ppm',
              ph: '${SalinityThresholds.phSuitableMin}–${SalinityThresholds.phSuitableMax}',
            ),
            const SizedBox(height: 8),
            const _Row(
              color: AppColors.marginal,
              label: AppStrings.statusMarginal,
              tds: '${SalinityThresholds.tdsSuitableMax}–${SalinityThresholds.tdsMarginalMax} ppm',
              ph: '${SalinityThresholds.phMarginalLow}–${SalinityThresholds.phMarginalHigh}',
            ),
            const SizedBox(height: 8),
            const _Row(
              color: AppColors.unsuitable,
              label: AppStrings.statusUnsuitable,
              tds: '> ${SalinityThresholds.tdsMarginalMax} ppm',
              ph: '< ${SalinityThresholds.phMarginalLow} or > ${SalinityThresholds.phMarginalHigh}',
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final Color color;
  final String label;
  final String tds;
  final String ph;
  const _Row({
    required this.color,
    required this.label,
    required this.tds,
    required this.ph,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surface : AppColors.brandSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.surfaceLight : AppColors.cardBorderLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'TDS: $tds  •  ${AppStrings.criteriaPhLabel}: $ph',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.25,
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
