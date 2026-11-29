import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/ml/water_quality_ml_model.dart';

class MlDecisionCard extends StatelessWidget {
  final MlPredictionResult prediction;

  const MlDecisionCard({super.key, required this.prediction});

  @override
  Widget build(BuildContext context) {
    final statusColor = prediction.qualityLabel == 'Safe'
        ? AppColors.suitable
        : (prediction.qualityLabel == 'Moderate'
            ? AppColors.marginal
            : AppColors.unsuitable);

    final safePct = ((prediction.probabilities['Safe'] ?? 0) * 100).round();
    final modPct = ((prediction.probabilities['Moderate'] ?? 0) * 100).round();
    final unsafePct = ((prediction.probabilities['Unsafe'] ?? 0) * 100).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.28),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI / ML Quality Decision',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                      Text(
                        'Random Forest (98% Acc)',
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
              // Decision Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: statusColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      prediction.qualityLabel.toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${(prediction.confidence * 100).toStringAsFixed(0)}%',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Probability Meter Bar
          Text(
            'Ensemble Probability Distribution:',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.brandDark,
            ),
          ),
          const SizedBox(height: 6),

          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  if (safePct > 0)
                    Expanded(
                      flex: safePct,
                      child: Container(color: AppColors.suitable),
                    ),
                  if (modPct > 0)
                    Expanded(
                      flex: modPct,
                      child: Container(color: AppColors.marginal),
                    ),
                  if (unsafePct > 0)
                    Expanded(
                      flex: unsafePct,
                      child: Container(color: AppColors.unsuitable),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),

          // Percentage Labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildProbText('Safe: $safePct%', AppColors.suitable),
              _buildProbText('Moderate: $modPct%', AppColors.marginal),
              _buildProbText('Unsafe: $unsafePct%', AppColors.unsuitable),
            ],
          ),
          const SizedBox(height: 10),

          // Model Insight
          Text(
            prediction.insight,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              color: AppColors.brandMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProbText(String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
