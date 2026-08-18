/// Domain enumerations shared by the data layer, the UI, and the export format.
///
/// The [name] of every value is written verbatim into the database and into
/// backup files, so renaming a value is a breaking change that needs a
/// migration in both places. Adding a value is safe.
library;

enum MuscleGroup {
  chest,
  lats,
  upperBack,
  lowerBack,
  traps,
  shoulders,
  biceps,
  triceps,
  forearms,
  quads,
  hamstrings,
  glutes,
  calves,
  abs,
  neck,
  fullBody;

  static MuscleGroup? tryParse(String value) =>
      MuscleGroup.values.where((m) => m.name == value).firstOrNull;
}

enum Equipment {
  barbell,
  dumbbell,
  machine,
  cable,
  bodyweight,
  kettlebell,
  band,
  smithMachine,
  other;

  static Equipment? tryParse(String value) =>
      Equipment.values.where((e) => e.name == value).firstOrNull;
}

/// How a logged set counts toward analysis.
///
/// See `docs/data-model.md`: warm-ups are excluded from volume, personal
/// records and progression; drop and failure sets count toward volume and
/// records but never drive a progression suggestion.
enum SetType {
  normal,
  warmup,
  drop,
  failure;

  /// Whether the set counts toward volume totals and personal records.
  bool get countsTowardRecords => this != SetType.warmup;

  /// Whether the set is part of the prescribed work that the progressive
  /// overload rule looks at.
  bool get isWorkingSet => this == SetType.normal;

  static SetType? tryParse(String value) =>
      SetType.values.where((t) => t.name == value).firstOrNull;
}

enum PersonalRecordType {
  maxWeight,
  maxEstimated1RM,
  maxRepsAtWeight,
  maxSetVolume,
  maxSessionVolume;

  static PersonalRecordType? tryParse(String value) =>
      PersonalRecordType.values.where((t) => t.name == value).firstOrNull;
}

/// A tracked body metric. [bodyWeight] is stored in kilograms, [bodyFatPercent]
/// as a percentage, and everything else in centimetres.
enum BodyMetric {
  bodyWeight,
  bodyFatPercent,
  neck,
  shoulders,
  chest,
  waist,
  hips,
  leftArm,
  rightArm,
  leftForearm,
  rightForearm,
  leftThigh,
  rightThigh,
  leftCalf,
  rightCalf;

  bool get isWeight => this == BodyMetric.bodyWeight;
  bool get isPercentage => this == BodyMetric.bodyFatPercent;
  bool get isLength => !isWeight && !isPercentage;

  static BodyMetric? tryParse(String value) =>
      BodyMetric.values.where((m) => m.name == value).firstOrNull;
}
