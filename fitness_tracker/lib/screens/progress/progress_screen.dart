import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/workout_log.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';

/// Progress summaries computed from the workout history.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key, required this.db});

  final FirestoreService db;

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

enum _Period { week, month, all }

class _ProgressScreenState extends State<ProgressScreen> {
  late final Stream<List<WorkoutLog>> _stream = widget.db.watchWorkouts();
  _Period _period = _Period.month;

  List<WorkoutLog> _filter(List<WorkoutLog> all) {
    final today = dateOnly(DateTime.now());
    switch (_period) {
      case _Period.week:
        final from = today.subtract(const Duration(days: 6));
        return all.where((w) => !w.date.isBefore(from)).toList();
      case _Period.month:
        final from = today.subtract(const Duration(days: 29));
        return all.where((w) => !w.date.isBefore(from)).toList();
      case _Period.all:
        return all;
    }
  }

  /// Days in a row (ending today or yesterday) that have at least one workout.
  int _streak(List<WorkoutLog> all) {
    final days = all.map((w) => dateOnly(w.date)).toSet();
    var day = dateOnly(DateTime.now());
    if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
    var count = 0;
    while (days.contains(day)) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: StreamBuilder<List<WorkoutLog>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(message: friendlyError(snap.error!));
          }
          if (!snap.hasData) return const LoadingView();
          final all = snap.data!;
          if (all.isEmpty) {
            return const EmptyState(
              icon: Icons.insights,
              title: 'No progress yet',
              message: 'Log a few workouts and your progress summary will appear here.',
            );
          }
          return _buildContent(context, all);
        },
      ),
    );
  }

  Widget _buildContent(BuildContext context, List<WorkoutLog> all) {
    final theme = Theme.of(context);
    final shown = _filter(all);
    final totalMinutes = shown.fold(0, (s, w) => s + w.durationMinutes);
    final totalSets = shown.fold(0, (s, w) => s + w.totalSets);
    final totalReps = shown.fold(0, (s, w) => s + w.totalReps);
    final totalVolume = shown.fold(0.0, (s, w) => s + w.totalVolume);
    final avgMinutes = shown.isEmpty
        ? 0
        : (totalMinutes / shown.length).round();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<_Period>(
          segments: const [
            ButtonSegment(value: _Period.week, label: Text('7 days')),
            ButtonSegment(value: _Period.month, label: Text('30 days')),
            ButtonSegment(value: _Period.all, label: Text('All time')),
          ],
          selected: {_period},
          onSelectionChanged: (s) => setState(() => _period = s.first),
        ),
        const SizedBox(height: 16),
        StatGrid(
          children: [
            StatCard(
              icon: Icons.check_circle_outline,
              value: '${shown.length}',
              label: 'Workouts',
            ),
            StatCard(
              icon: Icons.timer_outlined,
              value: formatDuration(totalMinutes),
              label: 'Total time (avg ${formatDuration(avgMinutes)})',
            ),
            StatCard(
              icon: Icons.repeat,
              value: '$totalSets',
              label: 'Sets ($totalReps reps)',
            ),
            StatCard(
              icon: Icons.scale_outlined,
              value: '${formatNumber(totalVolume)} kg',
              label: 'Volume lifted',
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.local_fire_department,
              color: Colors.deepOrange,
              size: 32,
            ),
            title: Text(
              '${_streak(all)} day streak',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('Consecutive days with a workout'),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Minutes per day (last 7 days)',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        _WeekChart(workouts: all),
        const SizedBox(height: 20),
        Text('Personal bests', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        ..._personalBests(all, theme),
      ],
    );
  }

  /// Heaviest weight and most reps in one set, per exercise.
  List<Widget> _personalBests(List<WorkoutLog> all, ThemeData theme) {
    final bestWeight = <String, double>{};
    final bestReps = <String, int>{};
    final timesDone = <String, int>{};
    for (final w in all) {
      for (final e in w.entries) {
        final name = e.exerciseName;
        timesDone[name] = (timesDone[name] ?? 0) + 1;
        for (final s in e.sets) {
          if (s.weightKg > (bestWeight[name] ?? 0)) {
            bestWeight[name] = s.weightKg;
          }
          if (s.reps > (bestReps[name] ?? 0)) bestReps[name] = s.reps;
        }
      }
    }
    final names = timesDone.keys.toList()
      ..sort((a, b) => timesDone[b]!.compareTo(timesDone[a]!));
    if (names.isEmpty) {
      return [const Text('No exercises logged yet.')];
    }
    return names
        .map(
          (name) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: const Icon(Icons.emoji_events_outlined),
              title: Text(name),
              subtitle: Text('Done in ${plural(timesDone[name]!, 'workout')}'),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    (bestWeight[name] ?? 0) > 0
                        ? '${formatNumber(bestWeight[name]!)} kg'
                        : 'Bodyweight',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    '${bestReps[name] ?? 0} reps max',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        )
        .toList();
  }
}

/// A simple bar chart built from Containers: one bar per day.
class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.workouts});

  final List<WorkoutLog> workouts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = dateOnly(DateTime.now());
    final days = List.generate(7, (i) => today.subtract(Duration(days: 6 - i)));
    final minutes = days
        .map(
          (d) => workouts
              .where((w) => isSameDay(w.date, d))
              .fold(0, (s, w) => s + w.durationMinutes),
        )
        .toList();
    final maxMinutes = minutes.fold(0, (m, v) => v > m ? v : m);
    const maxBarHeight = 120.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (i) {
            final value = minutes[i];
            final height = maxMinutes == 0
                ? 4.0
                : (value / maxMinutes) * maxBarHeight + 4;
            return Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value == 0 ? '' : '$value',
                    style: theme.textTheme.labelSmall,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: height,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: value == 0
                          ? theme.colorScheme.surfaceContainerHighest
                          : theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat('E').format(days[i]),
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
