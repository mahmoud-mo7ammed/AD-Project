import 'package:flutter/material.dart';

import '../../services/firestore_service.dart';
import '../exercises/exercises_screen.dart';
import '../plans/plans_screen.dart';
import '../progress/progress_screen.dart';
import '../workouts/workout_history_screen.dart';
import 'home_screen.dart';

/// The signed-in area: a bottom navigation bar with the five main tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.uid});

  final String uid;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final FirestoreService _db = FirestoreService(widget.uid);
  int _index = 0;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(db: _db, onNavigate: _goTo),
      ExercisesScreen(db: _db),
      PlansScreen(db: _db),
      WorkoutHistoryScreen(db: _db),
      ProgressScreen(db: _db),
    ];
    return Scaffold(
      // IndexedStack keeps each tab's state when switching tabs.
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: 'Exercises',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Plans',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history_toggle_off),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progress',
          ),
        ],
      ),
    );
  }
}
