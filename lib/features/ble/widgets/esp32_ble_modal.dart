import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../dashboard/widgets/status_badge.dart';
import '../../samples/screens/sample_preview_screen.dart';
import '../../samples/widgets/pending_upload_indicator.dart';
import '../models/ble_connection_status.dart';
import '../models/ble_device_info.dart';
import '../providers/ble_providers.dart';
import '../viewmodels/ble_scanner_viewmodel.dart';
import 'esp32_connection_notice.dart';
import 'esp32_device_tile.dart';
import 'esp32_sensor_metric_card.dart';

class Esp32BleModal extends ConsumerStatefulWidget {
  const Esp32BleModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const Esp32BleModal(),
    );
  }

  @override
  ConsumerState<Esp32BleModal> createState() => _Esp32BleModalState();
}

class _Esp32BleModalState extends ConsumerState<Esp32BleModal> {
  String? _activeNoticeMessage;
  Timer? _noticeDismissTimer;

  void _showConnectionNotice(String message) {
    _noticeDismissTimer?.cancel();
    setState(() {
      _activeNoticeMessage = message;
    });
    // Auto-dismiss smoothly after 4.5 seconds
    _noticeDismissTimer = Timer(const Duration(milliseconds: 4500), () {
      if (mounted) {
        setState(() {
          _activeNoticeMessage = null;
        });
      }
    });
  }

  @override
  void initState() {
    super.initState();
    // Auto start scan when modal opens if not connected
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = ref.read(bleDeviceViewModelProvider);
      if (!session.isConnected && !session.isConnecting) {
        ref.read(bleScannerViewModelProvider.notifier).startScan();
      }
    });
  }

  @override
  void dispose() {
    _noticeDismissTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendCommand(String payload) async {
    if (payload.trim().isEmpty) return;

    final success = await ref
        .read(bleDeviceViewModelProvider.notifier)
        .sendDataToEsp32(payload.trim());

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Sent to ESP32: $payload'
                : 'Failed to send: check connection',
          ),
          backgroundColor: success ? AppColors.brandTeal : AppColors.unsuitable,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(bleDeviceViewModelProvider, (previous, next) {
      if (next.status == BleConnectionStatus.error &&
          next.errorMessage != null &&
          (previous?.errorMessage != next.errorMessage ||
              previous?.status != BleConnectionStatus.error)) {
        _showConnectionNotice(next.errorMessage!);
      }
    });

    final session = ref.watch(bleDeviceViewModelProvider);
    final scanner = ref.watch(bleScannerViewModelProvider);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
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
                    color: session.isConnected
                        ? AppColors.suitable.withAlpha(25)
                        : AppColors.brandSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.bluetooth_connected_rounded,
                    color: session.isConnected
                        ? AppColors.suitable
                        : AppColors.brandTeal,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ESP32 Sensor Link',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandDark,
                        ),
                      ),
                      Text(
                        session.isConnected
                            ? 'Streaming live field telemetry'
                            : 'Connect to ESP32 via BLE',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.brandMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: PendingUploadIndicator(),
                ),
                if (!session.isConnected)
                  IconButton(
                    onPressed: scanner.isScanning
                        ? () => ref
                              .read(bleScannerViewModelProvider.notifier)
                              .stopScan()
                        : () => ref
                              .read(bleScannerViewModelProvider.notifier)
                              .startScan(),
                    icon: scanner.isScanning
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.brandTeal,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            color: AppColors.brandDark,
                          ),
                    tooltip: 'Rescan',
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
            child: session.isConnected
                ? _buildConnectedView(session)
                : _buildScannerView(scanner, session),
          ),
        ],
      ),
    );
  }

  // --- CONNECTED VIEW (Telemetry + Send Data) ---
  Widget _buildConnectedView(BleSessionState session) {
    final data = session.latestData;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Connection Banner Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.brandSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.cardBorderLight),
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.suitable,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.deviceName ?? 'ESP32 Device',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                    Text(
                      session.deviceId ?? '',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.brandMuted,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.unsuitable,
                  side: const BorderSide(color: AppColors.unsuitable),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: () =>
                    ref.read(bleDeviceViewModelProvider.notifier).disconnect(),
                child: const Text('Disconnect', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Live Sensor Telemetry Header
        Text(
          'Live Sensor Telemetry',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.brandDark,
          ),
        ),
        const SizedBox(height: 10),

        if (data != null) ...[
          // Metric cards grid (TDS, pH, Temperature)
          Row(
            children: [
              Expanded(
                child: Esp32SensorMetricCard(
                  label: 'Salinity / TDS',
                  value: data.salinity != null
                      ? '${data.salinity!.toStringAsFixed(0)} ppm'
                      : '--',
                  icon: Icons.grain_rounded,
                  iconColor: const Color(0xFFD97706),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Esp32SensorMetricCard(
                  label: 'pH Level',
                  value: data.ph != null ? data.ph!.toStringAsFixed(2) : '--',
                  icon: Icons.water_drop_rounded,
                  iconColor: const Color(0xFF0284C7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Esp32SensorMetricCard(
            label: 'Temperature',
            value: data.temperature != null
                ? '${data.temperature!.toStringAsFixed(1)} °C'
                : '--',
            icon: Icons.thermostat_rounded,
            iconColor: const Color(0xFFEF4444),
          ),
          const SizedBox(height: 16),

          // Quality Classification Badge
          if (data.status != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.cardBorderLight),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Groundwater Quality Status:',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brandDark,
                    ),
                  ),
                  StatusBadge(status: data.status!),
                ],
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.brandTeal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () async {
                await ref
                    .read(bleDeviceViewModelProvider.notifier)
                    .sendDataToEsp32('{"cmd":"TAKE_SAMPLE"}');
                if (mounted) {
                  SamplePreviewScreen.show(context, sensorData: data);
                }
              },
              icon: const Icon(Icons.science_rounded, size: 20),
              label: const Text(
                'Take Sample (Preview Hardware Reading)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.brandSurface,
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: Column(
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(height: 12),
                Text(
                  'Waiting for incoming ESP32 telemetry packet...',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.brandMuted,
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 24),

        // Send Data to ESP32 Section
        Text(
          'ESP32 Commands',
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.brandDark,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Trigger an on-demand telemetry reading or test connection heartbeat.',
          style: GoogleFonts.inter(fontSize: 12, color: AppColors.brandMuted),
        ),
        const SizedBox(height: 12),

        // Quick command chips: READ and PING only
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _buildCommandChip('READ', '{"cmd":"READ"}'),
            _buildCommandChip('PING', '{"cmd":"PING"}'),
          ],
        ),

        if (session.lastSentCommand != null) ...[
          const SizedBox(height: 12),
          Text(
            'Last sent: "${session.lastSentCommand}"',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontStyle: FontStyle.italic,
              color: AppColors.brandMuted,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCommandChip(String label, String payload) {
    return ActionChip(
      backgroundColor: AppColors.brandSurface,
      side: const BorderSide(color: AppColors.cardBorderLight),
      label: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.brandTeal,
        ),
      ),
      onPressed: () => _sendCommand(payload),
    );
  }

  // --- SCANNER VIEW (Discovered Devices) ---
  Widget _buildScannerView(BleScannerState scanner, BleSessionState session) {
    if (session.isConnecting) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.brandTeal),
            const SizedBox(height: 16),
            Text(
              'Connecting to ${session.deviceName ?? "ESP32"}...',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.brandDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Discovering GATT services and sensor characteristics',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.brandMuted,
              ),
            ),
          ],
        ),
      );
    }

    final espDevices = scanner.esp32Devices;
    final otherDevices = scanner.otherDevices;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (scanner.isPermissionDenied)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.security_rounded,
                      color: AppColors.unsuitable,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Permissions Required',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.unsuitable,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  scanner.error ??
                      'Bluetooth and Location permissions are required to discover and connect to ESP32 field telemetry sensors.',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.brandDark,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                if (scanner.isPermanentlyDenied)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.unsuitable,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => ref
                        .read(bleScannerViewModelProvider.notifier)
                        .openSettings(),
                    icon: const Icon(Icons.settings_rounded, size: 16),
                    label: const Text(
                      'Open App Settings',
                      style: TextStyle(fontSize: 12),
                    ),
                  )
                else
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => ref
                        .read(bleScannerViewModelProvider.notifier)
                        .startScan(),
                    icon: const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                    ),
                    label: const Text(
                      'Grant Permissions',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
          )
        else if (scanner.error != null)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.unsuitable.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              scanner.error!,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.unsuitable,
              ),
            ),
          ),
        // Animated temporary Connection Notice card (auto-fades after a few seconds)
        Esp32ConnectionNotice(
          message: _activeNoticeMessage,
          onDismiss: () {
            _noticeDismissTimer?.cancel();
            setState(() => _activeNoticeMessage = null);
          },
        ),

        // Take sample button status (Disabled until connected over BLE)
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.brandSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardBorderLight),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.brandLightMuted.withAlpha(40),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.science_outlined,
                  color: AppColors.brandMuted,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Take Sample',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.brandDark,
                      ),
                    ),
                    Text(
                      'Disabled • Connect to ESP32 via BLE to enable sampling',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.brandMuted,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cardBorderLight,
                  foregroundColor: AppColors.brandMuted,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: null, // Disabled until connected to ESP32 over BLE
                child: const Text(
                  'Take Sample',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),

        // Scanning Status Pill
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: scanner.isScanning
                    ? AppColors.brandTeal
                    : AppColors.brandLightMuted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              scanner.isScanning
                  ? 'Scanning for nearby ESP32 Bluetooth nodes...'
                  : 'Scan complete. Select an ESP32 to connect:',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.brandMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (espDevices.isNotEmpty) ...[
          Text(
            'Recommended ESP32 Nodes (${espDevices.length})',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.brandDark,
            ),
          ),
          const SizedBox(height: 8),
          ...espDevices.map(
            (d) => Esp32DeviceTile(
              device: d,
              isRecommended: true,
              onConnect: _promptPinAndConnect,
            ),
          ),
          const SizedBox(height: 16),
        ],

        if (otherDevices.isNotEmpty) ...[
          Text(
            'Other Bluetooth Devices (${otherDevices.length})',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.brandMuted,
            ),
          ),
          const SizedBox(height: 8),
          ...otherDevices.map(
            (d) => Esp32DeviceTile(
              device: d,
              isRecommended: false,
              onConnect: _promptPinAndConnect,
            ),
          ),
        ],

        if (scanner.devices.isEmpty && !scanner.isScanning)
          Container(
            padding: const EdgeInsets.all(32),
            alignment: Alignment.center,
            child: Column(
              children: [
                const Icon(
                  Icons.bluetooth_searching_rounded,
                  size: 48,
                  color: AppColors.brandLightMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  'No ESP32 Devices Found',
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brandDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Make sure your ESP32 is powered on, running BLE firmware (not Classic Serial), and Location (GPS) is toggled ON on your phone.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.brandMuted,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandTeal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () => ref
                      .read(bleScannerViewModelProvider.notifier)
                      .startScan(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Scan Again'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _promptPinAndConnect(BleDeviceInfo device) async {
    final pinController = TextEditingController(text: '123456');
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
        contentPadding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
        actionsPadding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.brandTeal.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                color: AppColors.brandTeal,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Device PIN',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandDark,
                    ),
                  ),
                  Text(
                    device.displayName,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.brandMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.brandSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.cardBorderLight,
                    width: 1.2,
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                child: TextFormField(
                  controller: pinController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  autofocus: true,
                  obscureText: true,
                  obscuringCharacter: '●',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 10,
                    color: AppColors.brandDark,
                  ),
                  decoration: const InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                    hintText: '••••••',
                    hintStyle: TextStyle(
                      letterSpacing: 10,
                      color: AppColors.brandLightMuted,
                    ),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 6) {
                      return 'Enter 6-digit PIN';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Default factory PIN: 123456',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppColors.brandLightMuted,
                ),
              ),
            ],
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.brandMuted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandTeal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.of(dialogCtx).pop(true);
                    }
                  },
                  child: Text(
                    'Connect',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final pin = pinController.text.trim();
      final success = await ref
          .read(bleDeviceViewModelProvider.notifier)
          .connectById(device.id, pin: pin);

      if (!success && mounted) {
        final err =
            ref.read(bleDeviceViewModelProvider).errorMessage ??
            'Could not connect to ${device.displayName}. The device may be out of range or powered off.';
        _showConnectionNotice(err);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.signal_cellular_connected_no_internet_0_bar_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    err,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.unsuitable,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }
}
