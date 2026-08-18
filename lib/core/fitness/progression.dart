import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/core/units/units.dart';

/// A set as it was actually performed, reduced to what the progression rule
/// needs to look at.
typedef PerformedSet = ({double? weightKg, int? reps, SetType type});

/// Why the rule landed on the weight it did. Drives the wording shown under
/// the suggestion, so the user can tell "you earned this" from "hold here".
enum ProgressionReason {
  /// Every working set met the rep target at the same load — add weight.
  earnedIncrease,

  /// The target was not met on at least one working set — repeat the load.
  repeatLoad,

  /// Working sets used different loads (a ramp, or a bad day), so there is no
  /// single load to progress. The heaviest working set is suggested instead.
  mixedLoads,

  /// The exercise has no meaningful load increment (bodyweight, bands), so the
  /// rule holds the load and the user progresses by reps.
  noLoadIncrement,
}

/// The suggestion shown as ghost text on the next session's first working set.
class ProgressionSuggestion {
  const ProgressionSuggestion({
    required this.weightKg,
    required this.targetReps,
    required this.reason,
  });

  final double weightKg;
  final int targetReps;
  final ProgressionReason reason;

  bool get isIncrease => reason == ProgressionReason.earnedIncrease;

  @override
  String toString() =>
      'ProgressionSuggestion($weightKg kg × $targetReps, $reason)';

  @override
  bool operator ==(Object other) =>
      other is ProgressionSuggestion &&
      other.weightKg == weightKg &&
      other.targetReps == targetReps &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(weightKg, targetReps, reason);
}

/// Double progression: hit the top of the rep range on every working set, then
/// add weight and start again at the bottom of the range.
///
/// [previousSets] are the sets from the most recent session containing this
/// exercise, in the order they were performed. Only [SetType.normal] sets are
/// considered — warm-ups, drop sets and failure sets record effort but do not
/// describe the prescribed work, so letting them vote would make the rule
/// erratic.
///
/// [targetReps] is resolved by the caller through the chain: the routine's
/// target rep maximum, else the exercise default, else the global setting.
///
/// [incrementKg] is the per-exercise override; when null the equipment default
/// from [defaultIncrementKg] applies.
///
/// Returns null when there is nothing to go on — no history, or a session with
/// no completed working sets carrying both a load and a rep count.
ProgressionSuggestion? suggestNextSet({
  required List<PerformedSet> previousSets,
  required int targetReps,
  required Equipment equipment,
  double? incrementKg,
}) {
  final working = previousSets
      .where((s) => s.type.isWorkingSet)
      .where((s) => s.weightKg != null && s.reps != null)
      .toList();
  if (working.isEmpty) return null;

  final weights = working.map((s) => s.weightKg!).toSet();
  final heaviest = weights.reduce((a, b) => a > b ? a : b);

  if (weights.length > 1) {
    return ProgressionSuggestion(
      weightKg: heaviest,
      targetReps: targetReps,
      reason: ProgressionReason.mixedLoads,
    );
  }

  final load = weights.single;
  final metTarget = working.every((s) => s.reps! >= targetReps);
  if (!metTarget) {
    return ProgressionSuggestion(
      weightKg: load,
      targetReps: targetReps,
      reason: ProgressionReason.repeatLoad,
    );
  }

  final increment = incrementKg ?? defaultIncrementKg(equipment);
  if (increment <= 0) {
    return ProgressionSuggestion(
      weightKg: load,
      targetReps: targetReps,
      reason: ProgressionReason.noLoadIncrement,
    );
  }

  return ProgressionSuggestion(
    weightKg: load + increment,
    targetReps: targetReps,
    reason: ProgressionReason.earnedIncrease,
  );
}
