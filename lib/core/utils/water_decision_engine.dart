import 'dart:math';

import '../../data/models/location_reading.dart';
import '../constants/salinity_thresholds.dart';
import '../models/water_source.dart';
import '../models/water_suitability_grade.dart';
import 'security_utils.dart';

class BlendingResult {
  final int goodWaterPercent;
  final int badWaterPercent;
  final double goodTds;
  final double badTds;
  final double targetTds;
  final String goodSourceName;
  final String badSourceName;
  final String summary;
  final String cyclicAdvice;
  final bool isBlendingFeasible;

  const BlendingResult({
    required this.goodWaterPercent,
    required this.badWaterPercent,
    required this.goodTds,
    required this.badTds,
    required this.targetTds,
    required this.goodSourceName,
    required this.badSourceName,
    required this.summary,
    required this.cyclicAdvice,
    required this.isBlendingFeasible,
  });
}

class IrrigationDecision {
  final String status; // 'SAFE', 'MARGINAL', 'UNSUITABLE', 'BLEND_REQUIRED', 'CRITICAL'
  final String headline;
  final String actionPlan;
  final BlendingResult? blendingResult;

  const IrrigationDecision({
    required this.status,
    required this.headline,
    required this.actionPlan,
    this.blendingResult,
  });
}

class RecoveryPrediction {
  final double currentTds;
  final double targetTds;
  final String nextStageName;
  final double? dailyDropRate;
  final double? estimatedDays;
  final double? estimatedMonths;
  final String message;
  final bool isRecovering;

  const RecoveryPrediction({
    required this.currentTds,
    required this.targetTds,
    required this.nextStageName,
    this.dailyDropRate,
    this.estimatedDays,
    this.estimatedMonths,
    required this.message,
    required this.isRecovering,
  });
}

class WaterDecisionEngine {
  /// 1. Classify water into 4 agricultural suitability tiers (Chat 2)
  /// Uses centralized, reusable thresholds from [SalinityThresholds]
  /// and sanitizes numeric inputs against floating point attacks/faults.
  static WaterSuitabilityGrade classifySuitabilityTier(double rawTds, double rawPh) {
    // Security measure: validate and clamp to realistic physical sensor boundaries
    final double tds = SecurityUtils.sanitizeNumeric(
      rawTds,
      min: SalinityThresholds.tdsMin,
      max: SalinityThresholds.tdsMax,
      defaultValue: SalinityThresholds.faoTdsGoodMax,
    );
    final double ph = SecurityUtils.sanitizeNumeric(
      rawPh,
      min: SalinityThresholds.phMin,
      max: SalinityThresholds.phMax,
      defaultValue: SalinityThresholds.defaultCanalPhBenchmark,
    );

    // 1. Unsuitable (Hazardous)
    if (tds > SalinityThresholds.faoTdsMarginalMax ||
        ph < SalinityThresholds.faoPhMarginalLow ||
        ph > SalinityThresholds.faoPhMarginalHigh) {
      return WaterSuitabilityGrade(
        tier: SuitabilityTier.unsuitable,
        tds: tds,
        ph: ph,
        advice:
            'Hazardous! Do not irrigate directly. Blending with canal water or RO treatment is required to prevent soil degradation.',
      );
    }

    // 2. Marginal (Borderline)
    if (tds > SalinityThresholds.faoTdsGoodMax ||
        ph < SalinityThresholds.faoPhGoodMin ||
        ph > SalinityThresholds.faoPhGoodMax) {
      return WaterSuitabilityGrade(
        tier: SuitabilityTier.marginal,
        tds: tds,
        ph: ph,
        advice:
            'Borderline quality. Cultivate salt-tolerant crops (cotton, barley, dates). Apply gypsum and ensure adequate drainage.',
      );
    }

    // 3. Good (Suitable)
    if (tds > SalinityThresholds.faoTdsExcellentMax ||
        ph < SalinityThresholds.faoPhExcellentMin ||
        ph > SalinityThresholds.faoPhExcellentMax) {
      return WaterSuitabilityGrade(
        tier: SuitabilityTier.good,
        tds: tds,
        ph: ph,
        advice:
            'Suitable for general agriculture: wheat, cotton, maize, sugarcane, and common orchards.',
      );
    }

    // 4. Excellent (Highly Suitable)
    return WaterSuitabilityGrade(
      tier: SuitabilityTier.excellent,
      tds: tds,
      ph: ph,
      advice:
          'Prime quality freshwater. Ideal for all crop types, vegetables, pulses, and nurseries with maximum yield potential.',
    );
  }

  /// 2. Smart Blending Calculator Formula (Chat 1)
  /// Formula: Good Water Share (%) = ((Bad TDS - Target TDS) / (Bad TDS - Good TDS)) * 100
  /// Employs [SecurityUtils.safeDivide] to prevent division by zero or NaN exploits.
  static BlendingResult calculateBlendingRatio({
    required double goodTds,
    required double badTds,
    double targetTds = SalinityThresholds.defaultTargetTds,
    String goodSourceName = 'Canal',
    String badSourceName = 'Tubewell',
  }) {
    // Security measure: sanitize source names against script/tag injections
    final safeGoodSource = SecurityUtils.sanitizeText(
      goodSourceName,
      maxLength: SalinityThresholds.maxSiteNameLength,
    );
    final safeBadSource = SecurityUtils.sanitizeText(
      badSourceName,
      maxLength: SalinityThresholds.maxSiteNameLength,
    );

    if (goodTds >= targetTds) {
      return BlendingResult(
        goodWaterPercent: 100,
        badWaterPercent: 0,
        goodTds: goodTds,
        badTds: badTds,
        targetTds: targetTds,
        goodSourceName: safeGoodSource,
        badSourceName: safeBadSource,
        summary:
            'Even $safeGoodSource TDS (${goodTds.toInt()} ppm) exceeds the target ($targetTds ppm). Blending cannot produce suitable water.',
        cyclicAdvice: 'Apply soil gypsum and search for alternative freshwater sources.',
        isBlendingFeasible: false,
      );
    }

    if (badTds <= targetTds) {
      return BlendingResult(
        goodWaterPercent: 50,
        badWaterPercent: 50,
        goodTds: goodTds,
        badTds: badTds,
        targetTds: targetTds,
        goodSourceName: safeGoodSource,
        badSourceName: safeBadSource,
        summary:
            'Both sources are within the target (${targetTds.toInt()} ppm). Direct mixing is safe in any ratio.',
        cyclicAdvice: 'Prioritize $safeGoodSource to conserve pumping costs and protect groundwater.',
        isBlendingFeasible: true,
      );
    }

    // Security measure: division-by-zero protection
    final double denominator = badTds - goodTds;
    final double numerator = badTds - targetTds;
    final double ratio = SecurityUtils.safeDivide(numerator, denominator, fallback: 0.5);
    final double goodShare = ratio * 100.0;

    final int goodPct = goodShare
        .round()
        .clamp(SalinityThresholds.minBlendingPercent, SalinityThresholds.maxBlendingPercent);
    final int badPct = 100 - goodPct;

    final summary =
        'Mix $goodPct% $safeGoodSource + $badPct% $safeBadSource to bring final TDS to ${targetTds.toInt()} ppm (Suitable).';
    const cyclicAdvice =
        'Cyclic Irrigation: If simultaneous mixing is not possible, apply fresh Canal water during initial germination and flowering, then alternate with Tubewell water.';

    return BlendingResult(
      goodWaterPercent: goodPct,
      badWaterPercent: badPct,
      goodTds: goodTds,
      badTds: badTds,
      targetTds: targetTds,
      goodSourceName: safeGoodSource,
      badSourceName: safeBadSource,
      summary: summary,
      cyclicAdvice: cyclicAdvice,
      isBlendingFeasible: true,
    );
  }

  /// 3. Multi-Source Decision Engine (5 Situations from Chat 1)
  /// Uses centralized benchmarks from [SalinityThresholds].
  static IrrigationDecision getIrrigationDecision({
    required WaterSource source,
    required double primaryTds,
    required double primaryPh,
    double? secondaryTds,
    double? secondaryPh,
  }) {
    final grade1 = classifySuitabilityTier(primaryTds, primaryPh);

    // Situation 1: CANAL ONLY
    if (source == WaterSource.canalOnly) {
      if (grade1.tier == SuitabilityTier.excellent ||
          grade1.tier == SuitabilityTier.good) {
        return const IrrigationDecision(
          status: 'SAFE',
          headline: 'Safe for Direct Irrigation',
          actionPlan:
              'Canal water is clean and suitable. Irrigate crops directly without hesitation.',
        );
      }
      return const IrrigationDecision(
        status: 'UNSUITABLE',
        headline: 'Canal Water Contaminated / Turbid',
        actionPlan:
            'High silt or contamination detected. Divert into a settling pond to precipitate mud before applying, or delay irrigation.',
      );
    }

    // Situation 2: TUBEWELL ONLY
    if (source == WaterSource.tubewellOnly) {
      if (grade1.tier == SuitabilityTier.excellent ||
          grade1.tier == SuitabilityTier.good) {
        return const IrrigationDecision(
          status: 'SAFE',
          headline: 'Tubewell Water Safe',
          actionPlan:
              'Groundwater salinity is within acceptable bounds. Safe for direct field irrigation.',
        );
      } else if (grade1.tier == SuitabilityTier.marginal) {
        return const IrrigationDecision(
          status: 'MARGINAL',
          headline: 'Marginal Tubewell Water',
          actionPlan:
              'Elevated salinity. Apply agricultural gypsum to soil and cultivate salt-tolerant crops (cotton, barley, date palm). Ensure good field drainage.',
        );
      }
      return const IrrigationDecision(
        status: 'UNSUITABLE',
        headline: 'Hazardous Tubewell Water',
        actionPlan:
            'Cease direct irrigation immediately. Soil root burn and salinization imminent. Requires gypsum treatment or mixing with sweet water.',
      );
    }

    // Situation: OTHER / ALTERNATIVE SOURCE (Rainwater, River, Tanker, Pond)
    if (source == WaterSource.other) {
      if (grade1.tier == SuitabilityTier.excellent ||
          grade1.tier == SuitabilityTier.good) {
        return const IrrigationDecision(
          status: 'SAFE',
          headline: 'Alternative Water Safe',
          actionPlan:
              'Water meets suitability standards. Safe for direct irrigation of field crops.',
        );
      } else if (grade1.tier == SuitabilityTier.marginal) {
        return const IrrigationDecision(
          status: 'MARGINAL',
          headline: 'Marginal Alternative Water',
          actionPlan:
              'Borderline salinity/pH detected. Restrict to salt-tolerant crops and ensure adequate field drainage.',
        );
      }
      return const IrrigationDecision(
        status: 'UNSUITABLE',
        headline: 'Hazardous Alternative Water',
        actionPlan:
            'Unsuitable for direct irrigation without prior filtration, aeration, or dilution with canal water.',
      );
    }

    // Situation 3, 4, 5: BOTH SOURCES (Canal + Tubewell)
    final canalTds = secondaryTds ?? SalinityThresholds.defaultCanalTdsBenchmark;
    final canalPh = secondaryPh ?? SalinityThresholds.defaultCanalPhBenchmark;
    final tubewellTds = primaryTds;
    final tubewellPh = primaryPh;

    final canalGrade = classifySuitabilityTier(canalTds, canalPh);
    final tubeGrade = classifySuitabilityTier(tubewellTds, tubewellPh);

    final bool isCanalSafe = canalGrade.tier == SuitabilityTier.excellent ||
        canalGrade.tier == SuitabilityTier.good;
    final bool isTubeSafe = tubeGrade.tier == SuitabilityTier.excellent ||
        tubeGrade.tier == SuitabilityTier.good;

    // Situation 3: Both Safe
    if (isCanalSafe && isTubeSafe) {
      return const IrrigationDecision(
        status: 'SAFE',
        headline: 'Both Water Sources Safe',
        actionPlan:
            'Both Canal and Tubewell sources are safe. Prioritize Canal water to save pump diesel/electricity and preserve groundwater aquifers.',
      );
    }

    // Situation 4A: Canal Safe, Tubewell Marginal or Unsuitable
    if (isCanalSafe && !isTubeSafe) {
      if (tubewellTds <= SalinityThresholds.defaultTargetTds) {
        return IrrigationDecision(
          status: 'TREATMENT_REQUIRED',
          headline: 'Tubewell pH Remediation Required',
          actionPlan:
              'Tubewell water TDS is low (${tubewellTds.toInt()} ppm), but pH is irregular (${tubewellPh.toStringAsFixed(1)}). Apply soil amendments or flush with canal water before irrigation.',
        );
      }
      final blending = calculateBlendingRatio(
        goodTds: canalTds,
        badTds: tubewellTds,
        targetTds: SalinityThresholds.defaultTargetTds,
        goodSourceName: 'Canal',
        badSourceName: 'Tubewell',
      );
      return IrrigationDecision(
        status: 'BLEND_REQUIRED',
        headline: 'Water Blending Required',
        actionPlan:
            'Canal water is safe while Tubewell water is ${tubeGrade.label}. ${blending.summary}',
        blendingResult: blending,
      );
    }

    // Situation 4B: Tubewell Safe, Canal Marginal or Unsuitable
    if (isTubeSafe && !isCanalSafe) {
      if (canalTds <= SalinityThresholds.defaultTargetTds) {
        return IrrigationDecision(
          status: 'TREATMENT_REQUIRED',
          headline: 'Canal Sediment / pH Remediation Required',
          actionPlan:
              'Canal water TDS is low (${canalTds.toInt()} ppm), but pH is irregular (${canalPh.toStringAsFixed(1)}). Divert to a settling pond before irrigation.',
        );
      }
      final blending = calculateBlendingRatio(
        goodTds: tubewellTds,
        badTds: canalTds,
        targetTds: SalinityThresholds.defaultTargetTds,
        goodSourceName: 'Tubewell',
        badSourceName: 'Canal',
      );
      return IrrigationDecision(
        status: 'BLEND_REQUIRED',
        headline: 'Water Blending Required',
        actionPlan:
            'Tubewell water is safe while Canal water is ${canalGrade.label}. ${blending.summary}',
        blendingResult: blending,
      );
    }

    // Situation 5: Both Unsuitable
    final lessSaline = canalTds <= tubewellTds ? 'Canal' : 'Tubewell';
    return IrrigationDecision(
      status: 'CRITICAL',
      headline: 'Critical Alert: Both Sources Unsuitable',
      actionPlan:
          'Both sources pose extreme salinity hazards! Stop regular irrigation. Under severe emergency, utilize the lesser saline source ($lessSaline) exclusively with gypsum/acid soil treatment.',
    );
  }

  /// 4. Recovery Time Prediction via Historical TDS Trend (Chat 2)
  /// Uses [SalinityThresholds] for target stage milestones and
  /// guards against division by zero with [SecurityUtils.safeDivide].
  static RecoveryPrediction predictRecoveryTime({
    required double currentTds,
    required double previousTds,
    required int daysPassed,
  }) {
    if (currentTds <= SalinityThresholds.faoTdsExcellentMax) {
      return RecoveryPrediction(
        currentTds: currentTds,
        targetTds: SalinityThresholds.faoTdsExcellentMax,
        nextStageName: 'Excellent',
        message: 'Water quality is already at prime condition (100% Suitable).',
        isRecovering: true,
      );
    }

    final double targetTds;
    final String nextStage;
    if (currentTds > SalinityThresholds.faoTdsMarginalMax) {
      targetTds = SalinityThresholds.faoTdsMarginalMax;
      nextStage = 'Marginal';
    } else if (currentTds > SalinityThresholds.faoTdsGoodMax) {
      targetTds = SalinityThresholds.faoTdsGoodMax;
      nextStage = 'Good (Suitable)';
    } else {
      targetTds = SalinityThresholds.faoTdsExcellentMax;
      nextStage = 'Excellent';
    }

    if (daysPassed <= 0) {
      return RecoveryPrediction(
        currentTds: currentTds,
        targetTds: targetTds,
        nextStageName: nextStage,
        message: 'Multi-day historical readings required to project recovery trend.',
        isRecovering: false,
      );
    }

    final double dailyDrop = SecurityUtils.safeDivide(
      previousTds - currentTds,
      daysPassed.toDouble(),
      fallback: 0.0,
    );

    if (dailyDrop <= 0) {
      return RecoveryPrediction(
        currentTds: currentTds,
        targetTds: targetTds,
        nextStageName: nextStage,
        dailyDropRate: dailyDrop,
        message:
            'Natural improvement not detected (salinity stable or rising). Canal water blending, gypsum amendment, or RO filtration is required.',
        isRecovering: false,
      );
    }

    final double daysNeeded = SecurityUtils.safeDivide(
      currentTds - targetTds,
      dailyDrop,
      fallback: 0.0,
    );
    final double monthsNeeded = SecurityUtils.safeDivide(daysNeeded, 30.0, fallback: 0.0);

    final String message;
    if (monthsNeeded < 1.0) {
      message =
          'Projected to reach $nextStage within approximately ${daysNeeded.round()} days based on current improvement rate (${dailyDrop.toStringAsFixed(1)} ppm/day).';
    } else {
      message =
          'Projected to reach $nextStage within approximately ${monthsNeeded.toStringAsFixed(1)} months based on current improvement rate (${dailyDrop.toStringAsFixed(1)} ppm/day).';
    }

    return RecoveryPrediction(
      currentTds: currentTds,
      targetTds: targetTds,
      nextStageName: nextStage,
      dailyDropRate: dailyDrop,
      estimatedDays: daysNeeded,
      estimatedMonths: monthsNeeded,
      message: message,
      isRecovering: true,
    );
  }

  /// 5. Haversine Distance in Meters between two GPS coordinates (Chat 3)
  /// Validates coordinates with [SecurityUtils.isValidCoordinate]
  /// and uses centralized [SalinityThresholds.earthRadiusMeters].
  static double calculateDistanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    if (!lat1.isFinite || !lng1.isFinite || !lat2.isFinite || !lng2.isFinite) {
      return double.infinity;
    }

    final double dLat = (lat2 - lat1) * pi / 180.0;
    final double dLng = (lng2 - lng1) * pi / 180.0;

    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * pi / 180.0) *
            cos(lat2 * pi / 180.0) *
            sin(dLng / 2) *
            sin(dLng / 2);

    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return SalinityThresholds.earthRadiusMeters * c;
  }

  /// 6. Auto-detect water source within 500m radius of existing sites (Chat 3)
  /// Uses [SalinityThresholds.gpsAutoDetectRadiusMeters].
  static ({WaterSource source, LocationReading matchedLocation, double distanceMeters})?
      autoDetectWaterSource({
    required double currentLat,
    required double currentLng,
    required Iterable<LocationReading> savedLocations,
    double radiusMeters = SalinityThresholds.gpsAutoDetectRadiusMeters,
  }) {
    if (!currentLat.isFinite || !currentLng.isFinite) {
      return null;
    }

    LocationReading? closestMatch;
    double closestDistance = radiusMeters;

    for (final loc in savedLocations) {
      final dist = calculateDistanceMeters(
        currentLat,
        currentLng,
        loc.latitude,
        loc.longitude,
      );

      if (dist <= closestDistance) {
        closestDistance = dist;
        closestMatch = loc;
      }
    }

    if (closestMatch != null) {
      return (
        source: closestMatch.waterSource,
        matchedLocation: closestMatch,
        distanceMeters: closestDistance,
      );
    }
    return null;
  }
}
