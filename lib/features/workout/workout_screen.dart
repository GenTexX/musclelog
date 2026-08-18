import 'package:flutter/material.dart';
import 'package:musclelog/features/shell/placeholder_screen.dart';

class WorkoutScreen extends StatelessWidget {
  const WorkoutScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'Workout',
    milestone: 'M1',
    description:
        'Start a session, add exercises, and log your sets. This is the screen '
        'the whole app is built around.',
    icon: Icons.fitness_center,
  );
}
