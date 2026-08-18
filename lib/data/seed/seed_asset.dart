import 'package:flutter/services.dart' show rootBundle;
import 'package:musclelog/data/seed/seed_catalog.dart';

/// Path of the bundled catalogue, registered in `pubspec.yaml`.
const seedAssetPath = 'assets/seed/exercises.json';

/// Loads and parses the bundled exercise catalogue.
Future<SeedCatalog> loadSeedCatalog() async =>
    parseSeedCatalog(await rootBundle.loadString(seedAssetPath));
