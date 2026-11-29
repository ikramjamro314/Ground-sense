import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../data/repositories/sample_sync_repository.dart';
import '../models/ground_sample.dart';
import '../providers/sample_providers.dart';

class SampleQueueSheet extends ConsumerWidget {
  const SampleQueueSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SampleQueueSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final samplesAsync = ref.watch(sampleQueueStreamProvider);
    final repo = ref.watch(sampleSyncRepositoryProvider);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.brandSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.cloud_upload_outlined,
                    color: AppColors.brandTeal,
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
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                      Text(
                        'Local SQLite offline queue & cloud sync',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.brandMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sync now',
                  onPressed: () => repo.syncPendingSamples(),
                  icon: const Icon(
                    Icons.sync_rounded,
                    color: AppColors.brandTeal,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorderLight),

          // Content
          Expanded(
            child: samplesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.brandTeal),
              ),
              error: (err, _) => Center(
                child: Text('Failed to load queue: $err'),
              ),
              data: (samples) {
                if (samples.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.inbox_outlined,
                          size: 48,
                          color: AppColors.brandLightMuted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Queue is Empty',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Telemetry samples from ESP32 will appear here.',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.brandMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: samples.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = samples[index];
                    return _buildSampleTile(context, item, repo);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSampleTile(
    BuildContext context,
    GroundSample sample,
    SampleSyncRepository repo,
  ) {
    final timeStr = DateFormat('HH:mm:ss').format(sample.createdAt);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorderLight),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  sample.siteName ?? 'Sindh Site',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brandDark,
                  ),
                ),
              ),
              _buildStatusPill(sample.status),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'Device: ${sample.deviceId}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandMuted,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '•  pH: ${sample.ph.toStringAsFixed(2)}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.brandTeal,
                ),
              ),
              if (sample.temp != null) ...[
                const SizedBox(width: 8),
                Text(
                  '•  ${sample.temp!.toStringAsFixed(1)} °C',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.brandMuted,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Queued at $timeStr',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.brandLightMuted,
                ),
              ),
              Text(
                sample.sampleId,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.brandTeal,
                ),
              ),
            ],
          ),
          if (sample.status == SampleSyncStatus.failed) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.error_outline_rounded,
                      size: 14,
                      color: AppColors.unsuitable,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _formatErrorMessage(sample.errorMessage),
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF991B1B),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => repo.syncPendingSamples(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: Text(
                        'Retry',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandTeal,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatErrorMessage(String? msg) {
    if (msg == null || msg.isEmpty) {
      return 'Cloud upload rejected. Tap Retry to re-attempt sync.';
    }
    final lower = msg.toLowerCase();
    if (lower.contains('permission-denied') || lower.contains('permission_denied')) {
      return 'Firebase Permission Denied: Database rules require an authenticated operator login (auth != null) or write permissions at /samples.';
    }
    if (lower.contains('not initialized')) {
      return 'Firebase Realtime Database is not initialized on this platform.';
    }
    if (lower.contains('network') || lower.contains('timeout') || lower.contains('unavailable')) {
      return 'Connection timed out reaching Firebase Realtime Database.';
    }
    if (lower.contains('data.exists') || lower.contains('duplicate')) {
      return 'Sample ID already exists in cloud database (anti-replay collision).';
    }
    return msg.replaceAll('Exception: ', '').replaceAll('FirebaseException: ', '');
  }

  Widget _buildStatusPill(SampleSyncStatus status) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (status) {
      case SampleSyncStatus.uploaded:
        bg = AppColors.suitable.withAlpha(25);
        fg = AppColors.suitable;
        label = 'Synced to Cloud';
        icon = Icons.cloud_done_rounded;
        break;
      case SampleSyncStatus.syncing:
        bg = AppColors.brandTeal.withAlpha(25);
        fg = AppColors.brandTeal;
        label = 'Syncing...';
        icon = Icons.sync_rounded;
        break;
      case SampleSyncStatus.failed:
        bg = AppColors.unsuitable.withAlpha(25);
        fg = AppColors.unsuitable;
        label = 'Failed (Auto-retry)';
        icon = Icons.error_outline_rounded;
        break;
      case SampleSyncStatus.pending:
        bg = AppColors.marginal.withAlpha(25);
        fg = AppColors.marginal;
        label = 'Waiting to Upload';
        icon = Icons.hourglass_top_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
