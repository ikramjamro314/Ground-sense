import '../../data/models/location_reading.dart';
import '../constants/salinity_thresholds.dart';
import 'security_utils.dart';

/// Classify water quality using Pakistan WAPDA/PCRWR + FAO/WHO guidelines.
/// Parameters:
///   ec    — Electrical Conductivity in mS/cm
///   ph    — pH value (0–14)
///   tds   — Total Dissolved Solids in mg/L (ppm); if null, EC is used exclusively
///   temp  — Water temperature in °C; if null, temperature is excluded from classification
SalinityStatus classifyReading(
  double ec,
  double ph, {
  double? tds,
  double? temp,
}) {
  // Security measure: validate numeric inputs against NaN / Infinity / Fault
  final double safeEc = SecurityUtils.sanitizeNumeric(
    ec,
    min: SalinityThresholds.ecMin,
    max: SalinityThresholds.ecMax,
    defaultValue: SalinityThresholds.ecSuitableMax,
  );
  final double safePh = SecurityUtils.sanitizeNumeric(
    ph,
    min: SalinityThresholds.phMin,
    max: SalinityThresholds.phMax,
    defaultValue: SalinityThresholds.defaultCanalPhBenchmark,
  );

  // --- pH classification ---
  final bool phUnsuitable =
      safePh < SalinityThresholds.phMarginalLow || safePh > SalinityThresholds.phMarginalHigh;
  final bool phMarginal = !phUnsuitable &&
      (safePh < SalinityThresholds.phSuitableMin || safePh > SalinityThresholds.phSuitableMax);

  // --- EC classification ---
  final bool ecUnsuitable = safeEc >= SalinityThresholds.ecMarginalMax;
  final bool ecMarginal = !ecUnsuitable && safeEc >= SalinityThresholds.ecSuitableMax;

  // --- TDS classification (if provided; supplements EC for salinity decision) ---
  bool tdsUnsuitable = false;
  bool tdsMarginal = false;
  if (tds != null && tds.isFinite) {
    final double safeTds = tds.clamp(SalinityThresholds.tdsMin, SalinityThresholds.tdsMax);
    tdsUnsuitable = safeTds > SalinityThresholds.tdsMarginalMax;
    tdsMarginal = !tdsUnsuitable && safeTds >= SalinityThresholds.tdsSuitableMax;
  }

  // --- Temperature classification (if provided) ---
  bool tempUnsuitable = false;
  bool tempMarginal = false;
  if (temp != null && temp.isFinite) {
    final double safeTemp = temp.clamp(SalinityThresholds.tempMin, SalinityThresholds.tempMax);
    tempUnsuitable =
        safeTemp < SalinityThresholds.tempMarginalMin || safeTemp > SalinityThresholds.tempMarginalMax;
    tempMarginal = !tempUnsuitable &&
        (safeTemp < SalinityThresholds.tempSuitableMin || safeTemp > SalinityThresholds.tempSuitableMax);
  }

  // Combined: worst status wins
  if (phUnsuitable || ecUnsuitable || tdsUnsuitable || tempUnsuitable) {
    return SalinityStatus.unsuitable;
  }
  if (phMarginal || ecMarginal || tdsMarginal || tempMarginal) {
    return SalinityStatus.marginal;
  }
  return SalinityStatus.suitable;
}
