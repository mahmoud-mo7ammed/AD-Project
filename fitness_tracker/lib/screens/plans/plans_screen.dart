import 'package:flutter/material.dart';

import '../../models/workout_plan.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import 'plan_details_screen.dart';
import 'plan_form_screen.dart';

/// Lists the user's workout plans (Read).
class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key, required this.db});

  final FirestoreService db;

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  late final Stream<List<WorkoutPlan>> _stream = widget.db.watchPlans();

  void _create() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PlanFormScreen(db: widget.db)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Workout Plans')),
      floatingActionButton: FloatingActionButton(
        // No hero animation: several tabs each have a button, and a shared
        // default tag makes Flutter throw when a new screen opens.
        heroTag: null,
        tooltip: 'New plan',
        onPressed: _create,
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<WorkoutPlan>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(message: friendlyError(snap.error!));
          }
          if (!snap.hasData) return const LoadingView();
          final plans = snap.data!;
          if (plans.isEmpty) {
            return EmptyState(
              icon: Icons.event_note,
              title: 'No plans yet',
              message:
                  'Create a plan like "Push Day" or "Full Body" '
                  'and pick the exercises, sets and reps.',
              actionLabel: 'Create plan',
              onAction: _create,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            itemCount: plans.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final p = plans[i];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          PlanDetailsScreen(db: widget.db, planId: p.id),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                p.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              plural(p.exercises.length, 'exercise'),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                        if (p.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            p.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (p.days.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: p.days
                                .map(
                                  (d) => Chip(
                                    label: Text(d),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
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
