import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

abstract class BleService {
  Stream<bool> get isScanning;
  Stream<List<ScanResult>> get scanResults;
  Stream<BluetoothAdapterState> get adapterState;

  Future<bool> isSupported();
  Future<void> startScan({Duration timeout = const Duration(seconds: 8)});
  Future<void> stopScan();

  Future<void> connect(
    BluetoothDevice device, {
    Duration timeout = const Duration(seconds: 15),
    bool autoConnect = false,
  });

  Future<void> disconnect(BluetoothDevice device);

  Future<List<BluetoothService>> discoverServices(BluetoothDevice device);

  Future<List<int>> readCharacteristic(BluetoothCharacteristic characteristic);

  Future<void> writeCharacteristic(
    BluetoothCharacteristic characteristic,
    List<int> value, {
    bool withoutResponse = false,
  });

  Future<bool> setNotifyValue(
    BluetoothCharacteristic characteristic,
    bool notify,
  );

  Stream<List<int>> getCharacteristicValueStream(
    BluetoothCharacteristic characteristic,
  );

  Stream<BluetoothConnectionState> deviceConnectionState(
    BluetoothDevice device,
  );

  Future<List<BluetoothDevice>> getBondedDevices();
  Future<List<BluetoothDevice>> getConnectedDevices();
  Future<void> turnOn();
}

class FlutterBluePlusService implements BleService {
  @override
  Stream<bool> get isScanning => FlutterBluePlus.isScanning;

  @override
  Stream<List<ScanResult>> get scanResults => FlutterBluePlus.scanResults;

  @override
  Stream<BluetoothAdapterState> get adapterState => FlutterBluePlus.adapterState;

  @override
  Future<bool> isSupported() async {
    try {
      return await FlutterBluePlus.isSupported;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> startScan({Duration timeout = const Duration(seconds: 8)}) async {
    await FlutterBluePlus.startScan(timeout: timeout);
  }

  @override
  Future<void> stopScan() async {
    await FlutterBluePlus.stopScan();
  }

  @override
  Future<void> connect(
    BluetoothDevice device, {
    Duration timeout = const Duration(seconds: 15),
    bool autoConnect = false,
  }) async {
    await device.connect(
      license: License.nonprofit,
      timeout: timeout,
      autoConnect: autoConnect,
    );
  }

  @override
  Future<void> disconnect(BluetoothDevice device) async {
    await device.disconnect();
  }

  @override
  Future<List<BluetoothService>> discoverServices(
    BluetoothDevice device,
  ) async {
    return await device.discoverServices();
  }

  @override
  Future<List<int>> readCharacteristic(
    BluetoothCharacteristic characteristic,
  ) async {
    return await characteristic.read();
  }

  @override
  Future<void> writeCharacteristic(
    BluetoothCharacteristic characteristic,
    List<int> value, {
    bool withoutResponse = false,
  }) async {
    await characteristic.write(value, withoutResponse: withoutResponse);
  }

  @override
  Future<bool> setNotifyValue(
    BluetoothCharacteristic characteristic,
    bool notify,
  ) async {
    return await characteristic.setNotifyValue(notify);
  }

  @override
  Stream<List<int>> getCharacteristicValueStream(
    BluetoothCharacteristic characteristic,
  ) {
    return characteristic.onValueReceived;
  }

  @override
  Stream<BluetoothConnectionState> deviceConnectionState(
    BluetoothDevice device,
  ) {
    return device.connectionState;
  }

  @override
  Future<List<BluetoothDevice>> getBondedDevices() async {
    try {
      return await FlutterBluePlus.bondedDevices;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<List<BluetoothDevice>> getConnectedDevices() async {
    try {
      final list = <BluetoothDevice>[...FlutterBluePlus.connectedDevices];
      final systemDevs = await FlutterBluePlus.systemDevices([Guid('1800')]);
      for (final d in systemDevs) {
        if (!list.any((x) => x.remoteId == d.remoteId)) {
          list.add(d);
        }
      }
      return list;
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> turnOn() async {
    try {
      await FlutterBluePlus.turnOn();
    } catch (_) {}
  }
}
