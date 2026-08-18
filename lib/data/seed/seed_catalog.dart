import 'dart:convert';

import 'package:musclelog/core/domain/enums.dart';

/// One exercise as it appears in `assets/seed/exercises.json`.
class SeedExercise {
  const SeedExercise({
    required this.seedKey,
    required this.name,
    required this.primaryMuscle,
    required this.secondaryMuscles,
    required this.equipment,
    this.instructions,
  });

  final String seedKey;
  final String name;
  final MuscleGroup primaryMuscle;
  final List<MuscleGroup> secondaryMuscles;
  final Equipment equipment;
  final String? instructions;
}

/// The parsed seed file.
class SeedCatalog {
  const SeedCatalog({required this.seedVersion, required this.exercises});

  final int seedVersion;
  final List<SeedExercise> exercises;
}

/// Raised when the seed asset is malformed. This is a programming error rather
/// than a user-facing one — the asset ships with the app — so it fails loudly
/// instead of degrading to an empty library.
class SeedFormatException implements Exception {
  const SeedFormatException(this.message);
  final String message;

  @override
  String toString() => 'SeedFormatException: $message';
}

/// Parses the seed catalogue.
///
/// Unknown muscle groups in [SeedExercise.secondaryMuscles] are dropped, but an
/// unknown primary muscle or equipment type is fatal: it means the asset and
/// the enums have drifted apart, which no runtime fallback can paper over.
SeedCatalog parseSeedCatalog(String source) {
  final Object? decoded;
  try {
    decoded = jsonDecode(source);
  } on FormatException catch (e) {
    throw SeedFormatException('seed file is not valid JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const SeedFormatException('seed file must be a JSON object');
  }

  final seedVersion = decoded['seedVersion'];
  if (seedVersion is! int) {
    throw const SeedFormatException('seedVersion must be an integer');
  }

  final rawExercises = decoded['exercises'];
  if (rawExercises is! List) {
    throw const SeedFormatException('exercises must be a list');
  }

  final seen = <String>{};
  final exercises = <SeedExercise>[];
  for (final raw in rawExercises) {
    if (raw is! Map<String, Object?>) {
      throw const SeedFormatException('every exercise must be an object');
    }
    final seedKey = raw['seedKey'];
    final name = raw['name'];
    if (seedKey is! String || seedKey.isEmpty) {
      throw const SeedFormatException('every exercise needs a seedKey');
    }
    if (!seen.add(seedKey)) {
      throw SeedFormatException('duplicate seedKey "$seedKey"');
    }
    if (name is! String || name.isEmpty) {
      throw SeedFormatException('exercise "$seedKey" needs a name');
    }

    final primary = MuscleGroup.tryParse(raw['primaryMuscle'] as String? ?? '');
    if (primary == null) {
      throw SeedFormatException(
        'exercise "$seedKey" has an unknown primaryMuscle '
        '"${raw['primaryMuscle']}"',
      );
    }
    final equipment = Equipment.tryParse(raw['equipment'] as String? ?? '');
    if (equipment == null) {
      throw SeedFormatException(
        'exercise "$seedKey" has an unknown equipment "${raw['equipment']}"',
      );
    }

    final secondary = switch (raw['secondaryMuscles']) {
      final List<Object?> list =>
        list
            .whereType<String>()
            .map(MuscleGroup.tryParse)
            .nonNulls
            .toList(growable: false),
      _ => const <MuscleGroup>[],
    };

    exercises.add(
      SeedExercise(
        seedKey: seedKey,
        name: name,
        primaryMuscle: primary,
        secondaryMuscles: secondary,
        equipment: equipment,
        instructions: raw['instructions'] as String?,
      ),
    );
  }

  return SeedCatalog(seedVersion: seedVersion, exercises: exercises);
}
