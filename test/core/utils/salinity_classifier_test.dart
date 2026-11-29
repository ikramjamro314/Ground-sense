import 'package:flutter_test/flutter_test.dart';
import 'package:groundsense/core/utils/salinity_classifier.dart';
import 'package:groundsense/data/models/location_reading.dart';

void main() {
  group('classifyReading — EC + pH only (backward compat)', () {
    test('suitable when EC and pH are in suitable range', () {
      expect(classifyReading(0.9, 7.2), SalinityStatus.suitable);
      // ec=1.49 < 2.0 (new suitable max), ph=6.5 is exactly at suitable min
      expect(classifyReading(1.49, 6.5), SalinityStatus.suitable);
      expect(classifyReading(0.2, 8.0), SalinityStatus.suitable);
    });

    test('marginal when EC is marginal (2.0–3.4) but pH suitable', () {
      expect(classifyReading(2.0, 7.2), SalinityStatus.marginal);
      expect(classifyReading(3.3, 7.2), SalinityStatus.marginal);
    });

    test('marginal when pH is marginal but EC suitable', () {
      // pH 6.0–6.5 (marginal low band) with new phMarginalLow = 6.0
      expect(classifyReading(1.0, 6.4), SalinityStatus.marginal);
      expect(classifyReading(1.0, 8.2), SalinityStatus.marginal);
    });

    test('unsuitable when EC >= 3.4 (new threshold)', () {
      expect(classifyReading(3.4, 7.2), SalinityStatus.unsuitable);
      expect(classifyReading(4.0, 7.2), SalinityStatus.unsuitable);
    });

    test('unsuitable when pH is outside marginal bounds (< 6.0 or > 8.5)', () {
      expect(classifyReading(1.0, 5.9), SalinityStatus.unsuitable);
      expect(classifyReading(1.0, 8.51), SalinityStatus.unsuitable);
    });

    // Legacy test values adjusted for new thresholds:
    // Old: classifyReading(1.5, 7.2) → marginal (old suitableMax was 1.5)
    //      Still marginal with new threshold (ec=1.5 < 2.0 → suitable EC, pH fine → suitable)
    //      BUT: ec=1.5 < ecSuitableMax=2.0 → actually suitable now.
    test('ec=1.5 is now SUITABLE (threshold updated from 1.5 to 2.0)', () {
      expect(classifyReading(1.5, 7.2), SalinityStatus.suitable);
    });

    test('ec=1.9 is still suitable (below new 2.0 threshold)', () {
      expect(classifyReading(1.9, 7.2), SalinityStatus.suitable);
    });

    // Old unsuitable threshold was 3.0; now it is 3.4
    test('ec=3.0 is now MARGINAL (threshold updated from 3.0 to 3.4)', () {
      expect(classifyReading(3.0, 7.2), SalinityStatus.marginal);
    });
  });

  group('classifyReading — TDS parameter', () {
    test('suitable when TDS < 1000 ppm', () {
      expect(classifyReading(0.5, 7.0, tds: 999), SalinityStatus.suitable);
      expect(classifyReading(0.5, 7.0, tds: 500), SalinityStatus.suitable);
    });

    test('marginal when TDS is 1000–1700 ppm', () {
      expect(classifyReading(0.5, 7.0, tds: 1000), SalinityStatus.marginal);
      expect(classifyReading(0.5, 7.0, tds: 1500), SalinityStatus.marginal);
      expect(classifyReading(0.5, 7.0, tds: 1700), SalinityStatus.marginal);
    });

    test('unsuitable when TDS > 1700 ppm', () {
      expect(classifyReading(0.5, 7.0, tds: 1701), SalinityStatus.unsuitable);
      expect(classifyReading(0.5, 7.0, tds: 3000), SalinityStatus.unsuitable);
    });

    test('TDS unsuitable overrides good EC and pH', () {
      // ec=0.5 (suitable), ph=7.2 (suitable), tds=2000 (unsuitable)
      expect(classifyReading(0.5, 7.2, tds: 2000), SalinityStatus.unsuitable);
    });

    test('TDS marginal overrides good EC and pH', () {
      expect(classifyReading(0.5, 7.2, tds: 1200), SalinityStatus.marginal);
    });

    test('null TDS is ignored', () {
      expect(classifyReading(0.5, 7.2), SalinityStatus.suitable);
    });
  });

  group('classifyReading — Temperature parameter', () {
    test('suitable when temp is 15–35 °C', () {
      expect(classifyReading(0.5, 7.0, temp: 15), SalinityStatus.suitable);
      expect(classifyReading(0.5, 7.0, temp: 25), SalinityStatus.suitable);
      expect(classifyReading(0.5, 7.0, temp: 35), SalinityStatus.suitable);
    });

    test('marginal when temp is 10–15 or 35–40 °C', () {
      expect(classifyReading(0.5, 7.0, temp: 10), SalinityStatus.marginal);
      expect(classifyReading(0.5, 7.0, temp: 12), SalinityStatus.marginal);
      expect(classifyReading(0.5, 7.0, temp: 36), SalinityStatus.marginal);
      expect(classifyReading(0.5, 7.0, temp: 40), SalinityStatus.marginal);
    });

    test('unsuitable when temp < 10 or > 40 °C', () {
      expect(classifyReading(0.5, 7.0, temp: 9), SalinityStatus.unsuitable);
      expect(classifyReading(0.5, 7.0, temp: 41), SalinityStatus.unsuitable);
      expect(classifyReading(0.5, 7.0, temp: 0), SalinityStatus.unsuitable);
    });

    test('temp unsuitable overrides good EC and pH', () {
      expect(classifyReading(0.5, 7.2, temp: 50), SalinityStatus.unsuitable);
      expect(classifyReading(0.5, 7.2, temp: 5), SalinityStatus.unsuitable);
    });

    test('null temp is ignored (no contribution to classification)', () {
      expect(classifyReading(0.5, 7.2), SalinityStatus.suitable);
    });
  });

  group('classifyReading — combined worst-status logic', () {
    test('all suitable → suitable', () {
      expect(
        classifyReading(0.5, 7.0, tds: 500, temp: 25),
        SalinityStatus.suitable,
      );
    });

    test('one marginal param → marginal overall', () {
      // temp marginal, rest suitable
      expect(
        classifyReading(0.5, 7.0, tds: 500, temp: 12),
        SalinityStatus.marginal,
      );
      // TDS marginal, rest suitable
      expect(
        classifyReading(0.5, 7.0, tds: 1200, temp: 25),
        SalinityStatus.marginal,
      );
    });

    test('one unsuitable param → unsuitable overall (even if others suitable)', () {
      expect(
        classifyReading(0.5, 7.0, tds: 500, temp: 50),
        SalinityStatus.unsuitable,
      );
      expect(
        classifyReading(0.5, 7.0, tds: 2000, temp: 25),
        SalinityStatus.unsuitable,
      );
      // bad pH, good everything else
      expect(
        classifyReading(0.5, 5.0, tds: 500, temp: 25),
        SalinityStatus.unsuitable,
      );
    });

    test('unsuitable beats marginal when both present', () {
      // TDS marginal but temp unsuitable
      expect(
        classifyReading(0.5, 7.0, tds: 1200, temp: 50),
        SalinityStatus.unsuitable,
      );
    });
  });
}
