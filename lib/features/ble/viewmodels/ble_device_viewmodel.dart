import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ble_connection_status.dart';
import '../models/esp32_sensor_data.dart';
import '../repositories/ble_repository.dart';

class BleDeviceViewModel extends StateNotifier<BleSessionState> {
  final BleRepository _repository;
  StreamSubscription<BleSessionState>? _sessionSub;

  BleDeviceViewModel(this._repository) : super(_repository.currentSession) {
    _sessionSub = _repository.sessionState.listen((session) {
      state = session;
    });
  }

  Future<bool> connect(BluetoothDevice device, {String? pin}) async {
    return await _repository.connect(device, pin: pin);
  }

  Future<bool> connectById(String deviceId, {String? pin}) async {
    final device = BluetoothDevice.fromId(deviceId);
    return await connect(device, pin: pin);
  }

  Future<void> disconnect() async {
    await _repository.disconnect();
  }

  Future<Esp32SensorData?> readSensorData() async {
    return await _repository.readFromEsp32();
  }

  Future<bool> sendDataToEsp32(String data) async {
    return await _repository.sendDataToEsp32(data);
  }

  Future<void> clearHistory() async {
    await _repository.clearHistory();
  }

  @override
  void dispose() {
    _sessionSub?.cancel();
    super.dispose();
  }
}
