import '../../../core/constants/salinity_thresholds.dart';
import '../../../core/utils/salinity_classifier.dart';
import '../../../core/utils/security_utils.dart';
import '../../ble/models/esp32_sensor_data.dart';

enum SampleSyncStatus {
  pending,
  syncing,
  uploaded,
  failed,
}

class GroundSample {
  final String id;
  final String sampleId; // Formatted as <deviceId>-<counter>, e.g. GS-001-00001
  final int counter; // Device sequential counter (prevents repeats/replays)
  final String createdBy; // Operator identifier/email who performed sampling
  final String deviceId; // Formatted as GS-XXX, e.g. GS-001
  final double ph; // 0 to 14
  final double lat; // 23 to 37 (from hardware GPS)
  final double lng; // 60 to 78 (from hardware GPS)
  final int ts; // Unix timestamp in seconds (> 1700000000)
  final String? siteName; // Max 60 chars
  final double? temp; // -5 to 60 °C
  final double? tds; // Total Dissolved Solids in ppm
  final double? ec; // Electrical Conductivity in mS/cm
  final String? note; // Operator field notes
  final SampleSyncStatus status;
  final DateTime createdAt;
  final DateTime? uploadedAt;
  final String? errorMessage;

  GroundSample({
    String? id,
    String? sampleId,
    this.counter = 1,
    this.createdBy = 'operator@groundsense.pk',
    required this.deviceId,
    required this.ph,
    required this.lat,
    required this.lng,
    required this.ts,
    this.siteName,
    this.temp,
    this.tds,
    this.ec,
    this.note,
    this.status = SampleSyncStatus.pending,
    DateTime? createdAt,
    this.uploadedAt,
    this.errorMessage,
  })  : sampleId = sampleId ??
            (id != null && id.contains('-') && id.startsWith(deviceId)
                ? id
                : '$deviceId-${counter.toString().padLeft(5, '0')}'),
        id = id ??
            sampleId ??
            '$deviceId-${counter.toString().padLeft(5, '0')}',
        createdAt = createdAt ?? DateTime.now();

  /// Create a sample directly from incoming ESP32 hardware telemetry packet
  factory GroundSample.fromEsp32Data(
    Esp32SensorData data, {
    String? siteName,
    String? note,
    int counter = 1,
    String? createdBy,
    String? sampleId,
  }) {
    final nowSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final devId = data.deviceId.isNotEmpty ? data.deviceId : 'GS-001';
    final seqSampleId = sampleId ?? '$devId-${counter.toString().padLeft(5, '0')}';

    final safeCoordinates = SecurityUtils.sanitizeCoordinates(data.lat, data.lng);
    final safeSiteName = SecurityUtils.sanitizeText(
      siteName ?? data.siteName ?? 'Sindh Monitoring Site',
      maxLength: SalinityThresholds.maxSiteNameLength,
    );
    final safeNote = note != null
        ? SecurityUtils.sanitizeText(note, maxLength: SalinityThresholds.maxNoteLength)
        : null;

    return GroundSample(
      id: seqSampleId,
      sampleId: seqSampleId,
      counter: counter,
      createdBy: createdBy ?? 'operator@groundsense.pk',
      deviceId: devId,
      ph: SecurityUtils.sanitizeNumeric(
        data.ph,
        min: SalinityThresholds.phMin,
        max: SalinityThresholds.phMax,
        defaultValue: 7.0,
      ),
      lat: safeCoordinates.lat,
      lng: safeCoordinates.lng,
      ts: nowSeconds,
      siteName: safeSiteName,
      temp: data.temperature,
      tds: data.salinity,
      ec: data.ec,
      note: safeNote,
      status: SampleSyncStatus.pending,
    );
  }

  /// Map strictly formatted for Firebase Realtime Database
  /// Conforms strictly to schema:
  /// newData.hasChildren(['sampleId', 'deviceId', 'ph', 'tds', 'temp', 'lat', 'lng', 'status'])
  /// $sampleId key in database path /samples/$sampleId enforces anti-replay with !data.exists()
  Map<String, dynamic> toFirebaseJson(dynamic serverTimestamp) {
    // 1. Determine status string exactly matching rule: 'suitable' | 'marginal' | 'unsuitable'
    final double effectiveEc = ec ?? ((tds != null) ? (tds! / 500.0) : 1.0);
    final double effectiveTds = tds ?? (effectiveEc * 500.0);
    final double effectiveTemp = temp ?? 25.0;
    final String calculatedStatus = classifyReading(
      effectiveEc,
      ph,
      tds: effectiveTds,
      temp: effectiveTemp,
    ).name;

    // 2. Clamp physical values strictly to Firebase RTDB rules:
    // lat in [23.5, 37.1], lng in [60.8, 77.9], ph in [0, 14], temp in [-10, 60], tds >= 0
    final double safeLat = lat.clamp(23.5, 37.1);
    final double safeLng = lng.clamp(60.8, 77.9);
    final double safePh = ph.clamp(0.0, 14.0);
    final double safeTds = effectiveTds < 0.0 ? 0.0 : effectiveTds;
    final double safeTemp = effectiveTemp.clamp(-10.0, 60.0);

    final Map<String, dynamic> json = {
      'sampleId': sampleId,
      'deviceId': deviceId,
      'ph': safePh,
      'tds': safeTds,
      'temp': safeTemp,
      'lat': safeLat,
      'lng': safeLng,
      'status': calculatedStatus,
      'ts': ts,
      'receivedAt': serverTimestamp,
      'createdBy': createdBy,
    };

    if (siteName != null && siteName!.trim().isNotEmpty) {
      json['siteName'] = SecurityUtils.sanitizeText(
        siteName,
        maxLength: SalinityThresholds.maxSiteNameLength,
      );
    }

    if (ec != null && ec! >= SalinityThresholds.ecMin) {
      json['ec'] = ec;
    }

    if (note != null && note!.trim().isNotEmpty) {
      json['note'] = SecurityUtils.sanitizeText(
        note,
        maxLength: SalinityThresholds.maxNoteLength,
      );
    }

    return json;
  }

  /// Serialization for SQLite
  Map<String, dynamic> toSqliteMap() {
    return {
      'id': id,
      'sampleId': sampleId,
      'counter': counter,
      'createdBy': createdBy,
      'deviceId': deviceId,
      'ph': ph,
      'lat': lat,
      'lng': lng,
      'ts': ts,
      'siteName': siteName,
      'temp': temp,
      'tds': tds,
      'ec': ec,
      'note': note,
      'status': status.name,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'uploadedAt': uploadedAt?.millisecondsSinceEpoch,
      'errorMessage': errorMessage,
    };
  }

  factory GroundSample.fromSqliteMap(Map<String, dynamic> map) {
    return GroundSample(
      id: map['id'] as String,
      sampleId: map['sampleId'] as String? ?? map['id'] as String,
      counter: map['counter'] as int? ?? 1,
      createdBy: map['createdBy'] as String? ?? 'operator@groundsense.pk',
      deviceId: map['deviceId'] as String,
      ph: (map['ph'] as num).toDouble(),
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      ts: map['ts'] as int,
      siteName: map['siteName'] as String?,
      temp: (map['temp'] as num?)?.toDouble(),
      tds: (map['tds'] as num?)?.toDouble(),
      ec: (map['ec'] as num?)?.toDouble(),
      note: map['note'] as String?,
      status: SampleSyncStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => SampleSyncStatus.pending,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      uploadedAt: map['uploadedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['uploadedAt'] as int)
          : null,
      errorMessage: map['errorMessage'] as String?,
    );
  }

  GroundSample copyWith({
    String? id,
    String? sampleId,
    int? counter,
    String? createdBy,
    String? deviceId,
    double? ph,
    double? lat,
    double? lng,
    int? ts,
    String? siteName,
    double? temp,
    double? tds,
    double? ec,
    String? note,
    SampleSyncStatus? status,
    DateTime? createdAt,
    DateTime? uploadedAt,
    String? errorMessage,
  }) {
    return GroundSample(
      id: id ?? this.id,
      sampleId: sampleId ?? this.sampleId,
      counter: counter ?? this.counter,
      createdBy: createdBy ?? this.createdBy,
      deviceId: deviceId ?? this.deviceId,
      ph: ph ?? this.ph,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      ts: ts ?? this.ts,
      siteName: siteName ?? this.siteName,
      temp: temp ?? this.temp,
      tds: tds ?? this.tds,
      ec: ec ?? this.ec,
      note: note ?? this.note,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}
