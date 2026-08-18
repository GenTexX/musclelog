import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musclelog/app/providers.dart';
import 'package:musclelog/core/fitness/one_rm.dart';
import 'package:musclelog/core/units/units.dart';
import 'package:musclelog/data/repositories/settings_repository.dart';

/// Settings.
///
/// Small on purpose, but it exercises the whole stack end to end — database,
/// repository, provider, widget, and back again — which is what makes the
/// foundation verifiable before any real feature lands on top of it.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (data) => _SettingsList(settings: data),
      ),
    );
  }
}

class _SettingsList extends ConsumerWidget {
  const _SettingsList({required this.settings});

  final AppSettingsSnapshot settings;

  Future<void> _save(WidgetRef ref, AppSettingsSnapshot updated) =>
      ref.read(settingsRepositoryProvider).save(updated);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restMinutes = Duration(seconds: settings.defaultRestSeconds);

    return ListView(
      children: [
        const _SectionHeader('Units'),
        ListTile(
          title: const Text('Weight'),
          subtitle: const Text('Always stored in kilograms'),
          trailing: SegmentedButton<WeightUnit>(
            segments: const [
              ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
              ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
            ],
            selected: {settings.weightUnit},
            onSelectionChanged: (selection) =>
                _save(ref, settings.copyWith(weightUnit: selection.first)),
          ),
        ),
        ListTile(
          title: const Text('Measurements'),
          subtitle: const Text('Always stored in centimetres'),
          trailing: SegmentedButton<LengthUnit>(
            segments: const [
              ButtonSegment(value: LengthUnit.cm, label: Text('cm')),
              ButtonSegment(value: LengthUnit.inch, label: Text('in')),
            ],
            selected: {settings.lengthUnit},
            onSelectionChanged: (selection) =>
                _save(ref, settings.copyWith(lengthUnit: selection.first)),
          ),
        ),

        const _SectionHeader('Training'),
        ListTile(
          title: const Text('Default rest'),
          subtitle: Text(formatDuration(restMinutes)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final seconds = await showModalBottomSheet<int>(
              context: context,
              builder: (context) =>
                  _RestPicker(current: settings.defaultRestSeconds),
            );
            if (seconds != null) {
              await _save(ref, settings.copyWith(defaultRestSeconds: seconds));
            }
          },
        ),
        ListTile(
          title: const Text('Estimated 1RM formula'),
          subtitle: Text(settings.e1rmFormula.label),
          trailing: DropdownButton<OneRepMaxFormula>(
            value: settings.e1rmFormula,
            underline: const SizedBox.shrink(),
            items: [
              for (final formula in OneRepMaxFormula.values)
                DropdownMenuItem(value: formula, child: Text(formula.label)),
            ],
            onChanged: (formula) => formula == null
                ? null
                : _save(ref, settings.copyWith(e1rmFormula: formula)),
          ),
        ),

        const _SectionHeader('Appearance'),
        ListTile(
          title: const Text('Theme'),
          trailing: SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode),
              ),
              ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode)),
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (selection) =>
                _save(ref, settings.copyWith(themeMode: selection.first)),
          ),
        ),

        const _SectionHeader('About'),
        const ListTile(
          title: Text('Your data never leaves this device'),
          subtitle: Text(
            'No account, no server, no telemetry. Move devices by exporting a '
            'backup file and importing it on the new phone.',
          ),
          isThreeLine: true,
        ),
        ListTile(
          title: const Text('Exercise catalogue'),
          subtitle: Text('Seed version ${settings.seedVersion}'),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.primary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _RestPicker extends StatelessWidget {
  const _RestPicker({required this.current});

  final int current;

  static const _options = [60, 90, 120, 150, 180, 240, 300];

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final seconds in _options)
          ListTile(
            title: Text(formatDuration(Duration(seconds: seconds))),
            trailing: seconds == current ? const Icon(Icons.check) : null,
            selected: seconds == current,
            onTap: () => Navigator.of(context).pop(seconds),
          ),
      ],
    ),
  );
}
