import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/location_reading.dart';

class StatusBadge extends StatelessWidget {
  final SalinityStatus status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      SalinityStatus.suitable => (
        AppStrings.statusSuitable,
        AppColors.suitable,
      ),
      SalinityStatus.marginal => (
        AppStrings.statusMarginal,
        AppColors.marginal,
      ),
      SalinityStatus.unsuitable => (
        AppStrings.statusUnsuitable,
        AppColors.unsuitable,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha((0.14 * 255).round()),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha((0.45 * 255).round())),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
