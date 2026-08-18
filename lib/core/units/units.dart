import 'dart:math' as math;

import 'package:musclelog/core/domain/enums.dart';

/// Unit handling.
///
/// Weights are stored canonically in kilograms and lengths in centimetres
/// (`docs/decisions.md` D3). Nothing outside this file should convert units,
/// and nothing inside the data layer should ever see a pound.
enum WeightUnit {
  kg('kg'),
  lb('lb');

  const WeightUnit(this.symbol);
  final String symbol;

  static WeightUnit? tryParse(String value) =>
      WeightUnit.values.where((u) => u.name == value).firstOrNull;
}

enum LengthUnit {
  cm('cm'),
  inch('in');

  const LengthUnit(this.symbol);
  final String symbol;

  static LengthUnit? tryParse(String value) =>
      LengthUnit.values.where((u) => u.name == value).firstOrNull;
}

const double _kgPerLb = 0.45359237;
const double _cmPerInch = 2.54;

extension WeightUnitConversion on WeightUnit {
  /// Converts a canonical kilogram value into this unit for display.
  double fromKg(double kg) => switch (this) {
    WeightUnit.kg => kg,
    WeightUnit.lb => kg / _kgPerLb,
  };

  /// Converts a value the user typed in this unit back to canonical kilograms.
  double toKg(double value) => switch (this) {
    WeightUnit.kg => value,
    WeightUnit.lb => value * _kgPerLb,
  };

  /// The smallest change worth offering in this unit — the granularity of the
  /// stepper buttons and of rounded progression suggestions.
  ///
  /// 1.25 kg is a pair of the smallest plates found in most gyms; 2.5 lb is the
  /// imperial equivalent.
  double get displayStep => switch (this) {
    WeightUnit.kg => 1.25,
    WeightUnit.lb => 2.5,
  };
}

extension LengthUnitConversion on LengthUnit {
  double fromCm(double cm) => switch (this) {
    LengthUnit.cm => cm,
    LengthUnit.inch => cm / _cmPerInch,
  };

  double toCm(double value) => switch (this) {
    LengthUnit.cm => value,
    LengthUnit.inch => value * _cmPerInch,
  };
}

/// Rounds [value] to the nearest multiple of [step].
///
/// A [step] of zero or less returns [value] untouched, so callers do not have
/// to special-case equipment with no meaningful increment.
double roundToStep(double value, double step) {
  if (step <= 0) return value;
  return (value / step).roundToDouble() * step;
}

/// The default weight jump for a progression suggestion, per equipment type.
///
/// Bodyweight and band work have no meaningful load increment, so they return
/// zero and the progression rule leaves the load alone (see
/// [progression.suggestNextWeightKg]).
double defaultIncrementKg(Equipment equipment) => switch (equipment) {
  Equipment.barbell => 2.5,
  Equipment.smithMachine => 2.5,
  Equipment.dumbbell => 2.0,
  Equipment.kettlebell => 4.0,
  Equipment.machine => 5.0,
  Equipment.cable => 2.5,
  Equipment.bodyweight => 0.0,
  Equipment.band => 0.0,
  Equipment.other => 2.5,
};

/// Formats a number with at most [maxDecimals] decimal places, dropping
/// trailing zeros so 80.0 reads as "80" while 82.5 stays "82.5".
String formatDecimal(double value, {int maxDecimals = 2}) {
  if (!value.isFinite) return '—';
  final fixed = value.toStringAsFixed(maxDecimals);
  if (!fixed.contains('.')) return fixed;
  final trimmed = fixed
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
  // "-0" is a real possibility for tiny negative values after rounding.
  return trimmed == '-0' ? '0' : trimmed;
}

/// Formats a canonical kilogram value for display, e.g. `82.5 kg` or `180 lb`.
String formatWeight(
  double kg,
  WeightUnit unit, {
  bool withSymbol = true,
  int maxDecimals = 2,
}) {
  final text = formatDecimal(unit.fromKg(kg), maxDecimals: maxDecimals);
  return withSymbol ? '$text ${unit.symbol}' : text;
}

/// Formats a canonical centimetre value for display.
String formatLength(
  double cm,
  LengthUnit unit, {
  bool withSymbol = true,
  int maxDecimals = 1,
}) {
  final text = formatDecimal(unit.fromCm(cm), maxDecimals: maxDecimals);
  return withSymbol ? '$text ${unit.symbol}' : text;
}

/// Formats a duration as `M:SS`, or `H:MM:SS` once it passes an hour.
///
/// Used for both the rest timer and the workout elapsed clock, so it has to
/// stay stable and monospace-friendly.
String formatDuration(Duration duration) {
  final total = duration.inSeconds.abs();
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  final sign = duration.isNegative ? '-' : '';
  String two(int n) => n.toString().padLeft(2, '0');
  if (hours > 0) return '$sign$hours:${two(minutes)}:${two(seconds)}';
  return '$sign$minutes:${two(seconds)}';
}

/// Total volume in kilograms for a single set: weight × reps.
///
/// Returns zero when either value is missing, so bodyweight sets logged without
/// a load do not poison volume totals with nulls.
double setVolumeKg({double? weightKg, int? reps}) {
  if (weightKg == null || reps == null) return 0;
  return math.max(0.0, weightKg) * math.max(0, reps);
}
