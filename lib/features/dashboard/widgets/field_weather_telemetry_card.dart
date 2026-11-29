import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/location_reading.dart';

class FieldWeatherTelemetryCard extends StatelessWidget {
  final List<LocationReading> locations;

  const FieldWeatherTelemetryCard({super.key, required this.locations});

  @override
  Widget build(BuildContext context) {
    if (locations.isEmpty) return const SizedBox.shrink();

    // Compute averages from real locations
    final avgTemp =
        locations.map((e) => e.temperature).reduce((a, b) => a + b) /
        locations.length;
    final minTemp = locations
        .map((e) => e.temperature)
        .reduce((a, b) => a < b ? a : b);
    final maxTemp = locations
        .map((e) => e.temperature)
        .reduce((a, b) => a > b ? a : b);
    final avgTds =
        locations.map((e) => e.effectiveTds).reduce((a, b) => a + b) /
        locations.length;
    final avgPh =
        locations.map((e) => e.phValue).reduce((a, b) => a + b) /
        locations.length;
    final suitableCount =
        locations.where((e) => e.status == SalinityStatus.suitable).length;
    final suitablePercent = ((suitableCount / locations.length) * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorderLight, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Location Header
          Row(
            children: [
              const Icon(
                Icons.water_drop_rounded,
                size: 15,
                color: AppColors.brandTeal,
              ),
              const SizedBox(width: 6),
              Text(
                'Current Region',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Main Temperature and Visual Icon Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${avgTemp.toStringAsFixed(0)}°C',
                      style: GoogleFonts.inter(
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'L: ${minTemp.toStringAsFixed(0)}°  H: ${maxTemp.toStringAsFixed(0)}°  •  Avg Water Temp',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.brandLightMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Sensor Data Icon
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.brandTeal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.water_drop_rounded,
                  size: 32,
                  color: AppColors.brandTeal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Divider
          Container(
            height: 1,
            color: AppColors.cardBorderLight,
            margin: const EdgeInsets.only(bottom: 16),
          ),

          // 4-item Telemetry Metrics Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _TelemetryItem(
                icon: Icons.grain_rounded,
                value: '${avgTds.round()} ppm',
                label: 'Avg TDS',
              ),
              _TelemetryItem(
                icon: Icons.opacity_rounded,
                value: '${avgPh.toStringAsFixed(1)} pH',
                label: 'Avg pH',
              ),
              _TelemetryItem(
                icon: Icons.verified_rounded,
                value: '$suitablePercent%',
                label: 'Suitable',
              ),
              _TelemetryItem(
                icon: Icons.sensors_rounded,
                value: '${locations.length} Sites',
                label: 'Sensors',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TelemetryItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _TelemetryItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          icon,
          size: 17,
          color: AppColors.brandMuted,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.brandDark,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.brandLightMuted,
          ),
        ),
      ],
    );
  }
}
