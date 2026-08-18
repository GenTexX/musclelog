import 'package:flutter/material.dart' show ThemeMode;
import 'package:musclelog/core/fitness/one_rm.dart';
import 'package:musclelog/core/units/units.dart';
import 'package:musclelog/data/database.dart';

/// Setting keys, as written into the database and into backup files.
abstract final class SettingKeys {
  static const weightUnit = 'weightUnit';
  static const lengthUnit = 'lengthUnit';
  static const defaultRestSeconds = 'defaultRestSeconds';
  static const restTimerAutoStart = 'restTimerAutoStart';
  static const restTimerSound = 'restTimerSound';
  static const e1rmFormula = 'e1rmFormula';
  static const themeMode = 'themeMode';
  static const firstDayOfWeek = 'firstDayOfWeek';
  static const defaultTargetReps = 'defaultTargetReps';

  /// Version of `assets/seed/exercises.json` last imported, so an upgrade can
  /// tell whether there is anything new to bring in.
  static const seedVersion = 'seedVersion';
}

/// All settings resolved against their defaults — an immutable snapshot that
/// the UI can rebuild from without any key lookups or null handling.
class AppSettingsSnapshot {
  const AppSettingsSnapshot({
    this.weightUnit = WeightUnit.kg,
    this.lengthUnit = LengthUnit.cm,
    this.defaultRestSeconds = 120,
    this.restTimerAutoStart = true,
    this.restTimerSound = true,
    this.e1rmFormula = OneRepMaxFormula.epley,
    this.themeMode = ThemeMode.dark,
    this.firstDayOfWeek = DateTime.monday,
    this.defaultTargetReps = 10,
    this.seedVersion = 0,
  });

  final WeightUnit weightUnit;
  final LengthUnit lengthUnit;
  final int defaultRestSeconds;
  final bool restTimerAutoStart;
  final bool restTimerSound;
  final OneRepMaxFormula e1rmFormula;
  final ThemeMode themeMode;
  final int firstDayOfWeek;

  /// Fallback rep target when neither the routine nor the exercise defines one.
  final int defaultTargetReps;

  final int seedVersion;

  /// Builds a snapshot from raw rows, falling back to the default for any key
  /// that is missing or holds a value this build does not understand.
  factory AppSettingsSnapshot.fromMap(Map<String, String> values) {
    const defaults = AppSettingsSnapshot();

    int intOr(String key, int fallback) =>
        int.tryParse(values[key] ?? '') ?? fallback;
    bool boolOr(String key, bool fallback) => switch (values[key]) {
      'true' => true,
      'false' => false,
      _ => fallback,
    };

    return AppSettingsSnapshot(
      weightUnit:
          WeightUnit.tryParse(values[SettingKeys.weightUnit] ?? '') ??
          defaults.weightUnit,
      lengthUnit:
          LengthUnit.tryParse(values[SettingKeys.lengthUnit] ?? '') ??
          defaults.lengthUnit,
      defaultRestSeconds: intOr(
        SettingKeys.defaultRestSeconds,
        defaults.defaultRestSeconds,
      ),
      restTimerAutoStart: boolOr(
        SettingKeys.restTimerAutoStart,
        defaults.restTimerAutoStart,
      ),
      restTimerSound: boolOr(
        SettingKeys.restTimerSound,
        defaults.restTimerSound,
      ),
      e1rmFormula:
          OneRepMaxFormula.tryParse(values[SettingKeys.e1rmFormula] ?? '') ??
          defaults.e1rmFormula,
      themeMode: switch (values[SettingKeys.themeMode]) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => defaults.themeMode,
      },
      firstDayOfWeek: intOr(
        SettingKeys.firstDayOfWeek,
        defaults.firstDayOfWeek,
      ).clamp(DateTime.monday, DateTime.sunday),
      defaultTargetReps: intOr(
        SettingKeys.defaultTargetReps,
        defaults.defaultTargetReps,
      ),
      seedVersion: intOr(SettingKeys.seedVersion, defaults.seedVersion),
    );
  }

  /// Only non-default values are written back, so a fresh install carries an
  /// empty settings table and future default changes reach existing users.
  Map<String, String> toMap() {
    const defaults = AppSettingsSnapshot();
    final map = <String, String>{};
    void put(String key, Object value, Object defaultValue) {
      if (value != defaultValue) map[key] = '$value';
    }

    put(SettingKeys.weightUnit, weightUnit.name, defaults.weightUnit.name);
    put(SettingKeys.lengthUnit, lengthUnit.name, defaults.lengthUnit.name);
    put(
      SettingKeys.defaultRestSeconds,
      defaultRestSeconds,
      defaults.defaultRestSeconds,
    );
    put(
      SettingKeys.restTimerAutoStart,
      restTimerAutoStart,
      defaults.restTimerAutoStart,
    );
    put(SettingKeys.restTimerSound, restTimerSound, defaults.restTimerSound);
    put(SettingKeys.e1rmFormula, e1rmFormula.name, defaults.e1rmFormula.name);
    put(SettingKeys.themeMode, themeMode.name, defaults.themeMode.name);
    put(SettingKeys.firstDayOfWeek, firstDayOfWeek, defaults.firstDayOfWeek);
    put(
      SettingKeys.defaultTargetReps,
      defaultTargetReps,
      defaults.defaultTargetReps,
    );
    put(SettingKeys.seedVersion, seedVersion, defaults.seedVersion);
    return map;
  }

  AppSettingsSnapshot copyWith({
    WeightUnit? weightUnit,
    LengthUnit? lengthUnit,
    int? defaultRestSeconds,
    bool? restTimerAutoStart,
    bool? restTimerSound,
    OneRepMaxFormula? e1rmFormula,
    ThemeMode? themeMode,
    int? firstDayOfWeek,
    int? defaultTargetReps,
    int? seedVersion,
  }) => AppSettingsSnapshot(
    weightUnit: weightUnit ?? this.weightUnit,
    lengthUnit: lengthUnit ?? this.lengthUnit,
    defaultRestSeconds: defaultRestSeconds ?? this.defaultRestSeconds,
    restTimerAutoStart: restTimerAutoStart ?? this.restTimerAutoStart,
    restTimerSound: restTimerSound ?? this.restTimerSound,
    e1rmFormula: e1rmFormula ?? this.e1rmFormula,
    themeMode: themeMode ?? this.themeMode,
    firstDayOfWeek: firstDayOfWeek ?? this.firstDayOfWeek,
    defaultTargetReps: defaultTargetReps ?? this.defaultTargetReps,
    seedVersion: seedVersion ?? this.seedVersion,
  );
}

/// Reads and writes app settings, presenting them as a single resolved
/// snapshot rather than as loose key-value pairs.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Future<AppSettingsSnapshot> read() async {
    final rows = await _db.select(_db.appSettings).get();
    return AppSettingsSnapshot.fromMap({
      for (final row in rows) row.key: row.value,
    });
  }

  Stream<AppSettingsSnapshot> watch() => _db
      .select(_db.appSettings)
      .watch()
      .map(
        (rows) => AppSettingsSnapshot.fromMap({
          for (final row in rows) row.key: row.value,
        }),
      );

  Future<void> write(String key, String? value) async {
    if (value == null) {
      await (_db.delete(_db.appSettings)..where((t) => t.key.equals(key))).go();
      return;
    }
    await _db
        .into(_db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(key: key, value: value),
        );
  }

  /// Persists a whole snapshot, clearing any key that has fallen back to its
  /// default so the table never accumulates redundant rows.
  Future<void> save(AppSettingsSnapshot snapshot) async {
    final wanted = snapshot.toMap();
    await _db.transaction(() async {
      await _db.delete(_db.appSettings).go();
      for (final entry in wanted.entries) {
        await _db
            .into(_db.appSettings)
            .insert(
              AppSettingsCompanion.insert(key: entry.key, value: entry.value),
            );
      }
    });
  }
}
