import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/location_reading.dart';

class MlTelemetryTrendsChart extends StatefulWidget {
  final List<LocationReading> locations;

  const MlTelemetryTrendsChart({super.key, required this.locations});

  @override
  State<MlTelemetryTrendsChart> createState() => _MlTelemetryTrendsChartState();
}

class _MlTelemetryTrendsChartState extends State<MlTelemetryTrendsChart> {
  bool _showTds = true; // true = TDS (mg/L), false = pH

  @override
  Widget build(BuildContext context) {
    if (widget.locations.isEmpty) {
      return const SizedBox.shrink();
    }

    final displayLocations = widget.locations.take(8).toList();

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
          // Header + Toggle Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: AppColors.brandTeal,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'AI Telemetry Trends',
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
                      'ML-monitored water quality variation across sites',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.brandMuted,
                      ),
                    ),
                  ],
                ),
              ),
              // Segmented Toggle for TDS vs pH
              Container(
                decoration: BoxDecoration(
                  color: AppColors.brandSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cardBorderLight),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildToggleBtn('TDS', _showTds, () => setState(() => _showTds = true)),
                    _buildToggleBtn('pH', !_showTds, () => setState(() => _showTds = false)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Chart
          SizedBox(
            height: 190,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: _showTds ? 500 : 1.0,
                  getDrawingHorizontalLine: (value) => const FlLine(
                    color: Color(0x0D000000),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: _showTds ? 500 : 1.0,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          _showTds ? '${value.toInt()}' : value.toStringAsFixed(1),
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AppColors.brandMuted,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < displayLocations.length) {
                          // Short label: e.g. S1, S2, S3
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'S${idx + 1}',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.brandDark,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: (displayLocations.length - 1).toDouble().clamp(0.0, 10.0),
                minY: _showTds ? 200 : 5.5,
                maxY: _showTds ? 2200 : 9.0,
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => AppColors.brandDark,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final idx = spot.x.toInt();
                        final loc = (idx >= 0 && idx < displayLocations.length)
                            ? displayLocations[idx]
                            : null;
                        final name = loc?.name ?? 'Site ${idx + 1}';
                        final valStr = _showTds
                            ? '${spot.y.toStringAsFixed(0)} mg/L'
                            : 'pH ${spot.y.toStringAsFixed(2)}';
                        final statusStr = loc?.status.name.toUpperCase() ?? '';

                        return LineTooltipItem(
                          '$name\n$valStr  •  $statusStr',
                          GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (int i = 0; i < displayLocations.length; i++)
                        FlSpot(
                          i.toDouble(),
                          _showTds
                              ? displayLocations[i].effectiveTds.clamp(200.0, 2200.0)
                              : displayLocations[i].phValue.clamp(5.5, 9.0),
                        ),
                    ],
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: _showTds ? AppColors.brandTeal : const Color(0xFF6366F1),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        final loc = (index >= 0 && index < displayLocations.length)
                            ? displayLocations[index]
                            : null;
                        final dotColor = loc?.status == SalinityStatus.suitable
                            ? AppColors.suitable
                            : (loc?.status == SalinityStatus.marginal
                                ? AppColors.marginal
                                : AppColors.unsuitable);

                        return FlDotCirclePainter(
                          radius: 4.5,
                          color: dotColor,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: (_showTds ? AppColors.brandTeal : const Color(0xFF6366F1))
                          .withValues(alpha: 0.10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Zone Legend Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildLegendPill('Safe Zone', AppColors.suitable, _showTds ? '< 500 mg/L' : '6.8 - 7.6'),
              _buildLegendPill('Moderate', AppColors.marginal, _showTds ? '500 - 1200' : '6.4 - 8.3'),
              _buildLegendPill('Unsafe', AppColors.unsuitable, _showTds ? '> 1200' : '<6.0 or >8.5'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToggleBtn(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.brandTeal : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : AppColors.brandMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildLegendPill(String title, Color color, String range) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.brandDark,
              ),
            ),
            Text(
              range,
              style: GoogleFonts.inter(fontSize: 9, color: AppColors.brandMuted),
            ),
          ],
        ),
      ],
    );
  }
}
