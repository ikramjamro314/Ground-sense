import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';

/// Compact 4-column table: Parameter | Suitable | Marginal | Unsuitable
class ParameterThresholdsCard extends StatelessWidget {
  const ParameterThresholdsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Physicochemical Thresholds',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.brandDark,
            ),
          ),
          const SizedBox(height: 12),
          const _TableRow(
            parameter: 'Parameter',
            suitable: 'Suitable',
            marginal: 'Marginal',
            unsuitable: 'Unsuitable',
            isHeader: true,
          ),
          const Divider(height: 1, thickness: 1),
          const _TableRow(
            parameter: 'TDS (ppm)',
            suitable: '< 1000',
            marginal: '1000–1700',
            unsuitable: '> 1700',
          ),
          const Divider(height: 1, thickness: 0.5, color: Color(0xFFEEEEEE)),
          const _TableRow(
            parameter: 'pH',
            suitable: '6.5 – 8.0',
            marginal: '6.0–6.5\n8.0–8.5',
            unsuitable: '< 6.0\n> 8.5',
          ),
          const Divider(height: 1, thickness: 0.5, color: Color(0xFFEEEEEE)),
          const _TableRow(
            parameter: 'Temp (°C)',
            suitable: '15 – 35',
            marginal: '10–15\n35–40',
            unsuitable: '< 10\n> 40',
          ),
        ],
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  final String parameter;
  final String suitable;
  final String marginal;
  final String unsuitable;
  final bool isHeader;

  const _TableRow({
    required this.parameter,
    required this.suitable,
    required this.marginal,
    required this.unsuitable,
    this.isHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.inter(
      fontSize: isHeader ? 11 : 12,
      fontWeight: isHeader ? FontWeight.w700 : FontWeight.w500,
      color: isHeader ? AppColors.brandDark : AppColors.brandMuted,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text(parameter, style: style)),
          Expanded(
            flex: 2,
            child: Text(
              suitable,
              style: style.copyWith(
                color: isHeader ? AppColors.brandDark : AppColors.suitable,
                fontWeight: isHeader ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              marginal,
              style: style.copyWith(
                color: isHeader ? AppColors.brandDark : AppColors.marginal,
                fontWeight: isHeader ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              unsuitable,
              style: style.copyWith(
                color: isHeader ? AppColors.brandDark : AppColors.unsuitable,
                fontWeight: isHeader ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
