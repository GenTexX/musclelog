import 'package:drift/drift.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/data/converters.dart';
import 'package:musclelog/data/tables/exercises.dart';
import 'package:musclelog/data/tables/routines.dart';

/// A training session. An unfinished row is the session currently in progress;
/// there is at most one, and it is recovered when the app restarts.
class Workouts extends Table {
  TextColumn get id => text()();

  /// Provenance only — which routine this was started from, if any. Nulled out
  /// rather than cascading if that routine is later deleted.
  TextColumn get routineId => text().nullable().references(
    Routines,
    #id,
    onDelete: KeyAction.setNull,
  )();

  TextColumn get name => text().withLength(min: 1, max: 120)();
  IntColumn get startedAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get endedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  /// Elapsed training time in seconds, excluding any paused stretches. Stored
  /// rather than derived from the timestamps because the workout clock can be
  /// paused (`docs/data-model.md`).
  IntColumn get accumulatedSeconds =>
      integer().withDefault(const Constant(0))();

  /// Free text for the session — "Poor sleep today".
  TextColumn get notes => text().nullable()();
  BoolColumn get isFinished => boolean().withDefault(const Constant(false))();

  IntColumn get createdAt => integer().map(const UtcDateTimeConverter())();
  IntColumn get updatedAt => integer().map(const UtcDateTimeConverter())();

  @override
  Set<Column> get primaryKey => {id};
}

/// One exercise as performed within one workout. Rows are freely added and
/// removed mid-session; nothing locks a workout to the routine it came from.
class WorkoutExercises extends Table {
  TextColumn get id => text()();
  TextColumn get workoutId =>
      text().references(Workouts, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId =>
      text().references(Exercises, #id, onDelete: KeyAction.restrict)();
  IntColumn get sortOrder => integer()();

  /// A note for this session only, distinct from the persistent cue stored on
  /// the exercise itself.
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A single logged set. Weight is always kilograms.
class WorkoutSets extends Table {
  TextColumn get id => text()();
  TextColumn get workoutExerciseId =>
      text().references(WorkoutExercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get setIndex => integer()();

  /// Null for bodyweight work logged without added load.
  RealColumn get weightKg => real().nullable()();
  IntColumn get reps => integer().nullable()();
  TextColumn get setType =>
      textEnum<SetType>().withDefault(const Constant('normal'))();
  RealColumn get rpe => real().nullable()();

  /// The checkmark that starts the rest timer.
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get completedAt =>
      integer().map(const UtcDateTimeConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
