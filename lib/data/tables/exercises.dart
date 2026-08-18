import 'package:drift/drift.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/data/converters.dart';

/// The exercise catalogue: seeded entries and user-created ones share this
/// table, differing only in [seedKey] and [isCustom] (`docs/decisions.md` D6).
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get primaryMuscle => textEnum<MuscleGroup>()();
  TextColumn get secondaryMuscles => text()
      .map(const MuscleGroupListConverter())
      .withDefault(const Constant('[]'))();
  TextColumn get equipment => textEnum<Equipment>()();
  TextColumn get instructions => text().nullable()();

  /// Relative path inside the app documents directory. Kept relative because
  /// the absolute container path changes between installs on iOS.
  TextColumn get imagePath => text().nullable()();

  /// The persistent cue shown every time this exercise is logged —
  /// "Seat position 4". Distinct from a per-session note.
  TextColumn get notes => text().nullable()();

  IntColumn get defaultRestSeconds => integer().nullable()();
  RealColumn get incrementKg => real().nullable()();

  /// Stable identifier for seeded exercises; null for user-created ones.
  TextColumn get seedKey => text().nullable().unique()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();

  /// True once a user has edited a seeded exercise, which pins it against
  /// being refreshed by a later seed version.
  BoolColumn get isUserModified =>
      boolean().withDefault(const Constant(false))();

  /// Archived exercises disappear from pickers but keep all their history.
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}
