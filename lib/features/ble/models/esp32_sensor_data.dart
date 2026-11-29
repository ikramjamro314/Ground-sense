import 'dart:convert';
import '../../../core/utils/salinity_classifier.dart';
import '../../../data/models/location_reading.dart';

class Esp32SensorData {
  final String deviceId; // Formatted as GS-XXX, e.g. GS-001
  final double? ec; // Electrical Conductivity in mS/cm
  final double? ph; // pH scale (0-14)
  final double? salinity; // TDS or Salinity in ppm
  final double? temperature; // Celsius (-5 to 60)
  final double lat; // Latitude in Sindh/Pakistan bounds (23 - 37)
  final double lng; // Longitude in Sindh/Pakistan bounds (60 - 78)
  final String? siteName;
  final String rawText;
  final DateTime timestamp;
  final SalinityStatus? status;

  /// TDS in ppm (synonym for salinity)
  double? get tds => salinity;

  /// Temperature in Celsius (synonym for temperature)
  double? get temp => temperature;

  const Esp32SensorData({
    required this.deviceId,
    this.ec,
    this.ph,
    this.salinity,
    this.temperature,
    required this.lat,
    required this.lng,
    this.siteName,
    required this.rawText,
    required this.timestamp,
    this.status,
  });

  /// Parse incoming ESP32 BLE payload from string:
  /// Supports:
  /// 1. JSON: `{"deviceId":"GS-001", "ec": 1.45, "ph": 7.2, "salinity": 928, "temp": 24.5, "lat": 25.37, "lng": 68.31, "siteName": "Kotri North"}`
  /// 2. CSV: `1.45,7.2,24.5,928`
  /// 3. Key-Value: `DEV:GS-001;EC:1.45;PH:7.2;TEMP:24.5`
  /// 4. Plain text fallback
  factory Esp32SensorData.fromRawString(
    String raw, {
    String defaultDeviceId = 'GS-001',
    double defaultLat = 25.37,
    double defaultLng = 68.31,
  }) {
    final now = DateTime.now();
    final trimmed = raw.trim();

    String parsedDeviceId = defaultDeviceId;
    double? parsedEc;
    double? parsedPh;
    double? parsedSalinity;
    double? parsedTemp;
    double parsedLat = defaultLat;
    double parsedLng = defaultLng;
    String? parsedSiteName;

    // Try parsing as JSON first
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final Map<String, dynamic> json =
            jsonDecode(trimmed) as Map<String, dynamic>;
        if (json['deviceId'] != null) {
          parsedDeviceId = _normalizeDeviceId(json['deviceId'].toString());
        }
        parsedEc = _asDouble(
            json['ec'] ?? json['ecValue'] ?? json['conductivity']);
        parsedPh = _asDouble(json['ph'] ?? json['phValue']);
        parsedSalinity =
            _asDouble(json['salinity'] ?? json['tds'] ?? json['sal']);
        parsedTemp = _asDouble(json['temp'] ?? json['temperature']);

        final l = _asDouble(json['lat'] ?? json['latitude']);
        if (l != null && l >= 23 && l <= 37) parsedLat = l;

        final g = _asDouble(json['lng'] ?? json['lon'] ?? json['longitude']);
        if (g != null && g >= 60 && g <= 78) parsedLng = g;

        if (json['siteName'] != null) {
          parsedSiteName = json['siteName'].toString();
        }
      } catch (_) {
        // Fall back to key-value or CSV
      }
    }

    // Try Key-Value if not found
    if (parsedEc == null && parsedPh == null && trimmed.contains(':')) {
      final pairs = trimmed.split(RegExp(r'[;,]'));
      for (final pair in pairs) {
        final kv = pair.split(':');
        if (kv.length == 2) {
          final key = kv[0].trim().toUpperCase();
          final val = kv[1].trim();
          final numVal = double.tryParse(val);

          if (key == 'DEV' || key == 'DEVICE' || key == 'DEVICEID') {
            parsedDeviceId = _normalizeDeviceId(val);
          } else if (key == 'EC') {
            parsedEc = numVal;
          } else if (key == 'PH') {
            parsedPh = numVal;
          } else if (key == 'SAL' || key == 'SALINITY' || key == 'TDS') {
            parsedSalinity = numVal;
          } else if (key == 'TEMP' || key == 'TEMPERATURE') {
            parsedTemp = numVal;
          } else if (key == 'LAT' && numVal != null && numVal >= 23 && numVal <= 37) {
            parsedLat = numVal;
          } else if (key == 'LNG' && numVal != null && numVal >= 60 && numVal <= 78) {
            parsedLng = numVal;
          } else if (key == 'SITE' || key == 'SITENAME') {
            parsedSiteName = val;
          }
        }
      }
    }

    // Try CSV format (e.g. "1.45,7.2,24.5")
    if (parsedEc == null && parsedPh == null && trimmed.contains(',')) {
      final parts = trimmed.split(',');
      if (parts.isNotEmpty) parsedEc = double.tryParse(parts[0].trim());
      if (parts.length > 1) parsedPh = double.tryParse(parts[1].trim());
      if (parts.length > 2) parsedTemp = double.tryParse(parts[2].trim());
      if (parts.length > 3) parsedSalinity = double.tryParse(parts[3].trim());
    }

    // Derive TDS from EC if missing (TDS ppm ≈ EC mS/cm * 500)
    if (parsedSalinity == null && parsedEc != null) {
      parsedSalinity = (parsedEc * 500.0).roundToDouble();
    } else if (parsedEc == null && parsedSalinity != null) {
      parsedEc = double.parse((parsedSalinity / 500.0).toStringAsFixed(2));
    }

    // Classify water health status using all 3 fields (pH, TDS/EC, temperature)
    SalinityStatus? status;
    if (parsedPh != null && (parsedEc != null || parsedSalinity != null)) {
      status = classifyReading(
        parsedEc ?? (parsedSalinity! / 500.0),
        parsedPh,
        tds: parsedSalinity,
        temp: parsedTemp,
      );
    }

    return Esp32SensorData(
      deviceId: parsedDeviceId,
      ec: parsedEc,
      ph: parsedPh,
      salinity: parsedSalinity,
      temperature: parsedTemp,
      lat: parsedLat,
      lng: parsedLng,
      siteName: parsedSiteName,
      rawText: raw,
      timestamp: now,
      status: status,
    );
  }

  /// Ensure deviceId conforms strictly to `/^GS-[0-9]{3}$/`
  static String _normalizeDeviceId(String raw) {
    final clean = raw.trim().toUpperCase();
    final regex = RegExp(r'^GS-[0-9]{3}$');
    if (regex.hasMatch(clean)) return clean;

    // Extract digits
    final digits = clean.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) {
      final num = int.tryParse(digits) ?? 1;
      return 'GS-${num.toString().padLeft(3, '0').substring(0, 3)}';
    }
    return 'GS-001';
  }

  static double? _asDouble(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val);
    return null;
  }
}
