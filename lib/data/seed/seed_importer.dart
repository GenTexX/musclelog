import 'package:drift/drift.dart';
import 'package:musclelog/data/database.dart';
import 'package:musclelog/data/repositories/settings_repository.dart';
import 'package:musclelog/data/seed/seed_catalog.dart';
import 'package:uuid/uuid.dart';

/// What an import run did, for logging and for tests.
class SeedImportResult {
  const SeedImportResult({
    required this.inserted,
    required this.refreshed,
    required this.preserved,
    required this.seedVersion,
  });

  /// Exercises that did not exist yet.
  final int inserted;

  /// Seeded exercises whose catalogue data had changed and were updated.
  final int refreshed;

  /// Seeded exercises left alone because the user had edited them.
  final int preserved;

  final int seedVersion;

  bool get changedAnything => inserted > 0 || refreshed > 0;

  @override
  String toString() =>
      'SeedImportResult(inserted: $inserted, refreshed: $refreshed, '
      'preserved: $preserved, seedVersion: $seedVersion)';
}

/// Imports the bundled exercise catalogue into the database.
///
/// Runs on every launch and is idempotent, which matters more than it sounds:
/// a "replace" import of a backup wipes the exercise table, and reconciling on
/// the next launch is what puts the catalogue back.
///
/// The contract (`docs/decisions.md` D6):
///
/// * a seed entry with no matching row is inserted;
/// * a seed entry whose row the user has edited is left completely alone;
/// * any other seed entry is refreshed from the catalogue, except for
///   [Exercises.isArchived], which records the user's intent to hide it;
/// * a row whose `seedKey` has disappeared from the catalogue is kept, because
///   it may already carry logged history.
class SeedImporter {
  SeedImporter(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  Future<SeedImportResult> import(SeedCatalog catalog, {DateTime? now}) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    var inserted = 0;
    var refreshed = 0;
    var preserved = 0;

    await _db.transaction(() async {
      final existing = await (_db.select(
        _db.exercises,
      )..where((t) => t.seedKey.isNotNull())).get();
      final bySeedKey = {for (final row in existing) row.seedKey!: row};

      for (final seed in catalog.exercises) {
        final current = bySeedKey[seed.seedKey];

        if (current == null) {
          await _db
              .into(_db.exercises)
              .insert(
                ExercisesCompanion.insert(
                  id: _uuid.v4(),
                  name: seed.name,
                  primaryMuscle: seed.primaryMuscle,
                  secondaryMuscles: Value(seed.secondaryMuscles),
                  equipment: seed.equipment,
                  instructions: Value(seed.instructions),
                  seedKey: Value(seed.seedKey),
                  createdAt: timestamp,
                  updatedAt: timestamp,
                ),
              );
          inserted++;
          continue;
        }

        if (current.isUserModified) {
          preserved++;
          continue;
        }

        final isUnchanged =
            current.name == seed.name &&
            current.primaryMuscle == seed.primaryMuscle &&
            current.equipment == seed.equipment &&
            current.instructions == seed.instructions &&
            _sameMuscles(current.secondaryMuscles, seed.secondaryMuscles);
        if (isUnchanged) continue;

        await (_db.update(
          _db.exercises,
        )..where((t) => t.id.equals(current.id))).write(
          ExercisesCompanion(
            name: Value(seed.name),
            primaryMuscle: Value(seed.primaryMuscle),
            secondaryMuscles: Value(seed.secondaryMuscles),
            equipment: Value(seed.equipment),
            instructions: Value(seed.instructions),
            updatedAt: Value(timestamp),
          ),
        );
        refreshed++;
      }

      await _db
          .into(_db.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              key: SettingKeys.seedVersion,
              value: '${catalog.seedVersion}',
            ),
          );
    });

    return SeedImportResult(
      inserted: inserted,
      refreshed: refreshed,
      preserved: preserved,
      seedVersion: catalog.seedVersion,
    );
  }

  static bool _sameMuscles(List<Object?> a, List<Object?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
