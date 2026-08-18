import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musclelog/data/database.dart';
import 'package:musclelog/data/repositories/settings_repository.dart';
import 'package:musclelog/data/seed/seed_asset.dart';
import 'package:musclelog/data/seed/seed_importer.dart';

/// The one database connection for the app's lifetime.
///
/// Drift streams are the app's change-notification mechanism — everything
/// reactive hangs off this, so it is deliberately a plain singleton provider
/// rather than anything auto-disposing.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

/// Resolved settings, rebuilt whenever any of them change.
final settingsProvider = StreamProvider<AppSettingsSnapshot>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// One-time startup work: reconcile the bundled exercise catalogue into the
/// database. The UI waits on this so the library is never briefly empty.
final bootstrapProvider = FutureProvider<SeedImportResult>((ref) async {
  final db = ref.watch(databaseProvider);
  final catalog = await loadSeedCatalog();
  return SeedImporter(db).import(catalog);
});
