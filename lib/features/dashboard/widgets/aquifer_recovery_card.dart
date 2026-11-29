import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/water_decision_engine.dart';
import '../../../core/widgets/app_card.dart';

/// Clean visual Aquifer Recovery projection card with milestone indicators.
class AquiferRecoveryCard extends StatelessWidget {
  final RecoveryPrediction prediction;

  const AquiferRecoveryCard({super.key, required this.prediction});

  @override
  Widget build(BuildContext context) {
    final isRecovering = prediction.isRecovering;

    return AppCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      backgroundColor: isRecovering
          ? const Color(0xFFF0FDF4)
          : const Color(0xFFFFFBEB),
      borderColor: isRecovering
          ? const Color(0xFFBBF7D0)
          : const Color(0xFFFDE68A),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isRecovering
                      ? const Color(0xFF059669).withAlpha(25)
                      : const Color(0xFFD97706).withAlpha(25),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isRecovering
                      ? Icons.trending_down_rounded
                      : Icons.warning_amber_rounded,
                  color: isRecovering
                      ? const Color(0xFF059669)
                      : const Color(0xFFD97706),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRecovering
                          ? 'Aquifer Recovery on Track'
                          : 'Remediation Action Required',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isRecovering
                            ? const Color(0xFF065F46)
                            : const Color(0xFF92400E),
                      ),
                    ),
                    Text(
                      isRecovering
                          ? 'Salinity levels dropping consistently'
                          : 'Aquifer salinity steady or deteriorating',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: isRecovering
                            ? const Color(0xFF047857)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Two High-Impact Metrics: Estimated Days & Drop Velocity
          if (prediction.estimatedDays != null) ...[
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Estimated Time',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '${prediction.estimatedDays!.round()}',
                                style: GoogleFonts.inter(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF047857),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Days (${prediction.estimatedMonths!.toStringAsFixed(1)} mo)',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.brandDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Desalination Velocity',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                prediction.dailyDropRate!.toStringAsFixed(1),
                                style: GoogleFonts.inter(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF047857),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'ppm / day',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.brandDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Guidance Message
          Text(
            prediction.message,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.4,
              color: isRecovering
                  ? const Color(0xFF047857)
                  : const Color(0xFFB45309),
            ),
          ),
        ],
      ),
    );
  }
}
