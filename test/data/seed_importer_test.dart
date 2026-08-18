import 'dart:io';

// drift exports `isNull`/`isNotNull` as SQL expression builders, which collide
// with the matchers of the same name.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/data/database.dart';
import 'package:musclelog/data/repositories/settings_repository.dart';
import 'package:musclelog/data/seed/seed_catalog.dart';
import 'package:musclelog/data/seed/seed_importer.dart';

SeedCatalog catalogOf(int version, List<String> body) => parseSeedCatalog(
  '{"seedVersion": $version, "exercises": [${body.join(",")}]}',
);

const _bench =
    '{"seedKey": "bench", "name": "Bench Press", "primaryMuscle": "chest", '
    '"equipment": "barbell", "secondaryMuscles": ["triceps"], '
    '"instructions": "Press it."}';
const _benchRenamed =
    '{"seedKey": "bench", "name": "Barbell Bench Press", '
    '"primaryMuscle": "chest", "equipment": "barbell", '
    '"secondaryMuscles": ["triceps", "shoulders"], "instructions": "Press it."}';
const _squat =
    '{"seedKey": "squat", "name": "Back Squat", "primaryMuscle": "quads", '
    '"equipment": "barbell", "instructions": "Sit down, stand up."}';

void main() {
  late AppDatabase db;
  late SeedImporter importer;

  setUp(() {
    db = AppDatabase.memory();
    importer = SeedImporter(db);
  });

  tearDown(() => db.close());

  Future<List<Exercise>> allExercises() => db.select(db.exercises).get();

  Future<Exercise> exerciseBySeedKey(String key) async => (db.select(
    db.exercises,
  )..where((t) => t.seedKey.equals(key))).getSingle();

  test('inserts the whole catalogue on a fresh database', () async {
    final result = await importer.import(catalogOf(1, [_bench, _squat]));

    expect(result.inserted, 2);
    expect(result.refreshed, 0);
    expect(await allExercises(), hasLength(2));

    final bench = await exerciseBySeedKey('bench');
    expect(bench.name, 'Bench Press');
    expect(bench.primaryMuscle, MuscleGroup.chest);
    expect(bench.equipment, Equipment.barbell);
    expect(bench.secondaryMuscles, [MuscleGroup.triceps]);
    expect(bench.isCustom, isFalse);
    expect(bench.isUserModified, isFalse);
  });

  test('records the seed version it imported', () async {
    await importer.import(catalogOf(7, [_bench]));
    expect((await SettingsRepository(db).read()).seedVersion, 7);
  });

  test('is idempotent — a second run changes nothing', () async {
    await importer.import(catalogOf(1, [_bench, _squat]));
    final before = await allExercises();

    final result = await importer.import(catalogOf(1, [_bench, _squat]));

    expect(result.inserted, 0);
    expect(result.refreshed, 0);
    expect(result.changedAnything, isFalse);
    final after = await allExercises();
    expect(after.map((e) => e.id), before.map((e) => e.id));
    expect(after.map((e) => e.updatedAt), before.map((e) => e.updatedAt));
  });

  test('adds newly catalogued exercises without disturbing the rest', () async {
    await importer.import(catalogOf(1, [_bench]));
    final benchId = (await exerciseBySeedKey('bench')).id;

    final result = await importer.import(catalogOf(2, [_bench, _squat]));

    expect(result.inserted, 1);
    expect(result.refreshed, 0);
    expect((await exerciseBySeedKey('bench')).id, benchId);
  });

  test(
    'refreshes an untouched seeded exercise when the catalogue changes',
    () async {
      await importer.import(catalogOf(1, [_bench]));
      final originalId = (await exerciseBySeedKey('bench')).id;

      final result = await importer.import(catalogOf(2, [_benchRenamed]));

      expect(result.refreshed, 1);
      final bench = await exerciseBySeedKey('bench');
      expect(bench.id, originalId, reason: 'the row is updated, not replaced');
      expect(bench.name, 'Barbell Bench Press');
      expect(bench.secondaryMuscles, [
        MuscleGroup.triceps,
        MuscleGroup.shoulders,
      ]);
    },
  );

  test('never overwrites an exercise the user has edited', () async {
    await importer.import(catalogOf(1, [_bench]));
    await (db.update(
      db.exercises,
    )..where((t) => t.seedKey.equals('bench'))).write(
      const ExercisesCompanion(
        name: Value('Bench Press — my grip'),
        notes: Value('Pins at 7'),
        isUserModified: Value(true),
      ),
    );

    final result = await importer.import(catalogOf(2, [_benchRenamed]));

    expect(result.preserved, 1);
    expect(result.refreshed, 0);
    final bench = await exerciseBySeedKey('bench');
    expect(bench.name, 'Bench Press — my grip');
    expect(bench.notes, 'Pins at 7');
  });

  test('leaves the archived flag alone when refreshing', () async {
    await importer.import(catalogOf(1, [_bench]));
    await (db.update(db.exercises)..where((t) => t.seedKey.equals('bench')))
        .write(const ExercisesCompanion(isArchived: Value(true)));

    await importer.import(catalogOf(2, [_benchRenamed]));

    final bench = await exerciseBySeedKey('bench');
    expect(bench.name, 'Barbell Bench Press', reason: 'still refreshed');
    expect(bench.isArchived, isTrue, reason: 'hiding it is the user\'s call');
  });

  test('keeps exercises that dropped out of the catalogue', () async {
    await importer.import(catalogOf(1, [_bench, _squat]));

    await importer.import(catalogOf(2, [_bench]));

    expect(await allExercises(), hasLength(2));
    expect(await exerciseBySeedKey('squat'), isNotNull);
  });

  test('ignores custom exercises entirely', () async {
    final now = DateTime.utc(2026, 1, 1);
    await db
        .into(db.exercises)
        .insert(
          ExercisesCompanion.insert(
            id: 'custom-1',
            name: 'Cable Row – Wide Grip',
            primaryMuscle: MuscleGroup.upperBack,
            equipment: Equipment.cable,
            isCustom: const Value(true),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final result = await importer.import(catalogOf(1, [_bench]));

    expect(result.inserted, 1);
    expect(result.preserved, 0);
    final custom = await (db.select(
      db.exercises,
    )..where((t) => t.id.equals('custom-1'))).getSingle();
    expect(custom.name, 'Cable Row – Wide Grip');
    expect(custom.seedKey, isNull);
  });

  test(
    'restores the catalogue after a wipe, as a replace-import leaves it',
    () async {
      await importer.import(catalogOf(1, [_bench, _squat]));
      await db.delete(db.exercises).go();

      final result = await importer.import(catalogOf(1, [_bench, _squat]));

      expect(result.inserted, 2);
      expect(await allExercises(), hasLength(2));
    },
  );

  test('imports the real shipped catalogue', () async {
    final catalog = parseSeedCatalog(
      File('assets/seed/exercises.json').readAsStringSync(),
    );

    final result = await importer.import(catalog);

    expect(result.inserted, catalog.exercises.length);
    expect(await allExercises(), hasLength(catalog.exercises.length));

    // And again, to prove the shipped data is stable across launches.
    final second = await importer.import(catalog);
    expect(second.changedAnything, isFalse);
  });
}
