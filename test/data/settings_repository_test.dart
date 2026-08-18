import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:musclelog/core/fitness/one_rm.dart';
import 'package:musclelog/core/units/units.dart';
import 'package:musclelog/data/database.dart';
import 'package:musclelog/data/repositories/settings_repository.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository settings;

  setUp(() {
    db = AppDatabase.memory();
    settings = SettingsRepository(db);
  });

  tearDown(() => db.close());

  test('a fresh install reads the defaults', () async {
    final snapshot = await settings.read();

    expect(snapshot.weightUnit, WeightUnit.kg);
    expect(snapshot.lengthUnit, LengthUnit.cm);
    expect(snapshot.defaultRestSeconds, 120);
    expect(snapshot.restTimerAutoStart, isTrue);
    expect(snapshot.e1rmFormula, OneRepMaxFormula.epley);
    expect(snapshot.themeMode, ThemeMode.dark);
    expect(snapshot.seedVersion, 0);
  });

  test('round-trips a changed snapshot', () async {
    await settings.save(
      const AppSettingsSnapshot().copyWith(
        weightUnit: WeightUnit.lb,
        lengthUnit: LengthUnit.inch,
        defaultRestSeconds: 180,
        restTimerAutoStart: false,
        e1rmFormula: OneRepMaxFormula.brzycki,
        themeMode: ThemeMode.light,
        seedVersion: 3,
      ),
    );

    final snapshot = await settings.read();
    expect(snapshot.weightUnit, WeightUnit.lb);
    expect(snapshot.lengthUnit, LengthUnit.inch);
    expect(snapshot.defaultRestSeconds, 180);
    expect(snapshot.restTimerAutoStart, isFalse);
    expect(snapshot.e1rmFormula, OneRepMaxFormula.brzycki);
    expect(snapshot.themeMode, ThemeMode.light);
    expect(snapshot.seedVersion, 3);
  });

  test('only stores values that differ from the default', () async {
    await settings.save(
      const AppSettingsSnapshot().copyWith(weightUnit: WeightUnit.lb),
    );

    final rows = await db.select(db.appSettings).get();
    expect(rows.map((r) => r.key), [SettingKeys.weightUnit]);
  });

  test('clears a row when the value goes back to its default', () async {
    await settings.save(
      const AppSettingsSnapshot().copyWith(weightUnit: WeightUnit.lb),
    );
    await settings.save(
      const AppSettingsSnapshot().copyWith(weightUnit: WeightUnit.kg),
    );

    expect(await db.select(db.appSettings).get(), isEmpty);
    expect((await settings.read()).weightUnit, WeightUnit.kg);
  });

  test('falls back to the default for values it cannot parse', () async {
    // A backup written by a newer build could carry values this one has never
    // heard of; it must not take the settings screen down.
    await settings.write(SettingKeys.weightUnit, 'stones');
    await settings.write(SettingKeys.defaultRestSeconds, 'soon');
    await settings.write(SettingKeys.themeMode, 'neon');
    await settings.write(SettingKeys.restTimerAutoStart, 'maybe');

    final snapshot = await settings.read();
    expect(snapshot.weightUnit, WeightUnit.kg);
    expect(snapshot.defaultRestSeconds, 120);
    expect(snapshot.themeMode, ThemeMode.dark);
    expect(snapshot.restTimerAutoStart, isTrue);
  });

  test('clamps the first day of week into range', () async {
    await settings.write(SettingKeys.firstDayOfWeek, '99');
    expect((await settings.read()).firstDayOfWeek, DateTime.sunday);
  });

  test('watch emits on every change', () async {
    final emitted = <WeightUnit>[];
    final subscription = settings.watch().listen(
      (snapshot) => emitted.add(snapshot.weightUnit),
    );

    await pumpEventQueue();
    await settings.save(
      const AppSettingsSnapshot().copyWith(weightUnit: WeightUnit.lb),
    );
    await pumpEventQueue();

    await subscription.cancel();
    expect(emitted.first, WeightUnit.kg);
    expect(emitted.last, WeightUnit.lb);
  });
}
