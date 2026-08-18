import 'package:drift/drift.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/data/converters.dart';
import 'package:musclelog/data/tables/exercises.dart';
import 'package:musclelog/data/tables/workouts.dart';

/// Detected personal records.
///
/// Entirely derived from [WorkoutSets]: a full rebuild must always reproduce
/// this table exactly, which is why it is excluded from backups and recomputed
/// on import (`docs/data-model.md`).
class PersonalRecords extends Table {
  TextColumn get id => text()();
  TextColumn get exerciseId =>
      text().references(Exercises, #id, onDelete: KeyAction.cascade)();
  TextColumn get recordType => textEnum<PersonalRecordType>()();
  RealColumn get value => real()();

  /// The qualifying dimension for records that need one — for
  /// [PersonalRecordType.maxRepsAtWeight] this is the weight in kilograms.
  RealColumn get secondaryValue => real().nullable()();

  TextColumn get setId => text().nullable()();
  TextColumn get workoutId =>
      text().references(Workouts, #id, onDelete: KeyAction.cascade)();
  IntColumn get achievedAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Body weight and tape measurements. One row per metric per reading, so daily
/// body weight and monthly tape work coexist without empty columns.
class BodyMeasurements extends Table {
  TextColumn get id => text()();
  TextColumn get metric => textEnum<BodyMetric>()();

  /// Kilograms for body weight, percent for body fat, centimetres otherwise.
  RealColumn get value => real()();
  IntColumn get measuredAt => integer().map(const UtcDateTimeConverter())();
  TextColumn get notes => text().nullable()();
  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// Untyped key-value settings, read through the typed accessors in
/// `SettingsRepository`.
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
