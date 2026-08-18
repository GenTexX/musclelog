import 'package:flutter_test/flutter_test.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/core/units/units.dart';

void main() {
  group('weight conversion', () {
    test('kg is the identity', () {
      expect(WeightUnit.kg.fromKg(82.5), 82.5);
      expect(WeightUnit.kg.toKg(82.5), 82.5);
    });

    test('converts kg to lb using the exact international pound', () {
      expect(WeightUnit.lb.fromKg(100), closeTo(220.462262, 1e-6));
      expect(WeightUnit.lb.toKg(45), closeTo(20.4116567, 1e-6));
    });

    test('round-trips without drift at typical gym loads', () {
      for (final kg in [20.0, 42.5, 60.0, 82.5, 100.0, 142.5, 260.0]) {
        expect(WeightUnit.lb.toKg(WeightUnit.lb.fromKg(kg)), closeTo(kg, 1e-9));
      }
    });
  });

  group('length conversion', () {
    test('converts cm to inches', () {
      expect(LengthUnit.inch.fromCm(2.54), closeTo(1, 1e-12));
      expect(LengthUnit.inch.toCm(40), closeTo(101.6, 1e-12));
      expect(LengthUnit.cm.fromCm(91.4), 91.4);
    });
  });

  group('roundToStep', () {
    test('rounds to the nearest multiple', () {
      expect(roundToStep(81.3, 2.5), closeTo(82.5, 1e-9));
      expect(roundToStep(81.0, 2.5), closeTo(80.0, 1e-9));
      expect(roundToStep(83.75, 1.25), closeTo(83.75, 1e-9));
    });

    test('leaves the value alone when there is no step', () {
      expect(roundToStep(81.3, 0), 81.3);
      expect(roundToStep(81.3, -1), 81.3);
    });
  });

  group('increments', () {
    test('bodyweight and bands have no load increment', () {
      expect(defaultIncrementKg(Equipment.bodyweight), 0);
      expect(defaultIncrementKg(Equipment.band), 0);
    });

    test('barbells move in 2.5 kg, machines in 5 kg', () {
      expect(defaultIncrementKg(Equipment.barbell), 2.5);
      expect(defaultIncrementKg(Equipment.machine), 5.0);
    });
  });

  group('formatting', () {
    test('drops trailing zeros but keeps real decimals', () {
      expect(formatDecimal(80.0), '80');
      expect(formatDecimal(82.5), '82.5');
      expect(formatDecimal(83.75), '83.75');
      expect(formatDecimal(-0.001), '0');
    });

    test('formats weights in the display unit', () {
      expect(formatWeight(80, WeightUnit.kg), '80 kg');
      expect(formatWeight(100, WeightUnit.lb, maxDecimals: 1), '220.5 lb');
      expect(formatWeight(80, WeightUnit.kg, withSymbol: false), '80');
    });

    test('formats lengths in the display unit', () {
      expect(formatLength(91.4, LengthUnit.cm), '91.4 cm');
      expect(formatLength(101.6, LengthUnit.inch), '40 in');
    });

    test('formats durations as M:SS and H:MM:SS', () {
      expect(formatDuration(const Duration(seconds: 45)), '0:45');
      expect(formatDuration(const Duration(seconds: 90)), '1:30');
      expect(formatDuration(const Duration(minutes: 63)), '1:03:00');
      expect(formatDuration(const Duration(seconds: -5)), '-0:05');
    });
  });

  group('set volume', () {
    test('multiplies weight by reps', () {
      expect(setVolumeKg(weightKg: 80, reps: 8), 640);
    });

    test('is zero when either side is missing or negative', () {
      expect(setVolumeKg(weightKg: null, reps: 8), 0);
      expect(setVolumeKg(weightKg: 80, reps: null), 0);
      expect(setVolumeKg(weightKg: -80, reps: 8), 0);
    });
  });
}
