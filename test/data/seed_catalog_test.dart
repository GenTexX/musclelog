import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:musclelog/core/domain/enums.dart';
import 'package:musclelog/data/seed/seed_catalog.dart';

void main() {
  group('the shipped catalogue', () {
    late SeedCatalog catalog;

    setUpAll(() {
      // Read from disk rather than through rootBundle: this asserts the real
      // asset is valid, which is the thing that would break the app on launch.
      catalog = parseSeedCatalog(
        File('assets/seed/exercises.json').readAsStringSync(),
      );
    });

    test('parses', () {
      expect(catalog.seedVersion, greaterThan(0));
      expect(catalog.exercises, isNotEmpty);
    });

    test('has unique seed keys', () {
      final keys = catalog.exercises.map((e) => e.seedKey).toList();
      expect(keys.toSet().length, keys.length);
    });

    test('has unique names', () {
      final names = catalog.exercises.map((e) => e.name.toLowerCase()).toList();
      expect(names.toSet().length, names.length);
    });

    test('gives every exercise instructions', () {
      final missing = catalog.exercises
          .where((e) => (e.instructions ?? '').trim().isEmpty)
          .map((e) => e.seedKey);
      expect(missing, isEmpty);
    });

    test('never repeats the primary muscle in the secondaries', () {
      final overlapping = catalog.exercises
          .where((e) => e.secondaryMuscles.contains(e.primaryMuscle))
          .map((e) => e.seedKey);
      expect(overlapping, isEmpty);
    });

    test('covers every major muscle group', () {
      final covered = catalog.exercises.map((e) => e.primaryMuscle).toSet();
      for (final muscle in [
        MuscleGroup.chest,
        MuscleGroup.lats,
        MuscleGroup.upperBack,
        MuscleGroup.quads,
        MuscleGroup.hamstrings,
        MuscleGroup.glutes,
        MuscleGroup.shoulders,
        MuscleGroup.biceps,
        MuscleGroup.triceps,
        MuscleGroup.calves,
        MuscleGroup.abs,
      ]) {
        expect(covered, contains(muscle), reason: 'no exercise trains $muscle');
      }
    });
  });

  group('parseSeedCatalog', () {
    test('rejects malformed input loudly', () {
      expect(
        () => parseSeedCatalog('not json'),
        throwsA(isA<SeedFormatException>()),
      );
      expect(() => parseSeedCatalog('[]'), throwsA(isA<SeedFormatException>()));
      expect(
        () => parseSeedCatalog('{"exercises": []}'),
        throwsA(isA<SeedFormatException>()),
      );
      expect(
        () => parseSeedCatalog('{"seedVersion": 1}'),
        throwsA(isA<SeedFormatException>()),
      );
    });

    test('rejects a duplicate seed key', () {
      const json = '''
      {"seedVersion": 1, "exercises": [
        {"seedKey": "a", "name": "A", "primaryMuscle": "chest", "equipment": "barbell"},
        {"seedKey": "a", "name": "B", "primaryMuscle": "chest", "equipment": "barbell"}
      ]}''';
      expect(() => parseSeedCatalog(json), throwsA(isA<SeedFormatException>()));
    });

    test('rejects an unknown primary muscle or equipment', () {
      const badMuscle = '''
      {"seedVersion": 1, "exercises": [
        {"seedKey": "a", "name": "A", "primaryMuscle": "spleen", "equipment": "barbell"}
      ]}''';
      const badEquipment = '''
      {"seedVersion": 1, "exercises": [
        {"seedKey": "a", "name": "A", "primaryMuscle": "chest", "equipment": "vibes"}
      ]}''';
      expect(
        () => parseSeedCatalog(badMuscle),
        throwsA(isA<SeedFormatException>()),
      );
      expect(
        () => parseSeedCatalog(badEquipment),
        throwsA(isA<SeedFormatException>()),
      );
    });

    test('drops unknown secondary muscles instead of failing', () {
      const json = '''
      {"seedVersion": 1, "exercises": [
        {"seedKey": "a", "name": "A", "primaryMuscle": "chest",
         "equipment": "barbell", "secondaryMuscles": ["triceps", "spleen"]}
      ]}''';
      final catalog = parseSeedCatalog(json);
      expect(catalog.exercises.single.secondaryMuscles, [MuscleGroup.triceps]);
    });

    test('treats missing secondary muscles as none', () {
      const json = '''
      {"seedVersion": 1, "exercises": [
        {"seedKey": "a", "name": "A", "primaryMuscle": "chest", "equipment": "barbell"}
      ]}''';
      expect(parseSeedCatalog(json).exercises.single.secondaryMuscles, isEmpty);
    });
  });
}
