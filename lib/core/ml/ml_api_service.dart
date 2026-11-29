import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

import '../../data/models/location_reading.dart';
import 'water_quality_ml_model.dart';

/// Client service communicating with the Python ML FastAPI backend
class MlApiService {
  /// Base URL of the Python FastAPI service.
  /// Defaults to:
  /// - `http://10.0.2.2:8000` on Android emulator
  /// - `http://localhost:8000` on Windows desktop / iOS simulator / Web
  /// - Can be replaced with your deployed Vercel/Render URL (e.g. `https://groundsense-ml-api.vercel.app`)
  static String baseUrl = (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
      ? 'http://10.0.2.2:8000'
      : 'http://localhost:8000';

  /// Call the Python backend's `POST /predict` endpoint
  static Future<MlPredictionResult?> predictRemote({
    required double tds,
    required double ph,
    required double temp,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final client = HttpClient();
    client.connectionTimeout = timeout;
    try {
      final uri = Uri.parse('$baseUrl/predict');
      final request = await client.postUrl(uri).timeout(timeout);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.write(jsonEncode({'ph': ph, 'tds': tds, 'temp': temp}));
      final response = await request.close().timeout(timeout);

      if (response.statusCode == 200) {
        final responseBody = await response.transform(utf8.decoder).join();
        final data = jsonDecode(responseBody) as Map<String, dynamic>;

        final qualityLabel = data['water_quality'] as String? ?? 'Moderate';
        final rawCategory = data['raw_category'] as String? ?? 'Marginal';
        final confidence = (data['confidence'] as num?)?.toDouble() ?? 0.5;
        final rawProbs = data['probabilities'] as Map<String, dynamic>? ?? {};
        final probabilities = rawProbs.map((k, v) => MapEntry(k, (v as num).toDouble()));

        SalinityStatus status;
        if (qualityLabel == 'Safe' || rawCategory == 'Suitable') {
          status = SalinityStatus.suitable;
        } else if (qualityLabel == 'Moderate' || rawCategory == 'Marginal') {
          status = SalinityStatus.marginal;
        } else {
          status = SalinityStatus.unsuitable;
        }

        return MlPredictionResult(
          status: status,
          qualityLabel: qualityLabel,
          rawCategory: rawCategory,
          probabilities: probabilities,
          confidence: confidence,
          modelName: data['model_name'] as String? ?? 'Random Forest (Backend)',
          features: {'pH': ph, 'TDS (mg/L)': tds, 'Temp (°C)': temp},
          insight: data['insight'] as String? ?? 'Evaluated by Python ML Backend.',
        );
      }
    } catch (_) {
      // Backend is offline or unreachable
    } finally {
      client.close();
    }
    return null;
  }

  /// Call the Python backend's `POST /predict-spatial` endpoint
  static Future<SpatialPredictionResult?> predictSpatialRemote({
    required double startLat,
    required double startLng,
    required double currentTds,
    required double currentPh,
    required double currentTemp,
    double bearingDeg = 90.0,
    double distanceKm = 1.0,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final client = HttpClient();
    client.connectionTimeout = timeout;
    try {
      final uri = Uri.parse('$baseUrl/predict-spatial');
      final request = await client.postUrl(uri).timeout(timeout);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.write(jsonEncode({
        'start_lat': startLat,
        'start_lng': startLng,
        'tds': currentTds,
        'ph': currentPh,
        'temp': currentTemp,
        'bearing_deg': bearingDeg,
        'distance_km': distanceKm,
      }));
      final response = await request.close().timeout(timeout);

      if (response.statusCode == 200) {
        final responseBody = await response.transform(utf8.decoder).join();
        final data = jsonDecode(responseBody) as Map<String, dynamic>;

        final qualityLabel = data['water_quality'] as String? ?? 'Moderate';
        final rawProbs = data['probabilities'] as Map<String, dynamic>? ?? {};
        final probabilities = rawProbs.map((k, v) => MapEntry(k, (v as num).toDouble()));
        final estTds = (data['TDS_mg_L'] as num?)?.toDouble() ?? currentTds;
        final estPh = (data['pH'] as num?)?.toDouble() ?? currentPh;
        final estTemp = (data['Temperature_C'] as num?)?.toDouble() ?? currentTemp;

        final targetGps = data['target_gps_1km'] as Map<String, dynamic>? ?? {};
        final targetLat = (targetGps['lat'] as num?)?.toDouble() ?? startLat;
        final targetLng = (targetGps['lon'] as num?)?.toDouble() ?? startLng;

        SalinityStatus status;
        if (qualityLabel == 'Safe') {
          status = SalinityStatus.suitable;
        } else if (qualityLabel == 'Moderate') {
          status = SalinityStatus.marginal;
        } else {
          status = SalinityStatus.unsuitable;
        }

        final prediction = MlPredictionResult(
          status: status,
          qualityLabel: qualityLabel,
          rawCategory: qualityLabel == 'Safe' ? 'Suitable' : (qualityLabel == 'Moderate' ? 'Marginal' : 'Unsuitable'),
          probabilities: probabilities,
          confidence: probabilities[qualityLabel] ?? 0.5,
          modelName: 'Random Forest (Backend)',
          features: {'pH': estPh, 'TDS (mg/L)': estTds, 'Temp (°C)': estTemp},
          insight: 'Evaluated by Python ML Backend.',
        );

        return SpatialPredictionResult(
          startLat: startLat,
          startLng: startLng,
          targetLat: targetLat,
          targetLng: targetLng,
          bearingDeg: bearingDeg,
          distanceKm: distanceKm,
          estimatedTds: estTds,
          estimatedPh: estPh,
          estimatedTemp: estTemp,
          prediction: prediction,
        );
      }
    } catch (_) {
      // Backend is offline or unreachable
    } finally {
      client.close();
    }
    return null;
  }
}
