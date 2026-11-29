import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ble_device_info.dart';
import '../repositories/ble_repository.dart';
import '../services/ble_permission_service.dart';

class BleScannerState {
  final bool isScanning;
  final List<BleDeviceInfo> devices;
  final String? error;
  final BlePermissionResult permissionResult;

  const BleScannerState({
    this.isScanning = false,
    this.devices = const [],
    this.error,
    this.permissionResult = BlePermissionResult.granted,
  });

  bool get isPermissionDenied =>
      permissionResult == BlePermissionResult.denied ||
      permissionResult == BlePermissionResult.permanentlyDenied;

  bool get isPermanentlyDenied =>
      permissionResult == BlePermissionResult.permanentlyDenied;

  /// ESP32 or GroundSense hardware nodes first
  List<BleDeviceInfo> get esp32Devices =>
      devices.where((d) => d.isEsp32).toList();

  List<BleDeviceInfo> get otherDevices =>
      devices.where((d) => !d.isEsp32).toList();

  BleScannerState copyWith({
    bool? isScanning,
    List<BleDeviceInfo>? devices,
    String? error,
    BlePermissionResult? permissionResult,
  }) {
    return BleScannerState(
      isScanning: isScanning ?? this.isScanning,
      devices: devices ?? this.devices,
      error: error,
      permissionResult: permissionResult ?? this.permissionResult,
    );
  }
}

class BleScannerViewModel extends StateNotifier<BleScannerState> {
  final BleRepository _repository;
  final BlePermissionService _permissionService;
  StreamSubscription<bool>? _scanStatusSub;
  StreamSubscription<List<BleDeviceInfo>>? _devicesSub;

  BleScannerViewModel(
    this._repository, {
    BlePermissionService? permissionService,
  })  : _permissionService = permissionService ?? DefaultBlePermissionService(),
        super(const BleScannerState()) {
    _scanStatusSub = _repository.isScanning.listen((scanning) {
      state = state.copyWith(isScanning: scanning);
    });

    _devicesSub = _repository.scannedDevices.listen((devices) {
      state = state.copyWith(devices: devices);
    });
  }

  Future<void> startScan({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    // 1. Request Bluetooth and Location permissions for Android 12+ and iOS
    final permissionResult = await _permissionService.requestPermissions();

    if (permissionResult == BlePermissionResult.denied) {
      state = state.copyWith(
        isScanning: false,
        permissionResult: BlePermissionResult.denied,
        error:
            'Bluetooth and Location permissions were denied. Please grant permissions to scan for ESP32 sensors.',
      );
      return;
    } else if (permissionResult == BlePermissionResult.permanentlyDenied) {
      state = state.copyWith(
        isScanning: false,
        permissionResult: BlePermissionResult.permanentlyDenied,
        error:
            'Bluetooth or Location permission is permanently denied in system settings. Please open app settings to enable them.',
      );
      return;
    }

    state = state.copyWith(
      error: null,
      permissionResult: BlePermissionResult.granted,
    );

    try {
      // Ensure Bluetooth adapter is powered on
      await _repository.turnOnBluetooth();
    } catch (_) {}

    try {
      await _repository.startScan(timeout: timeout);
    } catch (e) {
      state = state.copyWith(error: 'Failed to start scan: $e');
    }
  }

  Future<void> stopScan() async {
    await _repository.stopScan();
  }

  Future<bool> openSettings() async {
    return await _permissionService.openSettings();
  }

  Future<void> turnOnBluetooth() async {
    await _repository.turnOnBluetooth();
  }

  Future<BlePermissionResult> requestPermissions() async {
    final res = await _permissionService.requestPermissions();
    state = state.copyWith(permissionResult: res);
    return res;
  }

  @override
  void dispose() {
    _scanStatusSub?.cancel();
    _devicesSub?.cancel();
    super.dispose();
  }
}
