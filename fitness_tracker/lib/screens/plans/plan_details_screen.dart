import 'package:flutter/material.dart';

import '../../models/workout_plan.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../workouts/log_workout_screen.dart';
import 'plan_form_screen.dart';

/// Shows one plan, with Edit, Delete and Start workout.
class PlanDetailsScreen extends StatelessWidget {
  const PlanDetailsScreen({super.key, required this.db, required this.planId});

  final FirestoreService db;
  final String planId;

  Future<void> _delete(BuildContext context, WorkoutPlan plan) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete plan?',
      message:
          '"${plan.name}" will be deleted. Workouts already logged '
          'from this plan stay in your history.',
    );
    if (!ok || !context.mounted) return;
    try {
      await db.deletePlan(plan.id);
      if (!context.mounted) return;
      showMessage(context, 'Plan deleted');
      Navigator.pop(context);
    } catch (e) {
      if (context.mounted) {
        showMessage(context, friendlyError(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StreamBuilder<WorkoutPlan?>(
      stream: db.watchPlan(planId),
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
        final plan = snap.data;
        if (plan == null) {
          // The plan was deleted or never existed.
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.search_off,
              title: 'Plan not found',
              message: 'This plan may have been deleted.',
            ),
          );
        }
        final totalSets = plan.exercises.fold(0, (s, e) => s + e.targetSets);
        return Scaffold(
          appBar: AppBar(
            title: Text(plan.name),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlanFormScreen(db: db, plan: plan),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, plan),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            // No hero animation: several tabs each have a button, and a shared
            // default tag makes Flutter throw when a new screen opens.
            heroTag: null,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => LogWorkoutScreen(db: db, plan: plan),
              ),
            ),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start workout'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (plan.description.isNotEmpty) ...[
                Text(plan.description, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.fitness_center,
                      value: '${plan.exercises.length}',
                      label: 'Exercises',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatCard(
                      icon: Icons.repeat,
                      value: '$totalSets',
                      label: 'Total sets',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Days', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(plan.days.isEmpty ? 'No fixed days' : plan.days.join(', ')),
              const SizedBox(height: 16),
              Text('Exercises', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              ...plan.exercises.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text('${entry.key + 1}')),
                      title: Text(entry.value.exerciseName),
                      trailing: Text(
                        '${entry.value.targetSets} × ${entry.value.targetReps}',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                ),
              ),
              if (plan.updatedAt != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Last updated ${formatDate(plan.updatedAt!)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
