enum WaterSource {
  canalOnly,
  tubewellOnly,
  both,
  other;

  String get displayName {
    switch (this) {
      case WaterSource.canalOnly:
        return 'Canal Water';
      case WaterSource.tubewellOnly:
        return 'Tubewell Water';
      case WaterSource.both:
        return 'Both (Canal + Tubewell)';
      case WaterSource.other:
        return 'Other Source';
    }
  }

  String get shortName {
    switch (this) {
      case WaterSource.canalOnly:
        return 'Canal';
      case WaterSource.tubewellOnly:
        return 'Tubewell';
      case WaterSource.both:
        return 'Both Sources';
      case WaterSource.other:
        return 'Other';
    }
  }

  String get code {
    switch (this) {
      case WaterSource.canalOnly:
        return 'CANAL_ONLY';
      case WaterSource.tubewellOnly:
        return 'TUBEWELL_ONLY';
      case WaterSource.both:
        return 'BOTH';
      case WaterSource.other:
        return 'OTHER';
    }
  }

  static WaterSource fromCode(String? code) {
    if (code == null) return WaterSource.both;
    final upper = code.toUpperCase().trim();
    if (upper.contains('CANAL')) {
      return WaterSource.canalOnly;
    }
    if (upper.contains('TUBEWELL') ||
        upper.contains('WELL') ||
        upper.contains('BORE') ||
        upper.contains('PUMP')) {
      return WaterSource.tubewellOnly;
    }
    if (upper.contains('OTHER') ||
        upper.contains('RAIN') ||
        upper.contains('RIVER') ||
        upper.contains('STREAM') ||
        upper.contains('TANKER') ||
        upper.contains('POND') ||
        upper.contains('LAKE')) {
      return WaterSource.other;
    }
    return WaterSource.both;
  }
}
