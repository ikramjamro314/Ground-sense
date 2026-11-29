import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/location_reading.dart';

/// Reusable map teaser card previewing field water monitoring points.
class OverviewMapPreviewCard extends StatelessWidget {
  final List<LocationReading> locations;
  final VoidCallback onOpenFullMap;

  const OverviewMapPreviewCard({
    super.key,
    required this.locations,
    required this.onOpenFullMap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: 22,
      borderWidth: 1.2,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.dashboardFieldMapOverview,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandDark,
                ),
              ),
              Text(
                'Sindh, PK',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 230,
              child: FlutterMap(
                options: MapOptions(
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                  initialCenter: locations.isNotEmpty
                      ? LatLng(
                          locations.first.latitude,
                          locations.first.longitude,
                        )
                      : const LatLng(26.5, 68.5),
                  initialZoom: locations.isNotEmpty ? 8.5 : 7.2,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.antigravity.groundsense',
                    maxZoom: 19,
                    keepBuffer: 3,
                    panBuffer: 1,
                  ),
                  MarkerLayer(
                    markers: locations
                        .map(
                          (loc) => Marker(
                            point: LatLng(loc.latitude, loc.longitude),
                            width: 32,
                            height: 32,
                            child: _MarkerDot(status: loc.status),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onOpenFullMap,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.brandDark,
                side: const BorderSide(
                  color: AppColors.cardBorderLight,
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              icon: const Icon(
                Icons.map_outlined,
                size: 18,
                color: AppColors.brandDark,
              ),
              label: Text(
                AppStrings.dashboardViewFullMap,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarkerDot extends StatelessWidget {
  final SalinityStatus status;
  const _MarkerDot({required this.status});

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
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(115),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
      child: const Icon(Icons.water_drop, color: Colors.white, size: 16),
    );
  }
}
