import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/salinity_thresholds.dart';
import '../../../core/utils/water_decision_engine.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_header.dart';
import 'aquifer_recovery_card.dart';
import 'blending_ratio_card.dart';
import 'cyclic_irrigation_card.dart';

class BlendingCalculatorSheet extends StatefulWidget {
  final double initialCanalTds;
  final double initialTubewellTds;
  final double initialTargetTds;

  const BlendingCalculatorSheet({
    super.key,
    this.initialCanalTds = SalinityThresholds.defaultCanalTdsBenchmark,
    this.initialTubewellTds = SalinityThresholds.defaultTubewellTdsBenchmark,
    this.initialTargetTds = SalinityThresholds.defaultTargetTds,
  });

  static Future<void> show(
    BuildContext context, {
    double initialCanalTds = SalinityThresholds.defaultCanalTdsBenchmark,
    double initialTubewellTds = SalinityThresholds.defaultTubewellTdsBenchmark,
    double initialTargetTds = SalinityThresholds.defaultTargetTds,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlendingCalculatorSheet(
        initialCanalTds: initialCanalTds,
        initialTubewellTds: initialTubewellTds,
        initialTargetTds: initialTargetTds,
      ),
    );
  }

  @override
  State<BlendingCalculatorSheet> createState() =>
      _BlendingCalculatorSheetState();
}

class _BlendingCalculatorSheetState extends State<BlendingCalculatorSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  late double _canalTds;
  late double _tubewellTds;
  late double _targetTds;

  // Recovery predictor state
  late double _currentRecoveryTds;
  late double _previousRecoveryTds;
  late int _daysElapsed;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _canalTds = widget.initialCanalTds;
    _tubewellTds = widget.initialTubewellTds;
    _targetTds = widget.initialTargetTds;

    _currentRecoveryTds = widget.initialTubewellTds;
    _previousRecoveryTds =
        (widget.initialTubewellTds + 200).clamp(100.0, 5000.0);
    _daysElapsed = 30;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.brandBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.brandSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.blender_rounded,
                    color: AppColors.brandTeal,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Water Decision & Blending',
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                      Text(
                        'Mixing ratios & aquifer recovery forecast',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.brandMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.brandMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tab Bar with clean active pills
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.brandSurface,
              borderRadius: BorderRadius.circular(22),
            ),
            child: TabBar(
              controller: _tabController,
              dividerColor: Colors.transparent,
              indicator: BoxDecoration(
                color: AppColors.brandTeal,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandTeal.withAlpha(40),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.brandMuted,
              labelStyle: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              tabs: const [
                Tab(text: 'Blending Calculator'),
                Tab(text: 'Recovery Forecaster'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.cardBorderLight,
          ),
          const SizedBox(height: 16),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildBlendingTab(),
                _buildRecoveryTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlendingTab() {
    final blending = WaterDecisionEngine.calculateBlendingRatio(
      goodTds: _canalTds,
      badTds: _tubewellTds,
      targetTds: _targetTds,
      goodSourceName: 'Canal',
      badSourceName: 'Tubewell',
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Hero Result Card: Recommended Mixing Formula
          BlendingRatioCard(blending: blending),
          const SizedBox(height: 14),

          // 2. Expandable Fallback Guideline: Cyclic Irrigation Schedule
          CyclicIrrigationCard(advice: blending.cyclicAdvice),
          const SizedBox(height: 20),

          // 3. Interactive Inputs Section Header
          const SectionHeader(
            title: 'Adjust Field Parameters',
            subtitle: 'Slide to match your canal & tubewell water salinity',
          ),
          const SizedBox(height: 12),

          // 1. Canal Water TDS Slider
          _buildTdsSlider(
            title: 'Freshwater Canal Supply',
            subtitle: 'Meetha Pani (typically 200–450 ppm)',
            value: _canalTds,
            min: 50,
            max: 1200,
            color: AppColors.brandTeal,
            onChanged: (v) => setState(() => _canalTds = v),
          ),
          const SizedBox(height: 12),

          // 2. Tubewell Water TDS Slider
          _buildTdsSlider(
            title: 'Saline Groundwater Well',
            subtitle: 'Khara Pani (typically 1,500–4,000 ppm)',
            value: _tubewellTds,
            min: 500,
            max: 4500,
            color: const Color(0xFFD97706),
            onChanged: (v) => setState(() => _tubewellTds = v),
          ),
          const SizedBox(height: 12),

          // 3. Target TDS Slider
          _buildTdsSlider(
            title: 'Target Suitable Salinity',
            subtitle: 'Recommended crop safety threshold',
            value: _targetTds,
            min: 450,
            max: 1500,
            color: const Color(0xFF059669),
            onChanged: (v) => setState(() => _targetTds = v),
          ),
        ],
      ),
    );
  }

  Widget _buildRecoveryTab() {
    final prediction = WaterDecisionEngine.predictRecoveryTime(
      currentTds: _currentRecoveryTds,
      previousTds: _previousRecoveryTds,
      daysPassed: _daysElapsed,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Projected Outcome & Velocity Card
          AquiferRecoveryCard(prediction: prediction),
          const SizedBox(height: 20),

          // 2. Interactive Historical Trend Adjuster
          const SectionHeader(
            title: 'Simulate Aquifer Trend',
            subtitle: 'Adjust past and current readings to forecast recovery',
          ),
          const SizedBox(height: 12),

          _buildTdsSlider(
            title: 'Current TDS Reading',
            subtitle: 'Most recent field sample',
            value: _currentRecoveryTds,
            min: 500,
            max: 4000,
            color: const Color(0xFFEF4444),
            onChanged: (v) => setState(() => _currentRecoveryTds = v),
          ),
          const SizedBox(height: 12),

          _buildTdsSlider(
            title: 'Previous Recorded TDS',
            subtitle: 'Baseline reading before treatment',
            value: _previousRecoveryTds,
            min: 500,
            max: 4500,
            color: const Color(0xFFF59E0B),
            onChanged: (v) => setState(() => _previousRecoveryTds = v),
          ),
          const SizedBox(height: 12),

          _buildTdsSlider(
            title: 'Time Between Samples',
            subtitle: 'Days elapsed between readings',
            value: _daysElapsed.toDouble(),
            min: 5,
            max: 365,
            unit: 'days',
            color: AppColors.brandTeal,
            onChanged: (v) => setState(() => _daysElapsed = v.round()),
          ),
          const SizedBox(height: 22),

          // 3. Remediation Methods & Realistic Timelines Reference
          const SectionHeader(
            title: 'Remediation Methods & Timelines',
            subtitle: 'Proven agricultural desalination interventions',
          ),
          const SizedBox(height: 10),

          const _MethodBenchmarkRow(
            method: 'Canal Water Blending',
            duration: 'Instant (Minutes)',
            mechanism: 'Immediate dilution of high salinity tubewell water.',
            color: AppColors.brandTeal,
          ),
          const SizedBox(height: 8),
          const _MethodBenchmarkRow(
            method: 'RO Desalination Unit',
            duration: 'Continuous',
            mechanism: 'Membrane filtration directly removes dissolved salts.',
            color: Color(0xFF0284C7),
          ),
          const SizedBox(height: 8),
          const _MethodBenchmarkRow(
            method: 'Gypsum / Acid Soil Treatment',
            duration: '1 to 3 Months',
            mechanism: 'Displaces sodium and restores soil permeability.',
            color: Color(0xFFD97706),
          ),
          const SizedBox(height: 8),
          const _MethodBenchmarkRow(
            method: 'Rainwater Aquifer Recharge',
            duration: '6 Mo – 3 Yrs',
            mechanism: 'Recharge wells divert monsoon rainfall into aquifer.',
            color: Color(0xFF059669),
          ),
        ],
      ),
    );
  }

  /// Modern, overflow-safe slider widget with title, subtitle, and badge.
  Widget _buildTdsSlider({
    required String title,
    String? subtitle,
    required double value,
    required double min,
    required double max,
    required Color color,
    required ValueChanged<double> onChanged,
    String unit = 'ppm',
  }) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: AppColors.brandMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: color.withAlpha(20),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withAlpha(60)),
                ),
                child: Text(
                  '${value.toInt()} $unit',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              thumbColor: color,
              overlayColor: color.withAlpha(30),
              inactiveTrackColor: AppColors.cardBorderLight,
              trackHeight: 3.5,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 7,
              ),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${min.toInt()} $unit',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: AppColors.brandLightMuted,
                  ),
                ),
                Text(
                  '${max.toInt()} $unit',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: AppColors.brandLightMuted,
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

class _MethodBenchmarkRow extends StatelessWidget {
  final String method;
  final String duration;
  final String mechanism;
  final Color color;

  const _MethodBenchmarkRow({
    required this.method,
    required this.duration,
    required this.mechanism,
    this.color = AppColors.brandTeal,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderRadius: 12,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 3),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        method,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withAlpha(20),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        duration,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  mechanism,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.brandMuted,
                    height: 1.3,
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
