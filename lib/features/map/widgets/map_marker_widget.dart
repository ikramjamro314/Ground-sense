import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/location_reading.dart';

class MapMarkerWidget extends StatelessWidget {
  final SalinityStatus status;
  const MapMarkerWidget({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      SalinityStatus.suitable => AppColors.suitable,
      SalinityStatus.marginal => AppColors.marginal,
      SalinityStatus.unsuitable => AppColors.unsuitable,
    };
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withAlpha((0.4 * 255).round()),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Icon(Icons.water_drop, color: Colors.white, size: 18),
    );
  }
}
