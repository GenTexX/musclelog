import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:sqlite3/common.dart' show SqliteException;
import 'package:flutter_test/flutter_test.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/data/database.dart';

void main() {
  late AppDatabase db;
  final now = DateTime.utc(2026, 8, 18, 9);

  setUp(() => db = AppDatabase.memory());
  tearDown(() => db.close());

  Future<String> insertExercise({String id = 'ex-1'}) async {
    await db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            id: id,
            name: 'Bench Press',
            primaryMuscle: MuscleGroup.chest,
            equipment: Equipment.barbell,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<String> insertWorkout({String id = 'w-1'}) async {
    await db
        .into(db.workouts)
        .insert(
          WorkoutsCompanion.insert(
            id: id,
            name: 'Push',
            startedAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return id;
  }

  Future<String> insertLoggedSet({
    required String workoutId,
    required String exerciseId,
    String workoutExerciseId = 'we-1',
    String setId = 's-1',
  }) async {
    await db
        .into(db.workoutExercises)
        .insert(
          WorkoutExercisesCompanion.insert(
            id: workoutExerciseId,
            workoutId: workoutId,
            exerciseId: exerciseId,
            sortOrder: 0,
          ),
        );
    await db
        .into(db.workoutSets)
        .insert(
          WorkoutSetsCompanion.insert(
            id: setId,
            workoutExerciseId: workoutExerciseId,
            setIndex: 0,
            weightKg: const Value(80),
            reps: const Value(8),
            isCompleted: const Value(true),
            completedAt: Value(now),
          ),
        );
    return setId;
  }

  test('enforces foreign keys', () async {
    // Off by default in SQLite and enabled per connection, so this is worth
    // asserting rather than assuming.
    await expectLater(
      db
          .into(db.workoutExercises)
          .insert(
            WorkoutExercisesCompanion.insert(
              id: 'we-orphan',
              workoutId: 'no-such-workout',
              exerciseId: 'no-such-exercise',
              sortOrder: 0,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('deleting a workout cascades to its exercises and sets', () async {
    final exerciseId = await insertExercise();
    final workoutId = await insertWorkout();
    await insertLoggedSet(workoutId: workoutId, exerciseId: exerciseId);

    await (db.delete(db.workouts)..where((t) => t.id.equals(workoutId))).go();

    expect(await db.select(db.workoutExercises).get(), isEmpty);
    expect(await db.select(db.workoutSets).get(), isEmpty);
    expect(await db.select(db.exercises).get(), hasLength(1));
  });

  test('refuses to delete an exercise that has logged history', () async {
    final exerciseId = await insertExercise();
    final workoutId = await insertWorkout();
    await insertLoggedSet(workoutId: workoutId, exerciseId: exerciseId);

    // Archiving is the supported way to retire an exercise; deleting one would
    // silently destroy past workouts.
    await expectLater(
      (db.delete(db.exercises)..where((t) => t.id.equals(exerciseId))).go(),
      throwsA(isA<SqliteException>()),
    );
  });

  test('deleting a routine nulls the workouts that came from it', () async {
    final exerciseId = await insertExercise();
    await db
        .into(db.routines)
        .insert(
          RoutinesCompanion.insert(
            id: 'r-1',
            name: 'Push',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db
        .into(db.routineExercises)
        .insert(
          RoutineExercisesCompanion.insert(
            id: 're-1',
            routineId: 'r-1',
            exerciseId: exerciseId,
            sortOrder: 0,
          ),
        );
    await db
        .into(db.workouts)
        .insert(
          WorkoutsCompanion.insert(
            id: 'w-1',
            routineId: const Value('r-1'),
            name: 'Push',
            startedAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );

    await (db.delete(db.routines)..where((t) => t.id.equals('r-1'))).go();

    final workout = await db.select(db.workouts).getSingle();
    expect(
      workout.routineId,
      isNull,
      reason: 'history survives its template being deleted',
    );
    expect(await db.select(db.routineExercises).get(), isEmpty);
  });

  test('seed keys are unique', () async {
    await db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            id: 'a',
            name: 'A',
            primaryMuscle: MuscleGroup.chest,
            equipment: Equipment.barbell,
            seedKey: const Value('bench'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    await expectLater(
      db
          .into(db.exercises)
          .insert(
            ExercisesCompanion.insert(
              id: 'b',
              name: 'B',
              primaryMuscle: MuscleGroup.chest,
              equipment: Equipment.barbell,
              seedKey: const Value('bench'),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('round-trips enums, muscle lists and UTC timestamps', () async {
    await db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            id: 'ex-1',
            name: 'Bench Press',
            primaryMuscle: MuscleGroup.chest,
            secondaryMuscles: const Value([
              MuscleGroup.triceps,
              MuscleGroup.shoulders,
            ]),
            equipment: Equipment.barbell,
            createdAt: now,
            updatedAt: now,
          ),
        );

    final exercise = await db.select(db.exercises).getSingle();
    expect(exercise.primaryMuscle, MuscleGroup.chest);
    expect(exercise.secondaryMuscles, [
      MuscleGroup.triceps,
      MuscleGroup.shoulders,
    ]);
    expect(exercise.createdAt, now);
    expect(exercise.createdAt.isUtc, isTrue);
  });

  test('a local timestamp comes back as the same instant in UTC', () async {
    final local = DateTime(2026, 8, 18, 9, 30);
    await db
        .into(db.workouts)
        .insert(
          WorkoutsCompanion.insert(
            id: 'w-1',
            name: 'Push',
            startedAt: local,
            createdAt: local,
            updatedAt: local,
          ),
        );

    final workout = await db.select(db.workouts).getSingle();
    expect(workout.startedAt.isUtc, isTrue);
    expect(workout.startedAt.isAtSameMomentAs(local), isTrue);
  });

  test('creates its indexes', () async {
    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    final names = rows.map((r) => r.read<String>('name')).toSet();

    expect(names, contains('idx_sets_workout_exercise'));
    expect(names, contains('idx_workouts_started'));
    expect(names, contains('idx_workout_exercises_exercise'));
  });
}
