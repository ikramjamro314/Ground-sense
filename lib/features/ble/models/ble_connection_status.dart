import 'esp32_sensor_data.dart';

enum BleConnectionStatus {
  disconnected,
  scanning,
  connecting,
  connected,
  disconnecting,
  error,
}

class BleSessionState {
  final BleConnectionStatus status;
  final String? deviceId;
  final String? deviceName;
  final int? rssi;
  final Esp32SensorData? latestData;
  final List<Esp32SensorData> history;
  final String? lastSentCommand;
  final DateTime? lastSentAt;
  final String? errorMessage;
  final bool isListening;

  const BleSessionState({
    this.status = BleConnectionStatus.disconnected,
    this.deviceId,
    this.deviceName,
    this.rssi,
    this.latestData,
    this.history = const [],
    this.lastSentCommand,
    this.lastSentAt,
    this.errorMessage,
    this.isListening = false,
  });

  bool get isConnected => status == BleConnectionStatus.connected;
  bool get isConnecting => status == BleConnectionStatus.connecting;

  BleSessionState copyWith({
    BleConnectionStatus? status,
    String? deviceId,
    String? deviceName,
    int? rssi,
    Esp32SensorData? latestData,
    List<Esp32SensorData>? history,
    String? lastSentCommand,
    DateTime? lastSentAt,
    String? errorMessage,
    bool? isListening,
  }) {
    return BleSessionState(
      status: status ?? this.status,
      deviceId: deviceId ?? this.deviceId,
      deviceName: deviceName ?? this.deviceName,
      rssi: rssi ?? this.rssi,
      latestData: latestData ?? this.latestData,
      history: history ?? this.history,
      lastSentCommand: lastSentCommand ?? this.lastSentCommand,
      lastSentAt: lastSentAt ?? this.lastSentAt,
      errorMessage: errorMessage ?? this.errorMessage,
      isListening: isListening ?? this.isListening,
    );
  }
}
