import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../models/ble_device_info.dart';

/// Reusable tile showing an ESP32 or Bluetooth device in the scanner list.
class Esp32DeviceTile extends StatelessWidget {
  final BleDeviceInfo device;
  final bool isRecommended;
  final ValueChanged<BleDeviceInfo> onConnect;

  const Esp32DeviceTile({
    super.key,
    required this.device,
    required this.isRecommended,
    required this.onConnect,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      borderColor: isRecommended
          ? AppColors.brandTeal.withAlpha(80)
          : AppColors.cardBorderLight,
      borderWidth: isRecommended ? 1.5 : 1.0,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isRecommended
                  ? AppColors.brandTeal.withAlpha(25)
                  : AppColors.brandSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.memory_rounded,
              color: isRecommended ? AppColors.brandTeal : AppColors.brandMuted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        device.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                    ),
                    if (isRecommended) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.suitable.withAlpha(30),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'ESP32',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.suitable,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${device.id} • ${device.rssi} dBm',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.brandMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandTeal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => onConnect(device),
            child: const Text('Connect', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
