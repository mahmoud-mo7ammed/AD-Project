import 'package:flutter/material.dart';

import '../../models/workout_log.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import 'log_workout_screen.dart';

/// Full details of one logged workout, with Edit and Delete.
class WorkoutDetailsScreen extends StatelessWidget {
  const WorkoutDetailsScreen({
    super.key,
    required this.db,
    required this.workoutId,
  });

  final FirestoreService db;
  final String workoutId;

  Future<void> _delete(BuildContext context, WorkoutLog w) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete workout?',
      message: '"${w.title}" will be removed from your history.',
    );
    if (!ok || !context.mounted) return;
    try {
      await db.deleteWorkout(w.id);
      if (!context.mounted) return;
      showMessage(context, 'Workout deleted');
      Navigator.pop(context);
    } catch (e) {
      if (context.mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<WorkoutLog?>(
      stream: db.watchWorkout(workoutId),
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: ErrorView(message: friendlyError(snap.error!)),
          );
        }
        if (snap.connectionState == ConnectionState.waiting) {
          return Scaffold(appBar: AppBar(), body: const LoadingView());
        }
        final w = snap.data;
        if (w == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.search_off,
              title: 'Workout not found',
              message: 'This workout may have been deleted.',
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(w.title),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LogWorkoutScreen(db: db, existing: w),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, w),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(formatDate(w.date), style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              StatGrid(
                children: [
                  StatCard(
                    icon: Icons.timer_outlined,
                    value: formatDuration(w.durationMinutes),
                    label: 'Duration',
                  ),
                  StatCard(
                    icon: Icons.repeat,
                    value: '${w.totalSets}',
                    label: 'Sets',
                  ),
                  StatCard(
                    icon: Icons.numbers,
                    value: '${w.totalReps}',
                    label: 'Reps',
                  ),
                  StatCard(
                    icon: Icons.scale_outlined,
                    value: '${formatNumber(w.totalVolume)} kg',
                    label: 'Volume (reps × kg)',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...w.entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            e.exerciseName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Table(
                            columnWidths: const {
                              0: FlexColumnWidth(1),
                              1: FlexColumnWidth(1),
                              2: FlexColumnWidth(1),
                            },
                            children: [
                              TableRow(
                                children: ['Set', 'Reps', 'Weight']
                                    .map(
                                      (h) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 4,
                                        ),
                                        child: Text(
                                          h,
                                          style: theme.textTheme.labelLarge,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                              ...e.sets.asMap().entries.map(
                                (s) => TableRow(
                                  children: [
                                    Text('${s.key + 1}'),
                                    Text('${s.value.reps}'),
                                    Text(
                                      s.value.weightKg == 0
                                          ? '—'
                                          : '${formatNumber(s.value.weightKg)} kg',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (w.notes.isNotEmpty) ...[
                Text('Notes', style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(w.notes),
              ],
            ],
          ),
        );
      },
    );
  }
}
