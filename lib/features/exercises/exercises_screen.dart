import 'package:flutter/material.dart';
import 'package:musclelog/features/shell/placeholder_screen.dart';

class ExercisesScreen extends StatelessWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'Exercises',
    milestone: 'M1',
    description:
        'Browse and search the exercise library, and add your own. The '
        'catalogue is already seeded into the database.',
    icon: Icons.list_alt,
  );
}
