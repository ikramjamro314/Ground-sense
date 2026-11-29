import 'package:uuid/uuid.dart';

import '../../core/constants/salinity_thresholds.dart';
import '../../core/models/water_source.dart';
import '../../core/models/water_suitability_grade.dart';
import '../../core/utils/salinity_classifier.dart';
import '../../core/utils/security_utils.dart';
import '../../core/utils/water_decision_engine.dart';

enum SalinityStatus { suitable, marginal, unsuitable }

class LocationReading {
  final String id;
  final String name;
  final double latitude;
  final double longitude;
  final double ecValue; // mS/cm
  final double phValue; // pH scale (0-14)
  final double temperature; // °C
  final double? tdsValue; // Total Dissolved Solids in ppm (mg/L)
  final DateTime testedAt;
  final SalinityStatus status;
  final bool isPendingSync;
  final WaterSource waterSource;

  const LocationReading({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.ecValue,
    required this.phValue,
    required this.temperature,
    this.tdsValue,
    required this.testedAt,
    required this.status,
    this.isPendingSync = false,
    this.waterSource = WaterSource.both,
  });

  /// Effective TDS in ppm: uses measured tdsValue if available, or derives from EC (EC mS/cm * 500)
  double get effectiveTds => tdsValue ?? (ecValue * 500.0);

  /// 4-tier suitability grading according to FAO/WAPDA standards (Chat 2)
  WaterSuitabilityGrade get suitabilityGrade =>
      WaterDecisionEngine.classifySuitabilityTier(effectiveTds, phValue);

  /// Action plan and blending decision based on water source (Chat 1)
  IrrigationDecision get irrigationDecision =>
      WaterDecisionEngine.getIrrigationDecision(
        source: waterSource,
        primaryTds: effectiveTds,
        primaryPh: phValue,
      );

  LocationReading recomputeStatus() {
    final nextStatus = classifyReading(
      ecValue,
      phValue,
      tds: effectiveTds,
      temp: temperature,
    );
    if (nextStatus == status) return this;
    return LocationReading(
      id: id,
      name: name,
      latitude: latitude,
      longitude: longitude,
      ecValue: ecValue,
      phValue: phValue,
      temperature: temperature,
      tdsValue: tdsValue,
      testedAt: testedAt,
      status: nextStatus,
      isPendingSync: isPendingSync,
      waterSource: waterSource,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'ecValue': ecValue,
    'phValue': phValue,
    'temperature': temperature,
    if (tdsValue != null) 'tdsValue': tdsValue,
    'testedAt': testedAt.toIso8601String(),
    'source': waterSource.code,
  };

  factory LocationReading.fromJson(Map<String, dynamic> json) {
    final rawEc = (json['ecValue'] as num?)?.toDouble() ??
        ((json['ec'] as num?)?.toDouble() ??
            (json['EC'] as num?)?.toDouble());
    final rawPh = (json['phValue'] as num?)?.toDouble() ??
        ((json['ph'] as num?)?.toDouble() ??
            ((json['pH'] as num?)?.toDouble() ?? 7.0));
    final rawTemp = (json['temperature'] as num?)?.toDouble() ??
        ((json['temp'] as num?)?.toDouble() ??
            ((json['Temp'] as num?)?.toDouble() ?? 25.0));
    final rawTds = (json['tdsValue'] as num?)?.toDouble() ??
        ((json['tds'] as num?)?.toDouble() ??
            ((json['TDS'] as num?)?.toDouble() ??
                (json['salinity'] as num?)?.toDouble()));

    final ec = rawEc != null
        ? SecurityUtils.sanitizeNumeric(
            rawEc,
            min: SalinityThresholds.ecMin,
            max: SalinityThresholds.ecMax,
            defaultValue: SalinityThresholds.ecSuitableMax,
          )
        : (rawTds != null ? (rawTds / 500.0) : 1.0);

    final ph = SecurityUtils.sanitizeNumeric(
      rawPh,
      min: SalinityThresholds.phMin,
      max: SalinityThresholds.phMax,
      defaultValue: SalinityThresholds.defaultCanalPhBenchmark,
    );
    final temperature = SecurityUtils.sanitizeNumeric(
      rawTemp,
      min: SalinityThresholds.tempMin,
      max: SalinityThresholds.tempMax,
      defaultValue: 25.0,
    );
    final tds = rawTds != null
        ? SecurityUtils.sanitizeNumeric(
            rawTds,
            min: SalinityThresholds.tdsMin,
            max: SalinityThresholds.tdsMax,
            defaultValue: ec * 500.0,
          )
        : (ec * 500.0);

    final effectiveTds = tds;

    final rawLat = ((json['latitude'] ??
            json['lat'] ??
            json['Latitude'] ??
            json['Lat']) as num?)
        ?.toDouble();
    final rawLng = ((json['longitude'] ??
            json['lng'] ??
            json['Longitude'] ??
            json['Lng']) as num?)
        ?.toDouble();
    final coords = SecurityUtils.sanitizeCoordinates(rawLat, rawLng);

    final rawName = (json['name'] ??
        json['siteName'] ??
        json['site_name'] ??
        json['sampleId'] ??
        'Water Site') as String;
    final name = SecurityUtils.sanitizeText(
      rawName,
      maxLength: SalinityThresholds.maxSiteNameLength,
    );

    final rawId = (json['sampleId'] ??
            json['id'] ??
            json['deviceId'])
        ?.toString();

    final rawSource = (json['sourceType'] ??
            json['source'] ??
            json['waterSource']) as String?;
    final waterSource = WaterSource.fromCode(rawSource);

    // Resolve timestamp
    DateTime testedAt = DateTime.now();
    if (json['testedAt'] != null) {
      try {
        testedAt = DateTime.parse(json['testedAt'].toString());
      } catch (_) {}
    } else if (json['ts'] != null) {
      try {
        final tsNum = (json['ts'] as num).toInt();
        testedAt = DateTime.fromMillisecondsSinceEpoch(
          tsNum > 10000000000 ? tsNum : tsNum * 1000,
        );
      } catch (_) {}
    }

    // Determine status (check if pre-classified status/qualityLabel/wqiCategory exists or compute)
    SalinityStatus status;
    final statusStr = (json['status'] ??
            json['qualityLabel'] ??
            json['wqiCategory'])
        ?.toString()
        .toLowerCase();
    if (statusStr != null) {
      if (statusStr.contains('suit') ||
          statusStr.contains('safe') ||
          statusStr.contains('good') ||
          statusStr.contains('excel')) {
        status = SalinityStatus.suitable;
      } else if (statusStr.contains('marg') ||
          statusStr.contains('fair') ||
          statusStr.contains('moderat')) {
        status = SalinityStatus.marginal;
      } else if (statusStr.contains('unsuit') ||
          statusStr.contains('hazard') ||
          statusStr.contains('poor') ||
          statusStr.contains('bad')) {
        status = SalinityStatus.unsuitable;
      } else {
        status = classifyReading(ec, ph, tds: effectiveTds, temp: temperature);
      }
    } else {
      status = classifyReading(ec, ph, tds: effectiveTds, temp: temperature);
    }

    return LocationReading(
      id: rawId ?? const Uuid().v4(),
      name: name.isNotEmpty ? name : 'Water Site',
      latitude: coords.lat,
      longitude: coords.lng,
      ecValue: ec,
      phValue: ph,
      temperature: temperature,
      tdsValue: tds,
      testedAt: testedAt,
      status: status,
      isPendingSync: (json['isPendingSync'] as bool?) ?? false,
      waterSource: waterSource,
    );
  }

  LocationReading copyWith({
    String? id,
    String? name,
    double? latitude,
    double? longitude,
    double? ecValue,
    double? phValue,
    double? temperature,
    double? tdsValue,
    DateTime? testedAt,
    SalinityStatus? status,
    bool? isPendingSync,
    WaterSource? waterSource,
  }) {
    final newEc = ecValue ?? this.ecValue;
    final newPh = phValue ?? this.phValue;
    final newTemp = temperature ?? this.temperature;
    final newTds = tdsValue ?? this.tdsValue;
    final effectiveTds = newTds ?? (newEc * 500.0);

    return LocationReading(
      id: id ?? this.id,
      name: name ?? this.name,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      ecValue: newEc,
      phValue: newPh,
      temperature: newTemp,
      tdsValue: newTds,
      testedAt: testedAt ?? this.testedAt,
      status: status ??
          classifyReading(
            newEc,
            newPh,
            tds: effectiveTds,
            temp: newTemp,
          ),
      isPendingSync: isPendingSync ?? this.isPendingSync,
      waterSource: waterSource ?? this.waterSource,
    );
  }
}
