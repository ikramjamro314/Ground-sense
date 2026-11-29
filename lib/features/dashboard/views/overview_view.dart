import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/empty_state_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../data/models/location_reading.dart';
import '../../ble/providers/ble_providers.dart';
import '../../ble/widgets/esp32_ble_modal.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import '../widgets/field_weather_telemetry_card.dart';
import '../widgets/ml_quality_distribution_card.dart';
import '../widgets/ml_spatial_estimation_card.dart';
import '../widgets/ml_telemetry_trends_chart.dart';
import '../widgets/operator_sampling_card.dart';
import '../widgets/overview_map_preview_card.dart';
import '../widgets/top_home_header.dart';
import '../widgets/tubewell_field_card.dart';
import '../widgets/water_health_gauge_card.dart';

class OverviewView extends ConsumerWidget {
  final DashboardState state;
  final VoidCallback onRefresh;
  final ValueChanged<int> onNavigateToTab;
  final ValueChanged<LocationReading> onSelectLocation;
  final bool isOperator;

  const OverviewView({
    super.key,
    required this.state,
    required this.onRefresh,
    required this.onNavigateToTab,
    required this.onSelectLocation,
    this.isOperator = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBleConnected = ref.watch(isEsp32ConnectedProvider);

    return RefreshIndicator(
      color: AppColors.brandTeal,
      onRefresh: () async => onRefresh(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top App Header
            TopHomeHeader(
              onRefresh: onRefresh,
              onSearch: () => onNavigateToTab(2), // Jump to readings tab
              onProfile: () => onNavigateToTab(4), // Jump to operator profile
              onBleTap: () => Esp32BleModal.show(context),
              isOperator: isOperator,
              isBleConnected: isBleConnected,
            ),
            const SizedBox(height: 20),

            // Operator Dedicated Hardware Sampling Action Card
            if (isOperator) ...[
              OperatorSamplingCard(isBleConnected: isBleConnected),
              const SizedBox(height: 20),
            ] else ...[
              // Hero Telemetry & Water Overview Card (for Viewers)
              FieldWeatherTelemetryCard(locations: state.locations),
              const SizedBox(height: 24),
            ],

            // "Monitored Water Sites" Section Header
            SectionHeader(
              title: 'Monitored Water Sites (${state.totalCount})',
              actionLabel: 'View All',
              onAction: () => onNavigateToTab(2), // Navigate to All Locations (Readings tab)
            ),
            const SizedBox(height: 14),

            // Horizontal Tubewells Carousel or Empty Placeholder (Shows 4-5 items, then View All)
            if (state.locations.isEmpty)
              EmptyStateCard(
                icon: Icons.sensors_off_rounded,
                title: 'No Water Sites Recorded Yet',
                description: isOperator
                    ? 'Connect to your ESP32 sensor node above to record your first field sample.'
                    : 'Awaiting groundwater monitoring telemetry from field operators.',
              )
            else
              Builder(
                builder: (context) {
                  const maxCarouselCount = 5;
                  final displayLocations = state.locations.take(maxCarouselCount).toList();
                  final hasMore = state.locations.length > maxCarouselCount;
                  final itemCount = displayLocations.length + (hasMore ? 1 : 0);

                  return SizedBox(
                    height: 186,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: itemCount,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (context, index) {
                        if (index < displayLocations.length) {
                          final loc = displayLocations[index];
                          return TubewellFieldCard(
                            location: loc,
                            onTap: () => onSelectLocation(loc),
                          );
                        }
                        // "View All" end card leading to all locations screen (Tab 2)
                        return _ViewAllCard(
                          totalCount: state.locations.length,
                          onTap: () => onNavigateToTab(2),
                        );
                      },
                    ),
                  );
                },
              ),
            const SizedBox(height: 24),

            // AI Quality Classification Distribution Card
            if (state.locations.isNotEmpty) ...[
              MlQualityDistributionCard(locations: state.locations),
              const SizedBox(height: 20),

              // Interactive AI Telemetry Trends Graph (FLChart)
              MlTelemetryTrendsChart(locations: state.locations),
              const SizedBox(height: 20),

              // Directional +1 km Spatial Estimation Forecast Card
              MlSpatialEstimationCard(locations: state.locations),
              const SizedBox(height: 24),
            ],

            // Groundwater Health Index & Radial Gauge Card
            WaterHealthGaugeCard(state: state),
            const SizedBox(height: 20),

            // Map Preview Teaser Card
            OverviewMapPreviewCard(
              locations: state.locations,
              onOpenFullMap: () => onNavigateToTab(1),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewAllCard extends StatelessWidget {
  final int totalCount;
  final VoidCallback onTap;

  const _ViewAllCard({
    required this.totalCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.brandTeal.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.brandTeal,
                size: 24,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'View All',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.brandDark,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '$totalCount Locations',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.brandMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
