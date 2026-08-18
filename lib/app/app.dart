import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:musclelog/app/providers.dart';
import 'package:musclelog/app/router.dart';
import 'package:musclelog/theme/app_theme.dart';

final _routerProvider = Provider<GoRouter>((ref) => createRouter());

class MuscleLogApp extends ConsumerWidget {
  const MuscleLogApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Settings drive the theme, so this rebuilds when the user flips it. Before
    // the first read resolves, the dark default applies.
    final themeMode = ref
        .watch(settingsProvider)
        .maybeWhen(data: (s) => s.themeMode, orElse: () => ThemeMode.dark);

    return MaterialApp.router(
      title: 'MuscleLog',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: ref.watch(_routerProvider),
    );
  }
}

/// Holds the UI back until startup work has finished, so no screen ever sees a
/// half-seeded database.
class AppBootstrap extends ConsumerWidget {
  const AppBootstrap({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bootstrap = ref.watch(bootstrapProvider);

    return bootstrap.when(
      data: (_) => const MuscleLogApp(),
      loading: () => const _BootstrapSplash(),
      error: (error, stackTrace) => _BootstrapError(error: error),
    );
  }
}

class _BootstrapSplash extends StatelessWidget {
  const _BootstrapSplash();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark(),
    home: const Scaffold(body: Center(child: CircularProgressIndicator())),
  );
}

class _BootstrapError extends StatelessWidget {
  const _BootstrapError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark(),
    home: Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),
              const Text(
                'MuscleLog could not open its database.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text('$error', textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    ),
  );
}
