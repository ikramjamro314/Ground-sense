import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/ml/water_quality_ml_model.dart';
import '../../../data/models/location_reading.dart';

class MlSpatialEstimationCard extends StatefulWidget {
  final List<LocationReading> locations;

  const MlSpatialEstimationCard({super.key, required this.locations});

  @override
  State<MlSpatialEstimationCard> createState() => _MlSpatialEstimationCardState();
}

class _MlSpatialEstimationCardState extends State<MlSpatialEstimationCard> {
  double _selectedBearing = 90.0; // 90° East by default
  LocationReading? _selectedLocation;

  @override
  void initState() {
    super.initState();
    if (widget.locations.isNotEmpty) {
      // Prefer Jamshoro or Petaro as benchmark if present
      _selectedLocation = widget.locations.firstWhere(
        (l) => l.name.contains('Jamshoro') || l.name.contains('Petaro'),
        orElse: () => widget.locations.first,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.locations.isEmpty || _selectedLocation == null) {
      return const SizedBox.shrink();
    }

    final loc = _selectedLocation!;
    final spatialResult = WaterQualityMlModel.predictSpatialEstimate(
      startLat: loc.latitude,
      startLng: loc.longitude,
      currentTds: loc.effectiveTds,
      currentPh: loc.phValue,
      currentTemp: loc.temperature,
      bearingDeg: _selectedBearing,
      distanceKm: 1.0,
    );

    final prediction = spatialResult.prediction;
    final qualityColor = prediction.status == SalinityStatus.suitable
        ? AppColors.suitable
        : (prediction.status == SalinityStatus.marginal
            ? AppColors.marginal
            : AppColors.unsuitable);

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
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.radar_rounded,
                          size: 18,
                          color: AppColors.brandTeal,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '+1 km Aquifer Estimate',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Directional AI dispersion & water quality forecast',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.brandMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.brandSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '1 km Radius',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Location Selector Dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.brandSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorderLight),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: loc.id,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                items: widget.locations.map((item) {
                  return DropdownMenuItem<String>(
                    value: item.id,
                    child: Text(
                      '${item.name} (${item.effectiveTds.toStringAsFixed(0)} mg/L)',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.brandDark,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id != null) {
                    setState(() {
                      _selectedLocation = widget.locations.firstWhere((l) => l.id == id);
                    });
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Compass Bearing Selector Chips (Horizontal Scrollable)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildBearingChip('North (0°)', 0.0),
                const SizedBox(width: 8),
                _buildBearingChip('East (90°)', 90.0),
                const SizedBox(width: 8),
                _buildBearingChip('South (180°)', 180.0),
                const SizedBox(width: 8),
                _buildBearingChip('West (270°)', 270.0),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Estimate Output Box (Matching Colab Integration Contract)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: qualityColor.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: qualityColor.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: qualityColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Estimated: ${prediction.qualityLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: qualityColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${(prediction.confidence * 100).toStringAsFixed(1)}% Conf.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: qualityColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Metrics Grid (2 clean rows to prevent GPS coordinate collisions)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: qualityColor.withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildParamColumn(
                        'Target GPS (+1 km)',
                        '${spatialResult.targetLat.toStringAsFixed(4)}, ${spatialResult.targetLng.toStringAsFixed(4)}',
                      ),
                      _buildParamColumn(
                        'Bearing',
                        '${spatialResult.bearingDeg.toStringAsFixed(0)}° East',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildParamColumn('Est. TDS', '${spatialResult.estimatedTds.toStringAsFixed(1)} mg/L'),
                    ),
                    Expanded(
                      child: _buildParamColumn('Est. pH', spatialResult.estimatedPh.toStringAsFixed(2)),
                    ),
                    Expanded(
                      child: _buildParamColumn('Est. Temp', '${spatialResult.estimatedTemp.toStringAsFixed(1)}°C'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Class Probabilities Breakdown
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Probabilities: ',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.brandDark,
                      ),
                    ),
                    Text(
                      'Safe: ${((prediction.probabilities['Safe'] ?? 0) * 100).toStringAsFixed(1)}%',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.brandMuted,
                      ),
                    ),
                    Text(
                      '• Moderate: ${((prediction.probabilities['Moderate'] ?? 0) * 100).toStringAsFixed(1)}%',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.brandMuted,
                      ),
                    ),
                    Text(
                      '• Unsafe: ${((prediction.probabilities['Unsafe'] ?? 0) * 100).toStringAsFixed(1)}%',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.brandMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBearingChip(String label, double bearing) {
    final isSelected = _selectedBearing == bearing;
    return GestureDetector(
      onTap: () => setState(() => _selectedBearing = bearing),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.brandTeal : AppColors.brandSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.brandTeal : AppColors.cardBorderLight,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.brandDark,
          ),
        ),
      ),
    );
  }

  Widget _buildParamColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10,
            color: AppColors.brandMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.brandDark,
          ),
        ),
      ],
    );
  }
}
