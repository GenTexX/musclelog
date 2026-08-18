import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musclelog/app/providers.dart';
import 'package:musclelog/core/units/units.dart';
import 'package:musclelog/data/database.dart';
import 'package:musclelog/data/repositories/settings_repository.dart';
import 'package:musclelog/features/settings/settings_screen.dart';
import 'package:musclelog/theme/app_theme.dart';

/// Proves the whole stack is wired: a tap in the UI reaches the database, and
/// a change in the database comes back out through the drift stream.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.memory());
  tearDown(() => db.close());

  /// Pumps frames until [finder] matches.
  ///
  /// `pumpAndSettle` is unusable here: the loading state shows a progress
  /// indicator that animates forever, so nothing ever settles.
  Future<void> pumpUntilFound(
    WidgetTester tester,
    Finder finder, {
    int maxFrames = 100,
  }) async {
    for (var frame = 0; frame < maxFrames; frame++) {
      await tester.pump(const Duration(milliseconds: 20));
      if (finder.evaluate().isNotEmpty) return;
    }
    fail('timed out waiting for $finder');
  }

  Future<void> pumpSettings(WidgetTester tester) async {
    // The default 800×600 surface cuts the list off; a tall window keeps every
    // row built so finders do not have to scroll.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await pumpUntilFound(tester, find.text('Weight'));
  }

  /// Tears the tree down inside the test body.
  ///
  /// Disposing the ProviderScope cancels drift's query streams, and drift
  /// schedules a microtask-timer to finish that cleanup. Left until after the
  /// test, it trips the "pending timer" invariant.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  }

  testWidgets('shows the defaults on a fresh install', (tester) async {
    await pumpSettings(tester);

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget, reason: 'default rest');
    expect(find.text('Epley'), findsWidgets);
    expect(find.text('Seed version 0'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('switching the weight unit persists it', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('lb'));
    await pumpUntilFound(tester, find.text('Weight'));
    await unmount(tester);

    expect((await SettingsRepository(db).read()).weightUnit, WeightUnit.lb);
  });

  testWidgets('reflects a change made outside the screen', (tester) async {
    await pumpSettings(tester);
    expect(find.text('Seed version 0'), findsOneWidget);

    await SettingsRepository(db)
        .save(const AppSettingsSnapshot().copyWith(seedVersion: 4));
    await pumpUntilFound(tester, find.text('Seed version 4'));

    await unmount(tester);
  });

  testWidgets('picks a new default rest duration', (tester) async {
    await pumpSettings(tester);

    await tester.tap(find.text('Default rest'));
    await pumpUntilFound(tester, find.text('5:00'));
    // Let the sheet finish sliding in, or the tap lands off-target.
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('3:00').last);
    await pumpUntilFound(tester, find.text('3:00'));
    await unmount(tester);

    expect((await SettingsRepository(db).read()).defaultRestSeconds, 180);
  });
}
