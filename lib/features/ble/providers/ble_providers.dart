import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ble_connection_status.dart';
import '../models/esp32_sensor_data.dart';
import '../repositories/ble_repository.dart';
import '../services/ble_permission_service.dart';
import '../services/ble_service.dart';
import '../viewmodels/ble_device_viewmodel.dart';
import '../viewmodels/ble_scanner_viewmodel.dart';

/// Raw BLE service provider
final bleServiceProvider = Provider<BleService>((ref) {
  return FlutterBluePlusService();
});

/// BLE Permission Service Provider
final blePermissionServiceProvider = Provider<BlePermissionService>((ref) {
  return DefaultBlePermissionService();
});

/// BLE Repository provider with dependency injection
final bleRepositoryProvider = Provider<BleRepository>((ref) {
  final service = ref.watch(bleServiceProvider);
  final repo = BleRepositoryImpl(service);
  ref.onDispose(repo.dispose);
  return repo;
});

/// Scanner StateNotifier Provider
final bleScannerViewModelProvider =
    StateNotifierProvider<BleScannerViewModel, BleScannerState>((ref) {
  final repo = ref.watch(bleRepositoryProvider);
  final permissionService = ref.watch(blePermissionServiceProvider);
  return BleScannerViewModel(repo, permissionService: permissionService);
});

/// Active ESP32 session StateNotifier Provider
final bleDeviceViewModelProvider =
    StateNotifierProvider<BleDeviceViewModel, BleSessionState>((ref) {
  final repo = ref.watch(bleRepositoryProvider);
  return BleDeviceViewModel(repo);
});

/// Convenience: is ESP32 actively connected
final isEsp32ConnectedProvider = Provider<bool>((ref) {
  return ref.watch(bleDeviceViewModelProvider).isConnected;
});

/// Convenience: active connection status
final esp32ConnectionStatusProvider = Provider<BleConnectionStatus>((ref) {
  return ref.watch(bleDeviceViewModelProvider).status;
});

/// Convenience: latest live telemetry data from ESP32
final latestEsp32ReadingProvider = Provider<Esp32SensorData?>((ref) {
  return ref.watch(bleDeviceViewModelProvider).latestData;
});

/// Stream of incoming ESP32 sensor samples
final incomingEsp32SampleStreamProvider = StreamProvider<Esp32SensorData>((ref) {
  final repo = ref.watch(bleRepositoryProvider);
  return repo.incomingSampleStream;
});
