import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../providers/ble_providers.dart';
import 'esp32_ble_modal.dart';

class Esp32QuickCard extends ConsumerWidget {
  const Esp32QuickCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(bleDeviceViewModelProvider);
    final isConnected = session.isConnected;
    final latestData = session.latestData;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isConnected
              ? AppColors.brandTeal.withAlpha(120)
              : AppColors.cardBorderLight,
          width: isConnected ? 1.5 : 1,
        ),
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
          onTap: () => Esp32BleModal.show(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // BLE Icon Container
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isConnected
                        ? AppColors.brandTeal.withAlpha(25)
                        : AppColors.brandSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    isConnected
                        ? Icons.bluetooth_connected_rounded
                        : Icons.bluetooth_searching_rounded,
                    color: isConnected
                        ? AppColors.brandTeal
                        : AppColors.brandMuted,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),

                // Device & Reading details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isConnected
                                  ? AppColors.suitable
                                  : AppColors.brandLightMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isConnected
                                ? (session.deviceName ?? 'ESP32 Connected')
                                : 'ESP32 Telemetry Link',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.brandDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isConnected && latestData != null
                            ? 'TDS: ${latestData.salinity?.toStringAsFixed(0) ?? "--"} ppm • pH: ${latestData.ph?.toStringAsFixed(1) ?? "--"}'
                            : (isConnected
                                ? 'Connected • Listening for sensor data'
                                : 'Connect field node via Bluetooth'),
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: isConnected && latestData != null
                              ? AppColors.brandDark
                              : AppColors.brandMuted,
                          fontWeight: isConnected && latestData != null
                              ? FontWeight.w500
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),

                // Trailing Action Pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isConnected
                        ? AppColors.brandTeal
                        : AppColors.brandSurface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    isConnected ? 'Manage' : 'Scan',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isConnected ? Colors.white : AppColors.brandDark,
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
