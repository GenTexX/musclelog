import 'package:flutter/material.dart';
import 'package:musclelog/features/shell/placeholder_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'History',
    milestone: 'M1',
    description: 'Every finished workout, newest first.',
    icon: Icons.calendar_month,
  );
}
