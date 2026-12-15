import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/user_profile.dart';
import '../../models/workout_log.dart';
import '../../models/workout_plan.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../plans/plan_details_screen.dart';
import '../profile/profile_screen.dart';
import '../workouts/log_workout_screen.dart';
import '../workouts/workout_details_screen.dart';

/// Dashboard: greeting, this week's numbers, today's plans and recent workouts.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.db, required this.onNavigate});

  final FirestoreService db;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<UserProfile?>(
          stream: db.watchProfile(),
          builder: (context, snap) {
            final name = snap.data?.name ?? '';
            final first = name.split(' ').first;
            return Text(first.isEmpty ? 'Welcome' : 'Hi, $first 👋');
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            icon: const Icon(Icons.account_circle_outlined, size: 30),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen(db: db)),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // No hero animation: several tabs each have a button, and a shared
        // default tag makes Flutter throw when a new screen opens.
        heroTag: null,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => LogWorkoutScreen(db: db)),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Log workout'),
      ),
      body: StreamBuilder<List<WorkoutLog>>(
        stream: db.watchWorkouts(),
        builder: (context, workoutSnap) {
          if (workoutSnap.hasError) {
            return ErrorView(message: friendlyError(workoutSnap.error!));
          }
          if (!workoutSnap.hasData) return const LoadingView();
          final workouts = workoutSnap.data!;
          return StreamBuilder<List<WorkoutPlan>>(
            stream: db.watchPlans(),
            builder: (context, planSnap) {
              final plans = planSnap.data ?? [];
              return _buildBody(context, workouts, plans);
            },
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<WorkoutLog> workouts,
    List<WorkoutPlan> plans,
  ) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final weekStart = dateOnly(now).subtract(const Duration(days: 6));
    final thisWeek = workouts
        .where((w) => !w.date.isBefore(weekStart))
        .toList();
    final weekMinutes = thisWeek.fold(0, (s, w) => s + w.durationMinutes);
    final today = DateFormat('E').format(now); // e.g. "Mon"
    final todaysPlans = plans.where((p) => p.days.contains(today)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Text('Last 7 days', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.check_circle_outline,
                value: '${thisWeek.length}',
                label: 'Workouts',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatCard(
                icon: Icons.timer_outlined,
                value: formatDuration(weekMinutes),
                label: 'Time',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: StatCard(
                icon: Icons.emoji_events_outlined,
                value: '${workouts.length}',
                label: 'All time',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _SectionHeader(
          title: "Today's plans ($today)",
          action: 'All plans',
          onAction: () => onNavigate(2),
        ),
        if (todaysPlans.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.beach_access_outlined),
              title: Text('No plan scheduled for today'),
              subtitle: Text('Add days to a plan to see it here.'),
            ),
          )
        else
          ...todaysPlans.map(
            (p) => Card(
              child: ListTile(
                leading: const Icon(Icons.event_note),
                title: Text(p.name),
                subtitle: Text(plural(p.exercises.length, 'exercise')),
                trailing: FilledButton.tonal(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LogWorkoutScreen(db: db, plan: p),
                    ),
                  ),
                  child: const Text('Start'),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlanDetailsScreen(db: db, planId: p.id),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 24),
        _SectionHeader(
          title: 'Recent workouts',
          action: 'History',
          onAction: () => onNavigate(3),
        ),
        if (workouts.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.directions_run),
              title: Text('No workouts yet'),
              subtitle: Text('Tap "Log workout" to record your first one.'),
            ),
          )
        else
          ...workouts
              .take(3)
              .map(
                (w) => Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    title: Text(w.title),
                    subtitle: Text(
                      '${formatDate(w.date)} • ${formatDuration(w.durationMinutes)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            WorkoutDetailsScreen(db: db, workoutId: w.id),
                      ),
                    ),
                  ),
                ),
              ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        TextButton(onPressed: onAction, child: Text(action)),
      ],
    );
  }
}
