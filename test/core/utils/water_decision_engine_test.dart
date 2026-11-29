import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/core/models/water_source.dart';
import 'package:groundsense/core/models/water_suitability_grade.dart';
import 'package:groundsense/core/utils/water_decision_engine.dart';
import 'package:groundsense/data/models/location_reading.dart';

void main() {
  group('WaterDecisionEngine — 4-Tier Suitability Grading Tests (Chat 2)', () {
    test('classifies Excellent when TDS <= 450 and pH 6.5–7.5', () {
      final grade = WaterDecisionEngine.classifySuitabilityTier(300, 7.0);
      expect(grade.tier, SuitabilityTier.excellent);
      expect(grade.percentText, '100% (Highly Suitable)');
    });

    test('classifies Good when TDS 450–1000 and standard pH', () {
      final grade = WaterDecisionEngine.classifySuitabilityTier(750, 7.2);
      expect(grade.tier, SuitabilityTier.good);
      expect(grade.percentText, contains('Suitable'));
    });

    test('classifies Marginal when TDS 1000–2000', () {
      final grade = WaterDecisionEngine.classifySuitabilityTier(1500, 7.2);
      expect(grade.tier, SuitabilityTier.marginal);
      expect(grade.percentText, contains('Borderline'));
    });

    test('classifies Unsuitable when TDS > 2000', () {
      final grade = WaterDecisionEngine.classifySuitabilityTier(2400, 7.2);
      expect(grade.tier, SuitabilityTier.unsuitable);
      expect(grade.percentText, contains('Hazardous'));
    });

    test('classifies Unsuitable when pH < 5.5 or pH > 9.0', () {
      final gradeLow = WaterDecisionEngine.classifySuitabilityTier(400, 5.0);
      expect(gradeLow.tier, SuitabilityTier.unsuitable);

      final gradeHigh = WaterDecisionEngine.classifySuitabilityTier(400, 9.4);
      expect(gradeHigh.tier, SuitabilityTier.unsuitable);
    });
  });

  group('WaterDecisionEngine — Blending Ratio Calculator Tests (Chat 1)', () {
    test('computes exact 63% Canal + 37% Tubewell ratio for worked example', () {
      final result = WaterDecisionEngine.calculateBlendingRatio(
        goodTds: 300,
        badTds: 2200,
        targetTds: 1000,
        goodSourceName: 'Canal',
        badSourceName: 'Tubewell',
      );
      // (2200 - 1000) / (2200 - 300) = 1200 / 1900 = 63.15% -> 63%
      expect(result.goodWaterPercent, 63);
      expect(result.badWaterPercent, 37);
      expect(result.isBlendingFeasible, isTrue);
      expect(result.summary, contains('63% Canal'));
      expect(result.cyclicAdvice, contains('Cyclic Irrigation'));
    });

    test('handles already suitable sources gracefully', () {
      final result = WaterDecisionEngine.calculateBlendingRatio(
        goodTds: 400,
        badTds: 800,
        targetTds: 1000,
      );
      expect(result.isBlendingFeasible, isTrue);
      expect(result.summary, contains('within the target'));
    });

    test('detects when even good source exceeds target', () {
      final result = WaterDecisionEngine.calculateBlendingRatio(
        goodTds: 1200,
        badTds: 2400,
        targetTds: 1000,
      );
      expect(result.isBlendingFeasible, false);
      expect(result.summary, contains('exceeds the target'));
    });
  });

  group('WaterDecisionEngine — Multi-Source Decision Engine Tests (Chat 1)', () {
    test('Canal Only: safe yields direct irrigation', () {
      final dec = WaterDecisionEngine.getIrrigationDecision(
        source: WaterSource.canalOnly,
        primaryTds: 350,
        primaryPh: 7.2,
      );
      expect(dec.status, 'SAFE');
      expect(dec.headline, contains('Direct Irrigation'));
    });

    test('Canal Only: contaminated yields settling pond advice', () {
      final dec = WaterDecisionEngine.getIrrigationDecision(
        source: WaterSource.canalOnly,
        primaryTds: 2200,
        primaryPh: 7.2,
      );
      expect(dec.status, 'UNSUITABLE');
      expect(dec.actionPlan, contains('settling pond'));
    });

    test('Tubewell Only: marginal yields gypsum and salt-tolerant advice', () {
      final dec = WaterDecisionEngine.getIrrigationDecision(
        source: WaterSource.tubewellOnly,
        primaryTds: 1500,
        primaryPh: 7.5,
      );
      expect(dec.status, 'MARGINAL');
      expect(dec.actionPlan, contains('gypsum'));
      expect(dec.actionPlan, contains('salt-tolerant'));
    });

    test('Tubewell Only: unsuitable yields hazardous warning', () {
      final dec = WaterDecisionEngine.getIrrigationDecision(
        source: WaterSource.tubewellOnly,
        primaryTds: 2500,
        primaryPh: 7.5,
      );
      expect(dec.status, 'UNSUITABLE');
      expect(dec.headline, contains('Hazardous'));
    });

    test('Both: canal safe + tubewell marginal triggers BLEND_REQUIRED', () {
      final dec = WaterDecisionEngine.getIrrigationDecision(
        source: WaterSource.both,
        primaryTds: 2200, // Tubewell (monitored groundwater)
        primaryPh: 7.5,
        secondaryTds: 300, // Canal freshwater
        secondaryPh: 7.2,
      );
      expect(dec.status, 'BLEND_REQUIRED');
      expect(dec.blendingResult, isNotNull);
      expect(dec.blendingResult!.goodWaterPercent, 63);
    });

    test('Both: both unsuitable triggers CRITICAL alert', () {
      final dec = WaterDecisionEngine.getIrrigationDecision(
        source: WaterSource.both,
        primaryTds: 2500,
        primaryPh: 7.5,
        secondaryTds: 2300,
        secondaryPh: 7.2,
      );
      expect(dec.status, 'CRITICAL');
      expect(dec.headline, contains('Critical Alert'));
    });

    test('Other Source: safe water classifies SAFE with alternative headline', () {
      final dec = WaterDecisionEngine.getIrrigationDecision(
        source: WaterSource.other,
        primaryTds: 350,
        primaryPh: 7.2,
      );
      expect(dec.status, 'SAFE');
      expect(dec.headline, contains('Alternative'));
    });

    test('Other Source: high salinity classifies UNSUITABLE', () {
      final dec = WaterDecisionEngine.getIrrigationDecision(
        source: WaterSource.other,
        primaryTds: 2500,
        primaryPh: 7.2,
      );
      expect(dec.status, 'UNSUITABLE');
      expect(dec.headline, contains('Hazardous'));
    });
  });

  group('WaterDecisionEngine — Recovery Time Prediction Tests (Chat 2)', () {
    test('calculates days needed when TDS is steadily improving', () {
      // previous: 2600, current: 2400 in 10 days -> 20 ppm/day drop
      // next stage for 2400 is Marginal (2000 ppm) -> 400 ppm drop needed -> 20 days
      final pred = WaterDecisionEngine.predictRecoveryTime(
        currentTds: 2400,
        previousTds: 2600,
        daysPassed: 10,
      );
      expect(pred.isRecovering, isTrue);
      expect(pred.dailyDropRate, 20.0);
      expect(pred.estimatedDays, closeTo(20.0, 0.1));
    });

    test('warns when natural improvement is not detected (rising TDS)', () {
      final pred = WaterDecisionEngine.predictRecoveryTime(
        currentTds: 2500,
        previousTds: 2200,
        daysPassed: 15,
      );
      expect(pred.isRecovering, isFalse);
      expect(pred.message, contains('Natural improvement not detected'));
    });

    test('acknowledges already prime water', () {
      final pred = WaterDecisionEngine.predictRecoveryTime(
        currentTds: 350,
        previousTds: 400,
        daysPassed: 30,
      );
      expect(pred.isRecovering, isTrue);
      expect(pred.message, contains('prime condition'));
    });
  });

  group('WaterDecisionEngine — Haversine Distance & 500m Auto-Detection (Chat 3)', () {
    test('calculates Haversine distance correctly between nearby points', () {
      // Coordinates approx 220 meters apart in Hyderabad, Sindh
      final dist = WaterDecisionEngine.calculateDistanceMeters(
        25.3790,
        68.3680,
        25.3810,
        68.3680,
      );
      expect(dist, greaterThan(200));
      expect(dist, lessThan(250));
    });

    test('auto-detects source when within 500m of a saved location', () {
      final savedSite = LocationReading(
        id: 'site-1',
        name: 'Indus Basin Minor Canal',
        latitude: 25.3790,
        longitude: 68.3680,
        ecValue: 0.8,
        phValue: 7.2,
        temperature: 26.0,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
        waterSource: WaterSource.canalOnly,
      );

      final match = WaterDecisionEngine.autoDetectWaterSource(
        currentLat: 25.3800, // ~111 meters away
        currentLng: 68.3680,
        savedLocations: [savedSite],
      );

      expect(match, isNotNull);
      expect(match!.source, WaterSource.canalOnly);
      expect(match.matchedLocation.name, 'Indus Basin Minor Canal');
      expect(match.distanceMeters, lessThan(500.0));
    });

    test('returns null when location is beyond 500m radius', () {
      final savedSite = LocationReading(
        id: 'site-1',
        name: 'Indus Basin Minor Canal',
        latitude: 25.3790,
        longitude: 68.3680,
        ecValue: 0.8,
        phValue: 7.2,
        temperature: 26.0,
        testedAt: DateTime.now(),
        status: SalinityStatus.suitable,
        waterSource: WaterSource.canalOnly,
      );

      // 10 km away
      final match = WaterDecisionEngine.autoDetectWaterSource(
        currentLat: 25.4790,
        currentLng: 68.3680,
        savedLocations: [savedSite],
      );

      expect(match, isNull);
    });
  });
}
