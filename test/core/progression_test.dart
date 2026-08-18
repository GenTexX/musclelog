import 'package:flutter_test/flutter_test.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/core/fitness/progression.dart';

PerformedSet set(double? weight, int? reps, [SetType type = SetType.normal]) =>
    (weightKg: weight, reps: reps, type: type);

void main() {
  group('suggestNextSet', () {
    test('adds the increment when every working set hit the target', () {
      // The example from the brief: 3×10 @ 70 kg → suggest 72.5 kg.
      final suggestion = suggestNextSet(
        previousSets: [set(70, 10), set(70, 10), set(70, 10)],
        targetReps: 10,
        equipment: Equipment.barbell,
      );

      expect(suggestion!.weightKg, closeTo(72.5, 1e-9));
      expect(suggestion.targetReps, 10);
      expect(suggestion.reason, ProgressionReason.earnedIncrease);
      expect(suggestion.isIncrease, isTrue);
    });

    test('counts beating the target as hitting it', () {
      final suggestion = suggestNextSet(
        previousSets: [set(70, 12), set(70, 11), set(70, 10)],
        targetReps: 10,
        equipment: Equipment.barbell,
      );
      expect(suggestion!.reason, ProgressionReason.earnedIncrease);
    });

    test('repeats the load when a single set fell short', () {
      final suggestion = suggestNextSet(
        previousSets: [set(70, 10), set(70, 10), set(70, 9)],
        targetReps: 10,
        equipment: Equipment.barbell,
      );

      expect(suggestion!.weightKg, 70);
      expect(suggestion.reason, ProgressionReason.repeatLoad);
      expect(suggestion.isIncrease, isFalse);
    });

    test('uses the per-equipment increment', () {
      double? suggest(Equipment equipment) => suggestNextSet(
        previousSets: [set(50, 10)],
        targetReps: 10,
        equipment: equipment,
      )?.weightKg;

      expect(suggest(Equipment.barbell), closeTo(52.5, 1e-9));
      expect(suggest(Equipment.dumbbell), closeTo(52.0, 1e-9));
      expect(suggest(Equipment.machine), closeTo(55.0, 1e-9));
    });

    test('a per-exercise override beats the equipment default', () {
      final suggestion = suggestNextSet(
        previousSets: [set(50, 10)],
        targetReps: 10,
        equipment: Equipment.barbell,
        incrementKg: 1.0,
      );
      expect(suggestion!.weightKg, closeTo(51.0, 1e-9));
    });

    test('holds the load for equipment with no meaningful increment', () {
      final suggestion = suggestNextSet(
        previousSets: [set(0, 12), set(0, 12)],
        targetReps: 12,
        equipment: Equipment.bodyweight,
      );

      expect(suggestion!.weightKg, 0);
      expect(suggestion.reason, ProgressionReason.noLoadIncrement);
    });

    test('warm-ups never drag the suggestion down', () {
      final suggestion = suggestNextSet(
        previousSets: [
          set(40, 5, SetType.warmup),
          set(60, 3, SetType.warmup),
          set(70, 10),
          set(70, 10),
        ],
        targetReps: 10,
        equipment: Equipment.barbell,
      );

      expect(suggestion!.weightKg, closeTo(72.5, 1e-9));
      expect(suggestion.reason, ProgressionReason.earnedIncrease);
    });

    test('drop and failure sets do not vote', () {
      // The drop set is lighter and short of the target; if it counted, this
      // would read as a mixed-load session and stall the progression.
      final suggestion = suggestNextSet(
        previousSets: [set(70, 10), set(70, 10), set(50, 6, SetType.drop)],
        targetReps: 10,
        equipment: Equipment.barbell,
      );

      expect(suggestion!.weightKg, closeTo(72.5, 1e-9));
      expect(suggestion.reason, ProgressionReason.earnedIncrease);
    });

    test('falls back to the heaviest load when the session ramped', () {
      final suggestion = suggestNextSet(
        previousSets: [set(60, 10), set(70, 10), set(80, 10)],
        targetReps: 10,
        equipment: Equipment.barbell,
      );

      expect(suggestion!.weightKg, 80);
      expect(suggestion.reason, ProgressionReason.mixedLoads);
    });

    test('returns null when there is nothing to go on', () {
      expect(
        suggestNextSet(
          previousSets: const [],
          targetReps: 10,
          equipment: Equipment.barbell,
        ),
        isNull,
      );
      expect(
        suggestNextSet(
          previousSets: [set(60, 5, SetType.warmup)],
          targetReps: 10,
          equipment: Equipment.barbell,
        ),
        isNull,
        reason: 'a warm-up-only session says nothing about working weight',
      );
      expect(
        suggestNextSet(
          previousSets: [set(null, 10), set(70, null)],
          targetReps: 10,
          equipment: Equipment.barbell,
        ),
        isNull,
      );
    });
  });
}
