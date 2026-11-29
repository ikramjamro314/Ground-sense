import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../ble/providers/ble_providers.dart';
import '../../ble/widgets/esp32_ble_modal.dart';
import '../../samples/screens/sample_preview_screen.dart';

/// Reusable operator dedicated field sampling action card.
class OperatorSamplingCard extends ConsumerWidget {
  final bool isBleConnected;

  const OperatorSamplingCard({super.key, required this.isBleConnected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(bleDeviceViewModelProvider);

    return AppCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      borderColor: isBleConnected
          ? AppColors.brandTeal.withAlpha(120)
          : AppColors.cardBorderLight,
      borderWidth: isBleConnected ? 1.5 : 1.2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isBleConnected
                      ? AppColors.brandTeal.withAlpha(25)
                      : AppColors.brandSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.science_rounded,
                  color: isBleConnected
                      ? AppColors.brandTeal
                      : AppColors.brandMuted,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Field Water Sampling',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                    Text(
                      isBleConnected
                          ? 'Connected to ${session.deviceName ?? "ESP32"}'
                          : 'ESP32 Bluetooth disconnected',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: isBleConnected
                            ? AppColors.suitable
                            : AppColors.unsuitable,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isBleConnected)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandTeal,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () => Esp32BleModal.show(context),
                  icon: const Icon(Icons.bluetooth_searching_rounded, size: 16),
                  label: const Text('Connect', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isBleConnected
                ? 'Hardware probe active. Live GPS & water readings ready.'
                : 'Connect to an ESP32 sensor node to record field samples.',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.brandMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          if (isBleConnected && session.latestData != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.brandSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorderLight),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _LiveMetricPill(
                    label: 'pH',
                    value: session.latestData!.ph != null
                        ? session.latestData!.ph!.toStringAsFixed(1)
                        : '--',
                  ),
                  _LiveMetricPill(
                    label: 'TDS',
                    value: session.latestData!.salinity != null
                        ? '${session.latestData!.salinity!.toStringAsFixed(0)} ppm'
                        : '--',
                  ),
                  _LiveMetricPill(
                    label: 'Temp',
                    value: session.latestData!.temp != null
                        ? '${session.latestData!.temp!.toStringAsFixed(0)}°C'
                        : '--',
                  ),
                ],
              ),
            ),
          ],
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: isBleConnected
                    ? AppColors.brandTeal
                    : AppColors.cardBorderLight,
                foregroundColor: isBleConnected
                    ? Colors.white
                    : AppColors.brandLightMuted,
                elevation: isBleConnected ? 2 : 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: isBleConnected
                  ? () async {
                      await ref
                          .read(bleDeviceViewModelProvider.notifier)
                          .sendDataToEsp32('{"cmd":"TAKE_SAMPLE"}');
                      final data = session.latestData;
                      if (data != null && context.mounted) {
                        SamplePreviewScreen.show(context, sensorData: data);
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Sample trigger sent to ESP32. Awaiting sensor packet...',
                            ),
                            backgroundColor: AppColors.brandTeal,
                          ),
                        );
                      }
                    }
                  : null,
              icon: Icon(
                isBleConnected
                    ? Icons.science_rounded
                    : Icons.lock_outline_rounded,
                size: 18,
              ),
              label: Text(
                isBleConnected ? 'Take Sample' : 'Connect Device to Sample',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveMetricPill extends StatelessWidget {
  final String label;
  final String value;

  const _LiveMetricPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.brandMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.brandDark,
          ),
        ),
      ],
    );
  }
}
