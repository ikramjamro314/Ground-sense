import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';

/// Clean expandable card providing Cyclic Irrigation fallback guidance.
class CyclicIrrigationCard extends StatefulWidget {
  final String advice;

  const CyclicIrrigationCard({super.key, required this.advice});

  @override
  State<CyclicIrrigationCard> createState() => _CyclicIrrigationCardState();
}

class _CyclicIrrigationCardState extends State<CyclicIrrigationCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: 16,
      backgroundColor: const Color(0xFFF0FDF4),
      borderColor: const Color(0xFFBBF7D0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(10),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669).withAlpha(20),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sync_rounded,
                    color: Color(0xFF059669),
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No Mixing Tank? Use Cyclic Irrigation',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF065F46),
                        ),
                      ),
                      Text(
                        'Tap to view alternate watering schedule',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: const Color(0xFF047857),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: const Color(0xFF059669),
                  size: 20,
                ),
              ],
            ),
          ),
          if (_isExpanded) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: Color(0xFFBBF7D0)),
            const SizedBox(height: 12),
            _buildStageRow(
              number: '1',
              stage: 'Germination & Flowering',
              instruction: 'Use 100% fresh Canal water. Roots are sensitive.',
              badgeColor: AppColors.brandTeal,
            ),
            const SizedBox(height: 8),
            _buildStageRow(
              number: '2',
              stage: 'Mid-Vegetative Growth',
              instruction: 'Alternate with Tubewell water. Established roots tolerate salt.',
              badgeColor: const Color(0xFFD97706),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStageRow({
    required String number,
    required String stage,
    required String instruction,
    required Color badgeColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: badgeColor,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stage,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF065F46),
                ),
              ),
              Text(
                instruction,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: const Color(0xFF047857),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
