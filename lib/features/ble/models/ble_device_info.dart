class BleDeviceInfo {
  final String id;
  final String name;
  final int rssi;
  final bool isConnected;

  const BleDeviceInfo({
    required this.id,
    required this.name,
    required this.rssi,
    this.isConnected = false,
  });

  /// True if device advertises as an ESP32 or GroundSense hardware node
  bool get isEsp32 {
    final lower = name.toLowerCase();
    return lower.contains('esp') ||
        lower.contains('ground') ||
        lower.contains('sensor') ||
        lower.contains('node') ||
        lower.contains('salinity');
  }

  String get displayName => name.isNotEmpty ? name : 'Unknown Peripheral ($id)';

  BleDeviceInfo copyWith({
    String? id,
    String? name,
    int? rssi,
    bool? isConnected,
  }) {
    return BleDeviceInfo(
      id: id ?? this.id,
      name: name ?? this.name,
      rssi: rssi ?? this.rssi,
      isConnected: isConnected ?? this.isConnected,
    );
  }
}
