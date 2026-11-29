import '../constants/salinity_thresholds.dart';

class SecurityUtils {
  /// Strip dangerous characters, script/html tags, control characters, and null bytes.
  /// Also clamps output string to [maxLength].
  static String sanitizeText(String? input, {int maxLength = SalinityThresholds.maxNoteLength}) {
    if (input == null) return '';
    
    // 1. Strip null bytes and non-printable control characters (except standard newline & tab)
    String sanitized = input.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), '');
    
    // 2. Strip potential HTML/Script tags to prevent injection when rendered
    sanitized = sanitized.replaceAll(RegExp(r'<[^>]*>', multiLine: true), '');
    
    // 3. Trim whitespace
    sanitized = sanitized.trim();
    
    // 4. Enforce strict character length limit
    if (sanitized.length > maxLength) {
      sanitized = sanitized.substring(0, maxLength);
    }
    
    return sanitized;
  }

  /// Validates whether GPS coordinates fall within valid Pakistan geofence and are finite
  static bool isValidCoordinate(double? lat, double? lng) {
    if (lat == null || lng == null) return false;
    if (!lat.isFinite || !lng.isFinite) return false;
    return lat >= SalinityThresholds.pakistanLatMin &&
        lat <= SalinityThresholds.pakistanLatMax &&
        lng >= SalinityThresholds.pakistanLngMin &&
        lng <= SalinityThresholds.pakistanLngMax;
  }

  /// Sanitizes GPS latitude/longitude against injection, NaN, and spoofed coordinates
  static ({double lat, double lng}) sanitizeCoordinates(double? rawLat, double? rawLng) {
    final valid = isValidCoordinate(rawLat, rawLng);
    if (!valid) {
      // Default to Sindh monitoring basin center
      return (lat: 25.37, lng: 68.31);
    }
    return (lat: rawLat!, lng: rawLng!);
  }

  /// Validates and sanitizes physical sensor readings (pH, EC, TDS, Temp)
  /// Protects against floating point NaN, Infinity, negative values, and sensor glitch attacks
  static double sanitizeNumeric(
    double? value, {
    required double min,
    required double max,
    required double defaultValue,
  }) {
    if (value == null || !value.isFinite) return defaultValue;
    return value.clamp(min, max);
  }

  /// Safe division that guards against division by zero, NaN, and Infinity
  static double safeDivide(
    double numerator,
    double denominator, {
    double fallback = 0.0,
  }) {
    if (!numerator.isFinite || !denominator.isFinite || denominator.abs() < 1e-9) {
      return fallback;
    }
    final result = numerator / denominator;
    return result.isFinite ? result : fallback;
  }
}
