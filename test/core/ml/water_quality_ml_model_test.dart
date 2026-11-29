import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/core/ml/water_quality_ml_model.dart';
import 'package:groundsense/data/models/location_reading.dart';

void main() {
  group('WaterQualityMlModel — Decision Tree Execution & Traversal Tests', () {
    test('ModelTree correctly traverses nodes based on feature split thresholds', () {
      const tree = ModelTree(nodes: [
        // Root: feature 1 (TDS), threshold 0.0 -> left child 1, right child 2
        ModelTreeNode(feature: 1, threshold: 0.0, left: 1, right: 2, probs: [0.33, 0.34, 0.33]),
        // Node 1: leaf -> Suitable
        ModelTreeNode(feature: -1, threshold: 0.0, left: -1, right: -1, probs: [0.1, 0.9, 0.0]),
        // Node 2: leaf -> Unsuitable
        ModelTreeNode(feature: -1, threshold: 0.0, left: -1, right: -1, probs: [0.0, 0.1, 0.9]),
      ]);

      // TDS feature is at index 1. Low TDS (-0.5 <= 0.0) -> left leaf (Suitable)
      final lowTdsResult = tree.evaluate([0.0, -0.5, 0.0]);
      expect(lowTdsResult[1], equals(0.9));

      // High TDS (0.5 > 0.0) -> right leaf (Unsuitable)
      final highTdsResult = tree.evaluate([0.0, 0.5, 0.0]);
      expect(highTdsResult[2], equals(0.9));
    });

    test('predicts Safe for benchmark reading matching Colab test vector (TDS 490, pH 7.45, Temp 29.5)', () {
      final result = WaterQualityMlModel.predict(
        tds: 490.0,
        ph: 7.45,
        temp: 29.5,
      );

      expect(result.qualityLabel, equals('Safe'));
      expect(result.status, equals(SalinityStatus.suitable));
      expect(result.rawCategory, equals('Suitable'));
      expect(result.probabilities['Safe'], equals(0.66));
      expect(result.probabilities['Moderate'], equals(0.34));
      expect(result.probabilities['Unsafe'], equals(0.00));
      expect(result.confidence, equals(0.66));
      expect(result.modelName, contains('Random Forest'));
      expect(result.features['pH'], equals(7.45));
      expect(result.features['TDS (mg/L)'], equals(490.0));
    });

    test('predicts Moderate for transitional salinity matching Colab test vector (TDS 532.31, pH 7.14, Temp 30.05)', () {
      final result = WaterQualityMlModel.predict(
        tds: 532.31,
        ph: 7.14,
        temp: 30.05,
      );

      expect(result.qualityLabel, equals('Moderate'));
      expect(result.status, equals(SalinityStatus.marginal));
      expect(result.rawCategory, equals('Marginal'));
      expect(result.probabilities['Moderate'], equals(0.54));
      expect(result.probabilities['Safe'], equals(0.4567));
      expect(result.probabilities['Unsafe'], equals(0.0033));
    });

    test('predicts Unsafe for high TDS saline groundwater (TDS 1800, pH 8.2, Temp 32)', () {
      final result = WaterQualityMlModel.predict(
        tds: 1800.0,
        ph: 8.2,
        temp: 32.0,
      );

      expect(result.qualityLabel, equals('Unsafe'));
      expect(result.status, equals(SalinityStatus.unsuitable));
      expect(result.probabilities['Unsafe']!, greaterThan(0.5));
    });

    test('probabilities sum to approximately 1.0 across any measurement', () {
      final testCases = [
        [300.0, 7.0, 25.0],
        [650.0, 7.5, 29.0],
        [1150.0, 7.8, 30.0],
        [2200.0, 8.5, 33.0],
      ];

      for (final tc in testCases) {
        final result = WaterQualityMlModel.predict(
          tds: tc[0],
          ph: tc[1],
          temp: tc[2],
        );
        final sum = (result.probabilities['Safe'] ?? 0) +
            (result.probabilities['Moderate'] ?? 0) +
            (result.probabilities['Unsafe'] ?? 0);
        expect(sum, closeTo(1.0, 0.01));
      }
    });

    test('handles extreme or NaN inputs safely via SimpleImputer medians', () {
      final result = WaterQualityMlModel.predict(
        tds: double.nan,
        ph: double.infinity,
        temp: -999.0,
      );

      expect(result.status, isNotNull);
      expect(result.probabilities, isNotEmpty);
      expect(result.confidence, greaterThanOrEqualTo(0.0));
    });
  });

  group('WaterQualityMlModel — +1 km Aquifer Spatial Estimation Tests', () {
    test('computes target GPS and water quality drift for 90 deg East bearing (matching Colab screenshot 1)', () {
      final spatial = WaterQualityMlModel.predictSpatialEstimate(
        startLat: 25.4304,
        startLng: 68.2809,
        currentTds: 490.0,
        currentPh: 7.45,
        currentTemp: 29.5,
        bearingDeg: 90.0,
        distanceKm: 1.0,
      );

      expect(spatial.startLat, equals(25.4304));
      expect(spatial.startLng, equals(68.2809));
      expect(spatial.targetLat, closeTo(25.4304, 0.001));
      expect(spatial.targetLng, closeTo(68.290858, 0.001));
      expect(spatial.bearingDeg, equals(90.0));
      expect(spatial.estimatedTds, closeTo(532.31, 0.1));
      expect(spatial.prediction.qualityLabel, equals('Moderate'));
      expect(spatial.prediction.probabilities['Moderate'], equals(0.54));

      final json = spatial.toJson();
      expect(json['start_gps']['lat'], equals(25.4304));
      expect(json['start_gps']['lon'], equals(68.2809));
      expect(json['target_gps_1km']['lat'], closeTo(25.4304, 0.001));
      expect(json['target_gps_1km']['lon'], closeTo(68.290858, 0.001));
      expect(json['water_quality'], equals('Moderate'));
      expect(json['TDS_mg_L'], equals(532.31));
      expect(json['pH'], equals(7.14));
      expect(json['Temperature_C'], equals(30.05));
    });
  });
}
