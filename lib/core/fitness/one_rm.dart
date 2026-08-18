import 'package:musclelog/core/domain/enums.dart';

/// Estimated one-rep-max formulas.
///
/// Only raw weight and reps are ever stored, so changing the formula setting
/// retroactively recomputes every chart and every 1RM record — nothing needs
/// migrating (`docs/data-model.md`).
enum OneRepMaxFormula {
  epley,
  brzycki;

  String get label => switch (this) {
    OneRepMaxFormula.epley => 'Epley',
    OneRepMaxFormula.brzycki => 'Brzycki',
  };

  static OneRepMaxFormula? tryParse(String value) =>
      OneRepMaxFormula.values.where((f) => f.name == value).firstOrNull;
}

/// Brzycki divides by `37 - reps`, so it blows up at 37 and goes negative
/// beyond it. Both formulas are extrapolations that stop meaning much at high
/// reps anyway, so estimates are refused above this cap rather than reported
/// as a confident number.
const int maxReliableReps = 30;

/// Estimates a one-rep max in kilograms from a completed set.
///
/// Returns null when the set cannot produce a meaningful estimate: no load, no
/// reps, or a rep count high enough that the formula is guesswork. A single rep
/// returns the lifted weight exactly, under either formula.
double? estimateOneRepMaxKg({
  required double? weightKg,
  required int? reps,
  OneRepMaxFormula formula = OneRepMaxFormula.epley,
}) {
  if (weightKg == null || reps == null) return null;
  if (weightKg <= 0 || reps <= 0) return null;
  if (reps > maxReliableReps) return null;
  if (reps == 1) return weightKg;

  return switch (formula) {
    OneRepMaxFormula.epley => weightKg * (1 + reps / 30),
    OneRepMaxFormula.brzycki => weightKg * 36 / (37 - reps),
  };
}

/// The best estimated 1RM across a group of sets, ignoring sets that do not
/// count toward records (warm-ups) and sets that cannot be estimated.
double? bestEstimatedOneRepMaxKg(
  Iterable<({double? weightKg, int? reps, SetType type})> sets, {
  OneRepMaxFormula formula = OneRepMaxFormula.epley,
}) {
  double? best;
  for (final set in sets) {
    if (!set.type.countsTowardRecords) continue;
    final estimate = estimateOneRepMaxKg(
      weightKg: set.weightKg,
      reps: set.reps,
      formula: formula,
    );
    if (estimate == null) continue;
    if (best == null || estimate > best) best = estimate;
  }
  return best;
}
