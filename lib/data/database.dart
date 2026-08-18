import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
// Enum types used by the generated companions live here; the generated file is
// a `part of` this one, so they must be in scope at this level.
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/data/converters.dart';
import 'package:musclelog/data/tables/exercises.dart';
import 'package:musclelog/data/tables/records.dart';
import 'package:musclelog/data/tables/routines.dart';
import 'package:musclelog/data/tables/workouts.dart';

part 'database.g.dart';

/// Indexes covering the queries the app leans on hardest.
///
/// The composite on [WorkoutSets] is what makes the inline "Last time: 80 × 10"
/// lookup cheap, and that lookup runs for every exercise on the active-workout
/// screen.
const _indexStatements = <String>[
  'CREATE INDEX IF NOT EXISTS idx_exercises_name ON exercises (name)',
  'CREATE INDEX IF NOT EXISTS idx_exercises_archived ON exercises (is_archived)',
  'CREATE INDEX IF NOT EXISTS idx_exercises_primary_muscle ON exercises (primary_muscle)',
  'CREATE INDEX IF NOT EXISTS idx_routine_exercises_routine ON routine_exercises (routine_id, sort_order)',
  'CREATE INDEX IF NOT EXISTS idx_workouts_started ON workouts (started_at DESC)',
  'CREATE INDEX IF NOT EXISTS idx_workouts_finished ON workouts (is_finished, started_at DESC)',
  'CREATE INDEX IF NOT EXISTS idx_workout_exercises_workout ON workout_exercises (workout_id, sort_order)',
  'CREATE INDEX IF NOT EXISTS idx_workout_exercises_exercise ON workout_exercises (exercise_id)',
  'CREATE INDEX IF NOT EXISTS idx_sets_workout_exercise ON workout_sets (workout_exercise_id, set_index)',
  'CREATE INDEX IF NOT EXISTS idx_records_exercise ON personal_records (exercise_id, record_type)',
  'CREATE INDEX IF NOT EXISTS idx_measurements_metric ON body_measurements (metric, measured_at DESC)',
];

@DriftDatabase(
  tables: [
    Exercises,
    Routines,
    RoutineExercises,
    Workouts,
    WorkoutExercises,
    WorkoutSets,
    PersonalRecords,
    BodyMeasurements,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'musclelog'));

  /// Throwaway in-memory database for tests.
  AppDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      for (final statement in _indexStatements) {
        await customStatement(statement);
      }
    },
    beforeOpen: (details) async {
      // Foreign keys are off by default in SQLite and have to be enabled per
      // connection, not once per database.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
