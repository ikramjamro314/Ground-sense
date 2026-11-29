import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_dot.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../ble/providers/ble_providers.dart';
import '../../ble/widgets/esp32_quick_card.dart';
import '../../samples/widgets/sample_queue_card.dart';

class OperatorProfileView extends ConsumerWidget {
  final VoidCallback onSyncCache;

  const OperatorProfileView({super.key, required this.onSyncCache});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authViewModelProvider);
    final user = authState.user;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Operator Account',
              style: GoogleFonts.inter(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.brandDark,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 20),

            // Profile Card
            AppCard(
              borderRadius: 24,
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.brandSurface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.brandTeal,
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'OP',
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandTeal,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Project Field Operator',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.brandDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'operator@groundsense.app',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: AppColors.brandMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const StatusDot(
                              color: AppColors.suitable,
                              size: 6,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Sindh Corridor Node • Online',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.suitable,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Field Hardware & Bluetooth Link
            const SectionHeader(title: 'Field Hardware & Bluetooth'),
            const SizedBox(height: 12),
            const Esp32QuickCard(),
            const SizedBox(height: 12),
            const SampleQueueCard(),
            const SizedBox(height: 24),

            // Settings & Tools
            const SectionHeader(title: 'System Controls'),
            const SizedBox(height: 12),

            AppCard(
              padding: EdgeInsets.zero,
              borderRadius: 20,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.sync_rounded,
                      color: AppColors.brandTeal,
                    ),
                    title: Text(
                      'Sync IoT Sensor Cache',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Refresh readings from remote telemetry gateway',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.brandLightMuted,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      onSyncCache();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Sensor cache refreshed successfully.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  const Divider(color: AppColors.cardBorderLight, height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.info_outline_rounded,
                      color: AppColors.brandDark,
                    ),
                    title: Text(
                      'GroundSense Mobile v1.0.0',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Connected to Sindh IoT Groundwater Network',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.brandLightMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Logout Action
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.unsuitable,
                  side: const BorderSide(
                    color: AppColors.unsuitable,
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                onPressed: () async {
                  try {
                    await ref
                        .read(bleDeviceViewModelProvider.notifier)
                        .disconnect();
                  } catch (_) {}
                  await ref.read(authViewModelProvider.notifier).logout();
                  if (context.mounted) {
                    context.go('/welcome');
                  }
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(
                  'Log out as operator',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
