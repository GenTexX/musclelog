import 'package:flutter_test/flutter_test.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/core/fitness/one_rm.dart';

void main() {
  group('estimateOneRepMaxKg', () {
    test('a single rep is the lifted weight, under either formula', () {
      for (final formula in OneRepMaxFormula.values) {
        expect(
          estimateOneRepMaxKg(weightKg: 140, reps: 1, formula: formula),
          140,
          reason: '${formula.name} should not inflate a true single',
        );
      }
    });

    test('Epley matches the published formula', () {
      // 100 × 10 → 100 × (1 + 10/30) = 133.33
      expect(
        estimateOneRepMaxKg(weightKg: 100, reps: 10),
        closeTo(133.333333, 1e-6),
      );
      expect(
        estimateOneRepMaxKg(weightKg: 80, reps: 5),
        closeTo(93.333333, 1e-6),
      );
    });

    test('Brzycki matches the published formula', () {
      // 100 × 10 → 100 × 36 / 27 = 133.33
      expect(
        estimateOneRepMaxKg(
          weightKg: 100,
          reps: 10,
          formula: OneRepMaxFormula.brzycki,
        ),
        closeTo(133.333333, 1e-6),
      );
    });

    test('the two formulas cross at ten reps', () {
      // They agree exactly at 10. Below that Brzycki is the conservative one;
      // above it the ordering flips. Worth pinning, because switching the
      // formula setting can reorder a user's 1RM records.
      double epley(int reps) => estimateOneRepMaxKg(weightKg: 100, reps: reps)!;
      double brzycki(int reps) => estimateOneRepMaxKg(
        weightKg: 100,
        reps: reps,
        formula: OneRepMaxFormula.brzycki,
      )!;

      expect(brzycki(5), lessThan(epley(5)));
      expect(brzycki(10), closeTo(epley(10), 1e-9));
      expect(brzycki(20), greaterThan(epley(20)));
    });

    test('increases monotonically with reps at a fixed load', () {
      for (final formula in OneRepMaxFormula.values) {
        double? previous;
        for (var reps = 1; reps <= maxReliableReps; reps++) {
          final estimate = estimateOneRepMaxKg(
            weightKg: 100,
            reps: reps,
            formula: formula,
          )!;
          if (previous != null) {
            expect(
              estimate,
              greaterThan(previous),
              reason: '${formula.name} went backwards at $reps reps',
            );
          }
          previous = estimate;
        }
      }
    });

    test('refuses estimates it cannot stand behind', () {
      expect(estimateOneRepMaxKg(weightKg: null, reps: 8), isNull);
      expect(estimateOneRepMaxKg(weightKg: 80, reps: null), isNull);
      expect(estimateOneRepMaxKg(weightKg: 0, reps: 8), isNull);
      expect(estimateOneRepMaxKg(weightKg: 80, reps: 0), isNull);
      expect(estimateOneRepMaxKg(weightKg: 80, reps: -3), isNull);
    });

    test('refuses rep counts past the reliable range', () {
      expect(
        estimateOneRepMaxKg(weightKg: 60, reps: maxReliableReps),
        isNotNull,
      );
      expect(
        estimateOneRepMaxKg(weightKg: 60, reps: maxReliableReps + 1),
        isNull,
      );
      // Brzycki's denominator hits zero at 37 reps; the cap keeps it away.
      expect(
        estimateOneRepMaxKg(
          weightKg: 60,
          reps: 37,
          formula: OneRepMaxFormula.brzycki,
        ),
        isNull,
      );
    });
  });

  group('bestEstimatedOneRepMaxKg', () {
    test('picks the highest estimate across a group of sets', () {
      final best = bestEstimatedOneRepMaxKg([
        (weightKg: 100.0, reps: 5, type: SetType.normal),
        (weightKg: 110.0, reps: 3, type: SetType.normal),
        (weightKg: 90.0, reps: 8, type: SetType.normal),
      ]);
      // 110 × 3 → 121, 100 × 5 → 116.7, 90 × 8 → 114
      expect(best, closeTo(121, 1e-6));
    });

    test('ignores warm-ups even when they would score highest', () {
      final best = bestEstimatedOneRepMaxKg([
        (weightKg: 200.0, reps: 5, type: SetType.warmup),
        (weightKg: 100.0, reps: 5, type: SetType.normal),
      ]);
      expect(best, closeTo(116.666666, 1e-6));
    });

    test('counts drop and failure sets', () {
      final best = bestEstimatedOneRepMaxKg([
        (weightKg: 100.0, reps: 5, type: SetType.normal),
        (weightKg: 120.0, reps: 3, type: SetType.failure),
      ]);
      expect(best, closeTo(132, 1e-6));
    });

    test('returns null when nothing is estimable', () {
      expect(bestEstimatedOneRepMaxKg(const []), isNull);
      expect(
        bestEstimatedOneRepMaxKg([
          (weightKg: null, reps: 10, type: SetType.normal),
          (weightKg: 100.0, reps: null, type: SetType.normal),
        ]),
        isNull,
      );
    });
  });
}
