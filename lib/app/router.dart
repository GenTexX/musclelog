import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:musclelog/features/exercises/exercises_screen.dart';
import 'package:musclelog/features/history/history_screen.dart';
import 'package:musclelog/features/settings/settings_screen.dart';
import 'package:musclelog/features/workout/workout_screen.dart';

/// Top-level destinations. Kept as data so the router and the navigation bar
/// cannot drift out of sync.
enum AppDestination {
  workout(
    '/workout',
    'Workout',
    Icons.fitness_center_outlined,
    Icons.fitness_center,
  ),
  history(
    '/history',
    'History',
    Icons.calendar_month_outlined,
    Icons.calendar_month,
  ),
  exercises('/exercises', 'Exercises', Icons.list_alt_outlined, Icons.list_alt),
  settings('/settings', 'Settings', Icons.settings_outlined, Icons.settings);

  const AppDestination(this.path, this.label, this.icon, this.selectedIcon);

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

GoRouter createRouter() => GoRouter(
  initialLocation: AppDestination.workout.path,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          _HomeShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppDestination.workout.path,
              builder: (context, state) => const WorkoutScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppDestination.history.path,
              builder: (context, state) => const HistoryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppDestination.exercises.path,
              builder: (context, state) => const ExercisesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppDestination.settings.path,
              builder: (context, state) => const SettingsScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

class _HomeShell extends StatelessWidget {
  const _HomeShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: navigationShell,
    bottomNavigationBar: NavigationBar(
      selectedIndex: navigationShell.currentIndex,
      // `initialLocation: true` on a re-tap pops that branch back to its root,
      // which is the behaviour people expect from a tab bar.
      onDestinationSelected: (index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      ),
      destinations: [
        for (final destination in AppDestination.values)
          NavigationDestination(
            icon: Icon(destination.icon),
            selectedIcon: Icon(destination.selectedIcon),
            label: destination.label,
          ),
      ],
    ),
  );
}
