import 'package:flutter/material.dart';

import '../../models/workout_log.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import 'log_workout_screen.dart';
import 'workout_details_screen.dart';

/// Workout history: every logged workout, newest first.
/// Swipe a workout to the left to delete it.
class WorkoutHistoryScreen extends StatefulWidget {
  const WorkoutHistoryScreen({super.key, required this.db});

  final FirestoreService db;

  @override
  State<WorkoutHistoryScreen> createState() => _WorkoutHistoryScreenState();
}

class _WorkoutHistoryScreenState extends State<WorkoutHistoryScreen> {
  late final Stream<List<WorkoutLog>> _stream = widget.db.watchWorkouts();

  void _logNew() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LogWorkoutScreen(db: widget.db)),
    );
  }

  Future<bool> _confirmAndDelete(WorkoutLog w) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete workout?',
      message:
          '"${w.title}" on ${formatDate(w.date)} will be removed '
          'from your history.',
    );
    if (!ok) return false;
    try {
      await widget.db.deleteWorkout(w.id);
      if (mounted) showMessage(context, 'Workout deleted');
      return true;
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Workout History')),
      floatingActionButton: FloatingActionButton(
        // No hero animation: several tabs each have a button, and a shared
        // default tag makes Flutter throw when a new screen opens.
        heroTag: null,
        tooltip: 'Log workout',
        onPressed: _logNew,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<WorkoutLog>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(message: friendlyError(snap.error!));
          }
          if (!snap.hasData) return const LoadingView();
          final workouts = snap.data!;
          if (workouts.isEmpty) {
            return EmptyState(
              icon: Icons.history,
              title: 'No workouts logged',
              message: 'Your completed workouts will appear here.',
              actionLabel: 'Log workout',
              onAction: _logNew,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            itemCount: workouts.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final w = workouts[i];
              return Dismissible(
                key: ValueKey(w.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _confirmAndDelete(w),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.delete, color: theme.colorScheme.onError),
                ),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    title: Text(
                      w.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${formatDate(w.date)}\n'
                        '${formatDuration(w.durationMinutes)} • '
                        '${plural(w.entries.length, 'exercise')} • ${plural(w.totalSets, 'set')} • ${plural(w.totalReps, 'rep')}',
                      ),
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkoutDetailsScreen(
                          db: widget.db,
                          workoutId: w.id,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
