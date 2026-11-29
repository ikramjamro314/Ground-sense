class SalinityThresholds {
  // --- 1. EC in mS/cm (aligned with TDS: 1 mS/cm ≈ 500 ppm) ---
  static const double ecSuitableMax = 2.0; // 1000 ppm
  static const double ecMarginalMax = 3.4; // 1700 ppm

  // --- 2. pH ranges (WAPDA/PCRWR Pakistan + FAO/WHO) ---
  static const double phSuitableMin = 6.5;
  static const double phSuitableMax = 8.0;
  static const double phMarginalLow = 6.0;
  static const double phMarginalHigh = 8.5;

  // --- 3. TDS/Salinity in mg/L (ppm) ---
  static const double tdsSuitableMax = 1000.0;
  static const double tdsMarginalMax = 1700.0;

  // --- 4. Temperature in °C ---
  static const double tempSuitableMin = 15.0;
  static const double tempSuitableMax = 35.0;
  static const double tempMarginalMin = 10.0;
  static const double tempMarginalMax = 40.0;

  // --- 5. FAO 4-Tier Agricultural Quality Standards (Chat 2) ---
  static const double faoTdsExcellentMax = 450.0;
  static const double faoTdsGoodMax = 1000.0;
  static const double faoTdsMarginalMax = 2000.0;

  static const double faoPhExcellentMin = 6.5;
  static const double faoPhExcellentMax = 7.5;
  static const double faoPhGoodMin = 6.0;
  static const double faoPhGoodMax = 8.4;
  static const double faoPhMarginalLow = 5.5;
  static const double faoPhMarginalHigh = 9.0;

  // --- 6. Multi-Source Irrigation & Blending Constants (Chat 1) ---
  static const double defaultTargetTds = 1000.0;
  static const double defaultCanalTdsBenchmark = 300.0;
  static const double defaultCanalPhBenchmark = 7.2;
  static const double defaultTubewellTdsBenchmark = 2200.0;
  static const int minBlendingPercent = 1;
  static const int maxBlendingPercent = 99;

  // --- 7. GIS & Location Intelligence Constants (Chat 3 & 4) ---
  static const double gpsAutoDetectRadiusMeters = 500.0;
  static const double gisSalinityZoneRadiusMeters = 2000.0;
  static const double earthRadiusMeters = 6371000.0;

  // --- 8. Security & Geofence Bounds (Pakistan Regional Boundary matching RTDB rules) ---
  static const double pakistanLatMin = 23.5;
  static const double pakistanLatMax = 37.1;
  static const double pakistanLngMin = 60.8;
  static const double pakistanLngMax = 77.9;

  // --- 9. Physical Sensor Verification Bounds (Tamper & Fault Resistance) ---
  static const double phMin = 0.0;
  static const double phMax = 14.0;
  static const double ecMin = 0.0;
  static const double ecMax = 100.0;
  static const double tdsMin = 0.0;
  static const double tdsMax = 50000.0;
  static const double tempMin = -5.0;
  static const double tempMax = 60.0;
  static const int minValidTimestampSeconds = 1700000000;

  // --- 10. String Input Sanitization Length Limits ---
  static const int maxSiteNameLength = 60;
  static const int maxNoteLength = 250;
  static const int maxDeviceIdLength = 32;

  // --- 11. Human-Readable Status Labels ---
  static const String suitableLabel = 'Suitable';
  static const String marginalLabel = 'Marginal';
  static const String unsuitableLabel = 'Unsuitable';
}
