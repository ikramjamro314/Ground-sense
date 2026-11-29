import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/core/constants/salinity_thresholds.dart';
import 'package:groundsense/core/utils/security_utils.dart';

void main() {
  group('SecurityUtils — Text Sanitization Tests', () {
    test('strips HTML and script tags to prevent injection', () {
      const malicious = '<script>alert("hack")</script><b>Plot #42</b>';
      final clean = SecurityUtils.sanitizeText(malicious);
      expect(clean, 'alert("hack")Plot #42');
      expect(clean.contains('<script>'), isFalse);
    });

    test('strips null bytes and non-printable control characters', () {
      const dirty = 'Sindh\x00Monitoring\x1FSite\x07';
      final clean = SecurityUtils.sanitizeText(dirty);
      expect(clean, 'SindhMonitoringSite');
    });

    test('enforces strict character length caps', () {
      final longText = 'A' * 300;
      final capped = SecurityUtils.sanitizeText(longText, maxLength: SalinityThresholds.maxSiteNameLength);
      expect(capped.length, SalinityThresholds.maxSiteNameLength);
    });

    test('handles null and whitespace safely', () {
      expect(SecurityUtils.sanitizeText(null), '');
      expect(SecurityUtils.sanitizeText('   '), '');
    });
  });

  group('SecurityUtils — GPS Coordinate Validation Tests', () {
    test('validates Pakistan regional coordinates correctly', () {
      expect(SecurityUtils.isValidCoordinate(25.37, 68.31), isTrue); // Sindh
      expect(SecurityUtils.isValidCoordinate(31.52, 74.35), isTrue); // Punjab
      expect(SecurityUtils.isValidCoordinate(51.50, -0.12), isFalse); // London (Out of bounds)
    });

    test('rejects NaN, Infinity, and null coordinates', () {
      expect(SecurityUtils.isValidCoordinate(double.nan, 68.31), isFalse);
      expect(SecurityUtils.isValidCoordinate(25.37, double.infinity), isFalse);
      expect(SecurityUtils.isValidCoordinate(null, 68.31), isFalse);
    });

    test('sanitizes coordinates and falls back to Sindh basin defaults on invalid input', () {
      final safeDefault = SecurityUtils.sanitizeCoordinates(double.nan, double.infinity);
      expect(safeDefault.lat, 25.37);
      expect(safeDefault.lng, 68.31);

      final validCoords = SecurityUtils.sanitizeCoordinates(26.1234, 68.5678);
      expect(validCoords.lat, 26.1234);
      expect(validCoords.lng, 68.5678);
    });
  });

  group('SecurityUtils — Numeric Validation & Safe Division Tests', () {
    test('sanitizes numeric bounds and clamps extremes', () {
      final clampedLow = SecurityUtils.sanitizeNumeric(
        -10.0,
        min: SalinityThresholds.phMin,
        max: SalinityThresholds.phMax,
        defaultValue: 7.0,
      );
      expect(clampedLow, SalinityThresholds.phMin);

      final clampedHigh = SecurityUtils.sanitizeNumeric(
        20.0,
        min: SalinityThresholds.phMin,
        max: SalinityThresholds.phMax,
        defaultValue: 7.0,
      );
      expect(clampedHigh, SalinityThresholds.phMax);
    });

    test('handles NaN and Infinity by returning defaultValue', () {
      final fromNan = SecurityUtils.sanitizeNumeric(
        double.nan,
        min: 0,
        max: 100,
        defaultValue: 50.0,
      );
      expect(fromNan, 50.0);

      final fromInf = SecurityUtils.sanitizeNumeric(
        double.infinity,
        min: 0,
        max: 100,
        defaultValue: 50.0,
      );
      expect(fromInf, 50.0);
    });

    test('safeDivide prevents division by zero and returns fallback', () {
      expect(SecurityUtils.safeDivide(100.0, 10.0), 10.0);
      expect(SecurityUtils.safeDivide(100.0, 0.0, fallback: 0.0), 0.0);
      expect(SecurityUtils.safeDivide(double.nan, 10.0, fallback: 1.0), 1.0);
    });
  });
}
