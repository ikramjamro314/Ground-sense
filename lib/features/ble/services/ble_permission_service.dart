import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum BlePermissionResult {
  granted,
  denied,
  permanentlyDenied,
}

abstract class BlePermissionService {
  Future<BlePermissionResult> checkPermissions();
  Future<BlePermissionResult> requestPermissions();
  Future<bool> openSettings();
}

class DefaultBlePermissionService implements BlePermissionService {
  @override
  Future<BlePermissionResult> checkPermissions() async {
    if (kIsWeb) return BlePermissionResult.granted;

    if (Platform.isAndroid) {
      // Android 12+ (API 31+) uses bluetoothScan and bluetoothConnect
      final scanStatus = await Permission.bluetoothScan.status;
      final connectStatus = await Permission.bluetoothConnect.status;
      final locationStatus = await Permission.locationWhenInUse.status;

      if (scanStatus.isPermanentlyDenied ||
          connectStatus.isPermanentlyDenied ||
          locationStatus.isPermanentlyDenied) {
        return BlePermissionResult.permanentlyDenied;
      }

      if (scanStatus.isGranted &&
          connectStatus.isGranted &&
          locationStatus.isGranted) {
        return BlePermissionResult.granted;
      }

      return BlePermissionResult.denied;
    } else if (Platform.isIOS) {
      final bluetoothStatus = await Permission.bluetooth.status;
      final locationStatus = await Permission.locationWhenInUse.status;

      if (bluetoothStatus.isPermanentlyDenied ||
          locationStatus.isPermanentlyDenied) {
        return BlePermissionResult.permanentlyDenied;
      }

      if (bluetoothStatus.isGranted && locationStatus.isGranted) {
        return BlePermissionResult.granted;
      }

      return BlePermissionResult.denied;
    }

    return BlePermissionResult.granted;
  }

  @override
  Future<BlePermissionResult> requestPermissions() async {
    if (kIsWeb) return BlePermissionResult.granted;

    Map<Permission, PermissionStatus> statuses = {};

    if (Platform.isAndroid) {
      statuses = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
        Permission.locationWhenInUse,
      ].request();
    } else if (Platform.isIOS) {
      statuses = await [
        Permission.bluetooth,
        Permission.locationWhenInUse,
      ].request();
    }

    // Check if any permanently denied
    if (statuses.values.any((s) => s.isPermanentlyDenied)) {
      return BlePermissionResult.permanentlyDenied;
    }

    // Check if all granted
    final allGranted = statuses.values.every((s) => s.isGranted);
    if (allGranted) {
      return BlePermissionResult.granted;
    }

    return BlePermissionResult.denied;
  }

  @override
  Future<bool> openSettings() async {
    return await openAppSettings();
  }
}

/// Fake implementation for tests
class FakeBlePermissionService implements BlePermissionService {
  BlePermissionResult result = BlePermissionResult.granted;
  bool settingsOpened = false;
  bool requestCalled = false;

  @override
  Future<BlePermissionResult> checkPermissions() async => result;

  @override
  Future<BlePermissionResult> requestPermissions() async {
    requestCalled = true;
    return result;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened = true;
    return true;
  }
}
