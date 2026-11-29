import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/models/water_source.dart';
import '../../../core/models/water_suitability_grade.dart';
import '../../../core/utils/water_decision_engine.dart';
import '../../../core/widgets/app_card.dart';

/// Reusable Water Source Selection and Multi-Source Action Plan Card.
/// Offers both a styled Dropdown and 1-tap quick buttons, plus custom "Other" entry.
class WaterSourceSelectorCard extends StatelessWidget {
  final WaterSource selectedSource;
  final ValueChanged<WaterSource> onSourceSelected;
  final TextEditingController? customSourceController;
  final String? detectedSiteName;
  final double? detectedDistanceMeters;
  final WaterSuitabilityGrade suitabilityGrade;
  final IrrigationDecision decision;
  final VoidCallback? onTapBlendingCalculator;

  const WaterSourceSelectorCard({
    super.key,
    required this.selectedSource,
    required this.onSourceSelected,
    this.customSourceController,
    this.detectedSiteName,
    this.detectedDistanceMeters,
    required this.suitabilityGrade,
    required this.decision,
    this.onTapBlendingCalculator,
  });

  Widget _buildSourceButton({
    required String label,
    required WaterSource source,
    required IconData icon,
  }) {
    final isSelected = selectedSource == source;
    return Expanded(
      child: GestureDetector(
        onTap: () => onSourceSelected(source),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.brandTeal : AppColors.brandSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.brandTeal : AppColors.cardBorderLight,
              width: isSelected ? 1.5 : 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.brandTeal.withAlpha(45),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? Colors.white : AppColors.brandTeal,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected ? Colors.white : AppColors.brandDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Title & GPS Auto-Detection badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Water Source (Pani ka Zariya)',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandDark,
                ),
              ),
              if (detectedSiteName != null && detectedDistanceMeters != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFA7F3D0),
                    ),
                  ),
                  child: Text(
                    'GPS Detected (${detectedDistanceMeters!.round()}m)',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF047857),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Select where this sample was collected from',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: AppColors.brandMuted,
            ),
          ),
          const SizedBox(height: 10),

          // 1. Dropdown Selection Field
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.brandSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorderLight),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<WaterSource>(
                value: selectedSource,
                isExpanded: true,
                icon: const Icon(
                  Icons.arrow_drop_down_rounded,
                  color: AppColors.brandTeal,
                  size: 26,
                ),
                items: [
                  DropdownMenuItem(
                    value: WaterSource.canalOnly,
                    child: Row(
                      children: [
                        const Icon(Icons.water_rounded, size: 17, color: AppColors.brandTeal),
                        const SizedBox(width: 8),
                        Text(
                          'Canal Water (Nehri Pani)',
                          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: WaterSource.tubewellOnly,
                    child: Row(
                      children: [
                        const Icon(Icons.compress_rounded, size: 17, color: Color(0xFFD97706)),
                        const SizedBox(width: 8),
                        Text(
                          'Tubewell Water (Groundwater)',
                          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: WaterSource.both,
                    child: Row(
                      children: [
                        const Icon(Icons.merge_type_rounded, size: 17, color: Color(0xFF059669)),
                        const SizedBox(width: 8),
                        Text(
                          'Both (Canal + Tubewell Mixed)',
                          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: WaterSource.other,
                    child: Row(
                      children: [
                        const Icon(Icons.add_circle_outline_rounded, size: 17, color: Color(0xFF6366F1)),
                        const SizedBox(width: 8),
                        Text(
                          'Other Source (Rainwater, Pond, Tanker...)',
                          style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) onSourceSelected(val);
                },
              ),
            ),
          ),
          const SizedBox(height: 10),

          // 2. 1-Tap Quick Action Buttons (2x2 Grid)
          Row(
            children: [
              _buildSourceButton(
                label: 'Canal Water',
                source: WaterSource.canalOnly,
                icon: Icons.water_rounded,
              ),
              const SizedBox(width: 8),
              _buildSourceButton(
                label: 'Tubewell Water',
                source: WaterSource.tubewellOnly,
                icon: Icons.compress_rounded,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildSourceButton(
                label: 'Both Sources',
                source: WaterSource.both,
                icon: Icons.merge_type_rounded,
              ),
              const SizedBox(width: 8),
              _buildSourceButton(
                label: 'Other Source',
                source: WaterSource.other,
                icon: Icons.add_circle_outline_rounded,
              ),
            ],
          ),

          // 3. Custom Source Entry (if "Other" is chosen)
          if (selectedSource == WaterSource.other) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFDDD6FE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.edit_note_rounded, size: 16, color: Color(0xFF6D28D9)),
                      const SizedBox(width: 6),
                      Text(
                        'Specify Alternative Source',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF6D28D9),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Quick Suggestion Chips
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      '🌧️ Rainwater',
                      '🏞️ River / Stream',
                      '🚛 Water Tanker',
                      '🌊 Pond / Lake',
                    ].map((suggestion) {
                      return GestureDetector(
                        onTap: () {
                          if (customSourceController != null) {
                            // Strip emoji for clean storage
                            final clean = suggestion.replaceAll(RegExp(r'[^\w\s/]+'), '').trim();
                            customSourceController!.text = clean;
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFDDD6FE)),
                          ),
                          child: Text(
                            suggestion,
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF4C1D95),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),

                  // Custom Text Field
                  TextFormField(
                    controller: customSourceController,
                    decoration: InputDecoration(
                      hintText: 'e.g., Rainwater Harvesting, Local Pond, Tanker...',
                      hintStyle: GoogleFonts.inter(fontSize: 11.5, color: AppColors.brandLightMuted),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFFDDD6FE)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: Color(0xFF7C3AED), width: 1.5),
                      ),
                    ),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.brandDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // 4. Immediate Action Plan Preview
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: suitabilityGrade.backgroundColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: suitabilityGrade.color.withAlpha(70),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.agriculture_rounded,
                      size: 15,
                      color: suitabilityGrade.color,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${suitabilityGrade.label} • ${suitabilityGrade.percentText.replaceAll("(", "").replaceAll(")", "")} • ${decision.headline}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: suitabilityGrade.color,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  decision.actionPlan,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    height: 1.35,
                    color: AppColors.brandDark,
                  ),
                ),
                if (decision.blendingResult != null && onTapBlendingCalculator != null) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: onTapBlendingCalculator,
                    child: Text(
                      '👉 Tap here to view full Blending Ratio & Cyclic Schedule',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandTeal,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
