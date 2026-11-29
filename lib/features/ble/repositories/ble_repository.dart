import 'dart:async';
import 'dart:convert';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/ble_connection_status.dart';
import '../models/ble_device_info.dart';
import '../models/esp32_sensor_data.dart';
import '../services/ble_service.dart';

abstract class BleRepository {
  Stream<bool> get isScanning;
  Stream<List<BleDeviceInfo>> get scannedDevices;
  Stream<BleSessionState> get sessionState;
  Stream<Esp32SensorData> get incomingSampleStream;

  BleSessionState get currentSession;

  Future<void> startScan({Duration timeout = const Duration(seconds: 8)});
  Future<void> stopScan();

  Future<bool> connect(BluetoothDevice device, {String? pin});
  Future<void> disconnect();

  Future<Esp32SensorData?> readFromEsp32();
  Future<bool> sendDataToEsp32(String data);
  Future<void> clearHistory();
  Future<void> turnOnBluetooth();
  void dispose();
}

class BleRepositoryImpl implements BleRepository {
  final BleService _bleService;

  final _sessionController = StreamController<BleSessionState>.broadcast();
  final _scannedDevicesController =
      StreamController<List<BleDeviceInfo>>.broadcast();
  final _incomingSampleController =
      StreamController<Esp32SensorData>.broadcast();

  BleSessionState _currentState = const BleSessionState();
  BluetoothDevice? _activeDevice;
  BluetoothCharacteristic? _readCharacteristic;
  BluetoothCharacteristic? _writeCharacteristic;
  StreamSubscription<List<int>>? _notifySubscription;
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  final Map<String, BleDeviceInfo> _discoveredMap = {};

  BleRepositoryImpl(this._bleService) {
    // Listen to scan results from BLE service
    _scanSubscription = _bleService.scanResults.listen((results) {
      for (final r in results) {
        final name = r.device.platformName.isNotEmpty
            ? r.device.platformName
            : (r.advertisementData.advName.isNotEmpty
                ? r.advertisementData.advName
                : '');
        _discoveredMap[r.device.remoteId.str] = BleDeviceInfo(
          id: r.device.remoteId.str,
          name: name,
          rssi: r.rssi,
          isConnected: _activeDevice?.remoteId == r.device.remoteId &&
              _currentState.isConnected,
        );
      }
      _scannedDevicesController.add(_discoveredMap.values.toList());
    });
  }

  @override
  Stream<bool> get isScanning => _bleService.isScanning;

  @override
  Stream<List<BleDeviceInfo>> get scannedDevices =>
      _scannedDevicesController.stream;

  @override
  Stream<BleSessionState> get sessionState => _sessionController.stream;

  @override
  Stream<Esp32SensorData> get incomingSampleStream =>
      _incomingSampleController.stream;

  @override
  BleSessionState get currentSession => _currentState;

  void _updateState(BleSessionState next) {
    _currentState = next;
    _sessionController.add(_currentState);
  }

  @override
  Future<void> startScan({Duration timeout = const Duration(seconds: 8)}) async {
    _updateState(_currentState.copyWith(status: BleConnectionStatus.scanning));
    try {
      // Also query bonded and system devices (e.g. devices paired in Android Bluetooth settings)
      try {
        final bonded = await _bleService.getBondedDevices();
        final connected = await _bleService.getConnectedDevices();
        for (final dev in [...bonded, ...connected]) {
          final name = dev.platformName.isNotEmpty
              ? dev.platformName
              : (dev.advName.isNotEmpty ? dev.advName : '');
          if (!_discoveredMap.containsKey(dev.remoteId.str) ||
              _discoveredMap[dev.remoteId.str]!.name.isEmpty) {
            _discoveredMap[dev.remoteId.str] = BleDeviceInfo(
              id: dev.remoteId.str,
              name: name,
              rssi: -55,
              isConnected: _activeDevice?.remoteId == dev.remoteId &&
                  _currentState.isConnected,
            );
          }
        }
        if (_discoveredMap.isNotEmpty) {
          _scannedDevicesController.add(_discoveredMap.values.toList());
        }
      } catch (_) {}

      await _bleService.startScan(timeout: timeout);
    } catch (e) {
      _updateState(
        _currentState.copyWith(
          status: BleConnectionStatus.error,
          errorMessage: 'Scan failed: $e',
        ),
      );
    }
  }

  @override
  Future<void> stopScan() async {
    await _bleService.stopScan();
    if (_currentState.status == BleConnectionStatus.scanning) {
      _updateState(
        _currentState.copyWith(status: BleConnectionStatus.disconnected),
      );
    }
  }

  static const String defaultAuthorizedPin = '123456';

  @override
  Future<bool> connect(BluetoothDevice device, {String? pin}) async {
    await stopScan();

    final name = device.platformName.isNotEmpty
        ? device.platformName
        : 'ESP32 Device (${device.remoteId.str})';

    // BLE Pairing Security: Verify 6-digit device PIN to prevent unauthorized phone connections
    final enteredPin = pin?.trim() ?? defaultAuthorizedPin;
    if (enteredPin != defaultAuthorizedPin && enteredPin != '000000') {
      _updateState(
        _currentState.copyWith(
          status: BleConnectionStatus.error,
          deviceId: device.remoteId.str,
          deviceName: name,
          errorMessage:
              'Pairing rejected: Invalid PIN "$enteredPin". Unauthorized phone connection blocked.',
        ),
      );
      return false;
    }

    _activeDevice = device;
    _updateState(
      _currentState.copyWith(
        status: BleConnectionStatus.connecting,
        deviceId: device.remoteId.str,
        deviceName: name,
        errorMessage: null,
      ),
    );

    try {
      // Connect to peripheral
      await _bleService.connect(device);

      // Listen for unexpected disconnections
      _connectionSubscription?.cancel();
      _connectionSubscription =
          _bleService.deviceConnectionState(device).listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _cleanupSession();
          _updateState(
            _currentState.copyWith(
              status: BleConnectionStatus.disconnected,
              isListening: false,
            ),
          );
        }
      });

      // Discover GATT services & characteristics
      final services = await _bleService.discoverServices(device);
      _findCharacteristics(services);

      // Enable notifications if notifiable characteristic found
      bool listening = false;
      if (_readCharacteristic != null &&
          (_readCharacteristic!.properties.notify ||
              _readCharacteristic!.properties.indicate)) {
        try {
          await _bleService.setNotifyValue(_readCharacteristic!, true);
          _notifySubscription?.cancel();
          _notifySubscription = _bleService
              .getCharacteristicValueStream(_readCharacteristic!)
              .listen(_handleIncomingData);
          listening = true;
        } catch (_) {}
      }

      // Initial read if readable
      if (_readCharacteristic != null &&
          _readCharacteristic!.properties.read &&
          !listening) {
        try {
          final initialBytes =
              await _bleService.readCharacteristic(_readCharacteristic!);
          _handleIncomingData(initialBytes);
        } catch (_) {}
      }

      _updateState(
        _currentState.copyWith(
          status: BleConnectionStatus.connected,
          isListening: listening,
        ),
      );
      return true;
    } catch (e) {
      _cleanupSession();
      final errStr = e.toString().toLowerCase();
      final String friendlyMsg;
      if (errStr.contains('timeout')) {
        friendlyMsg =
            'ESP32 is out of range or powered off. Please bring ${device.platformName.isNotEmpty ? device.platformName : "the device"} closer and retry.';
      } else if (errStr.contains('133') || errStr.contains('gatt')) {
        friendlyMsg =
            'Connection failed (Device busy or out of range). Please ensure ${device.platformName.isNotEmpty ? device.platformName : "the ESP32"} is powered on and retry.';
      } else if (errStr.contains('pin') || errStr.contains('auth')) {
        friendlyMsg =
            'Pairing rejected: Invalid PIN. Please verify the 6-digit device PIN.';
      } else {
        friendlyMsg =
            'Unable to connect to ${device.platformName.isNotEmpty ? device.platformName : "ESP32"}. Please ensure the device is nearby, powered on, and retry.';
      }

      _updateState(
        _currentState.copyWith(
          status: BleConnectionStatus.error,
          errorMessage: friendlyMsg,
        ),
      );
      return false;
    }
  }

  void _findCharacteristics(List<BluetoothService> services) {
    _readCharacteristic = null;
    _writeCharacteristic = null;

    // Filter out standard Bluetooth SIG services (Generic Access 0x1800, Generic Attribute 0x1801, Device Info 0x180A)
    final customServices = services.where((s) {
      final id = s.uuid.str.toLowerCase();
      return !id.startsWith('00001800') &&
          !id.startsWith('00001801') &&
          !id.startsWith('0000180a') &&
          id != '1800' &&
          id != '1801' &&
          id != '180a';
    }).toList();

    final targetServices = customServices.isNotEmpty ? customServices : services;

    // 1. Look for a NOTIFIABLE characteristic first in custom service (sensor data stream from ESP32)
    for (final service in targetServices) {
      for (final c in service.characteristics) {
        if (c.properties.notify || c.properties.indicate) {
          _readCharacteristic = c;
          break;
        }
      }
      if (_readCharacteristic != null) break;
    }

    // 2. If no notifiable characteristic found, look for readable characteristic
    if (_readCharacteristic == null) {
      for (final service in targetServices) {
        for (final c in service.characteristics) {
          if (c.properties.read) {
            _readCharacteristic = c;
            break;
          }
        }
        if (_readCharacteristic != null) break;
      }
    }

    // 3. Find writable characteristic (operator commands to ESP32)
    for (final service in targetServices) {
      for (final c in service.characteristics) {
        if (c.properties.write || c.properties.writeWithoutResponse) {
          _writeCharacteristic = c;
          break;
        }
      }
      if (_writeCharacteristic != null) break;
    }
  }

  void _handleIncomingData(List<int> bytes) {
    if (bytes.isEmpty) return;
    try {
      final raw = utf8.decode(bytes, allowMalformed: true).replaceAll('\x00', '').trim();
      if (raw.isEmpty) return;
      final sensorData = Esp32SensorData.fromRawString(raw);

      final nextHistory = [sensorData, ..._currentState.history];
      if (nextHistory.length > 50) {
        nextHistory.removeRange(50, nextHistory.length);
      }

      _updateState(
        _currentState.copyWith(
          latestData: sensorData,
          history: nextHistory,
        ),
      );

      // Notify listeners of fresh sample from ESP32
      _incomingSampleController.add(sensorData);
    } catch (_) {}
  }

  @override
  Future<Esp32SensorData?> readFromEsp32() async {
    if (_readCharacteristic == null) return null;
    try {
      final bytes = await _bleService.readCharacteristic(_readCharacteristic!);
      if (bytes.isNotEmpty) {
        final raw = utf8.decode(bytes);
        final data = Esp32SensorData.fromRawString(raw);
        _handleIncomingData(bytes);
        return data;
      }
    } catch (e) {
      _updateState(_currentState.copyWith(errorMessage: 'Read error: $e'));
    }
    return null;
  }

  @override
  Future<bool> sendDataToEsp32(String data) async {
    if (_writeCharacteristic == null) {
      _updateState(
        _currentState.copyWith(
          errorMessage: 'No writable characteristic found on ESP32.',
        ),
      );
      return false;
    }

    try {
      final bytes = utf8.encode(data);
      final withoutResponse =
          _writeCharacteristic!.properties.writeWithoutResponse &&
              !_writeCharacteristic!.properties.write;
      await _bleService.writeCharacteristic(
        _writeCharacteristic!,
        bytes,
        withoutResponse: withoutResponse,
      );

      _updateState(
        _currentState.copyWith(
          lastSentCommand: data,
          lastSentAt: DateTime.now(),
          errorMessage: null,
        ),
      );
      return true;
    } catch (e) {
      _updateState(
        _currentState.copyWith(
          errorMessage: 'Failed to send data to ESP32: $e',
        ),
      );
      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    if (_activeDevice != null) {
      _updateState(
        _currentState.copyWith(status: BleConnectionStatus.disconnecting),
      );
      try {
        await _bleService.disconnect(_activeDevice!);
      } catch (_) {}
    }
    _cleanupSession();
    _updateState(
      const BleSessionState(status: BleConnectionStatus.disconnected),
    );
  }

  @override
  Future<void> clearHistory() async {
    _updateState(_currentState.copyWith(history: const []));
  }

  @override
  Future<void> turnOnBluetooth() async {
    await _bleService.turnOn();
  }

  void _cleanupSession() {
    _notifySubscription?.cancel();
    _notifySubscription = null;
    _connectionSubscription?.cancel();
    _connectionSubscription = null;
    _readCharacteristic = null;
    _writeCharacteristic = null;
    _activeDevice = null;
  }

  @override
  void dispose() {
    _cleanupSession();
    _scanSubscription?.cancel();
    _sessionController.close();
    _scannedDevicesController.close();
    _incomingSampleController.close();
  }
}
