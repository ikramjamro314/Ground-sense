import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../providers/sample_providers.dart';
import 'sample_queue_sheet.dart';

class SampleQueueCard extends ConsumerWidget {
  const SampleQueueCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingCountAsync = ref.watch(pendingQueueCountStreamProvider);
    final pendingCount = pendingCountAsync.value ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorderLight),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => SampleQueueSheet.show(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: pendingCount > 0
                        ? AppColors.marginal.withAlpha(25)
                        : AppColors.suitable.withAlpha(25),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    pendingCount > 0
                        ? Icons.cloud_queue_rounded
                        : Icons.cloud_done_rounded,
                    color: pendingCount > 0
                        ? AppColors.marginal
                        : AppColors.suitable,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sample Upload Queue',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        pendingCount > 0
                            ? '$pendingCount record${pendingCount > 1 ? "s" : ""} waiting to upload'
                            : 'All local records synced with cloud',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: pendingCount > 0
                              ? AppColors.marginal
                              : AppColors.brandMuted,
                          fontWeight: pendingCount > 0
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.brandSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Manage',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brandDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
