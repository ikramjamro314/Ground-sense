import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/blending_calculator_sheet.dart';
import '../widgets/four_tier_suitability_card.dart';
import '../widgets/irrigation_decision_card.dart';
import '../widgets/parameter_thresholds_card.dart';
import '../widgets/water_guideline_card.dart';

class CriteriaView extends StatefulWidget {
  const CriteriaView({super.key});

  @override
  State<CriteriaView> createState() => _CriteriaViewState();
}

class _CriteriaViewState extends State<CriteriaView> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Page Header
            Text(
              'Water Quality Standards',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.brandDark,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'WAPDA/PCRWR Pakistan + FAO/WHO Guidelines',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.brandMuted,
              ),
            ),
            const SizedBox(height: 16),

            // Compact Minimalist Blending Tool Launcher Banner
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              borderRadius: 18,
              gradient: const LinearGradient(
                colors: [Color(0xFF0F3E38), Color(0xFF14532D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(30),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.blender_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Blending & Recovery Tool',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Calculate Canal & Tubewell ratios',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.white.withAlpha(200),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.brandTeal,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => BlendingCalculatorSheet.show(context),
                    child: Text(
                      'Launch',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Minimalist 2-Option Pill Switcher
            Container(
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.brandSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorderLight),
              ),
              child: Row(
                children: [
                  _buildTabPill(
                    index: 0,
                    label: 'Quality Standards & Tiers',
                    icon: Icons.verified_outlined,
                  ),
                  _buildTabPill(
                    index: 1,
                    label: 'Irrigation Action Plans',
                    icon: Icons.agriculture_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Tab 1: Standards, Thresholds & Guidelines
            if (_selectedTabIndex == 0) ...[
              // 4-Tier Suitability Table (FAO Standards)
              const FourTierSuitabilityCard(),
              const SizedBox(height: 14),

              // Parameter thresholds table
              const ParameterThresholdsCard(),
              const SizedBox(height: 14),

              // Deep Dive Guidelines
              const WaterGuidelineCard(
                title: 'Suitable Water',
                color: AppColors.suitable,
                description:
                    'Safe for almost all crops, soils, and standard irrigation methods without risk of salinity accumulation.',
                recommendation:
                    'Ideal for high-value sensitive crops: vegetables, wheat, pulses, and orchards.',
              ),
              const SizedBox(height: 10),

              const WaterGuidelineCard(
                title: 'Marginal Water',
                color: AppColors.marginal,
                description:
                    'Requires careful water management, adequate drainage, and salt-tolerant or semi-tolerant crop selection.',
                recommendation:
                    'Suitable for cotton, barley, and sorghum. Periodic soil leaching is recommended.',
              ),
              const SizedBox(height: 10),

              const WaterGuidelineCard(
                title: 'Unsuitable Water',
                color: AppColors.unsuitable,
                description:
                    'Poses high risk of soil degradation and severe yield reduction unless treated or blended with canal water.',
                recommendation:
                    'Not recommended for direct irrigation without desalination or gypsum amendments.',
              ),
            ] else ...[
              // Tab 2: Multi-Source Decision Situations (Chat 1)
              const IrrigationDecisionCard(
                title: '1. Canal Water Only',
                badge: 'Canal',
                badgeColor: AppColors.brandTeal,
                action:
                    'Safe water can be applied directly. In case of heavy silt or turbidity, divert to a settling pond before irrigation.',
              ),
              const SizedBox(height: 10),

              const IrrigationDecisionCard(
                title: '2. Tubewell Water Only',
                badge: 'Tubewell',
                badgeColor: Color(0xFFD97706),
                action:
                    'If marginal (1,000–2,000 ppm), apply agricultural gypsum and cultivate salt-tolerant crops (cotton, barley, dates). If > 2,000 ppm, cease direct use.',
              ),
              const SizedBox(height: 10),

              const IrrigationDecisionCard(
                title: '3. Both Sources Available (Most Common)',
                badge: 'Blending & Cyclic',
                badgeColor: Color(0xFF059669),
                action:
                    'Calculate blending ratio to achieve ≤ 1,000 ppm target TDS. If simultaneous mixing is not possible, apply Cyclic Irrigation: fresh canal water during germination/flowering, tubewell water during mid-stages.',
              ),
              const SizedBox(height: 10),

              const IrrigationDecisionCard(
                title: '4. Both Sources Unsuitable',
                badge: 'Emergency',
                badgeColor: Color(0xFFDC2626),
                action:
                    'Stop regular irrigation. High risk of severe soil salinization. Only use the lesser saline source after rigorous soil gypsum or acid remediation.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabPill({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.brandTeal : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.brandTeal.withAlpha(40),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : AppColors.brandMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.brandMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
