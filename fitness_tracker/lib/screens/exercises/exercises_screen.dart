import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../widgets/common.dart';
import 'exercise_form_screen.dart';

/// The user's exercise list (Read), with search and a muscle-group filter.
class ExercisesScreen extends StatefulWidget {
  const ExercisesScreen({super.key, required this.db});

  final FirestoreService db;

  @override
  State<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends State<ExercisesScreen> {
  late final Stream<List<Exercise>> _stream = widget.db.watchExercises();
  String _search = '';
  String? _group; // null = all groups

  void _openForm([Exercise? exercise]) {
    dismissKeyboard();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseFormScreen(db: widget.db, exercise: exercise),
      ),
    );
  }

  Future<void> _delete(Exercise exercise) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete exercise?',
      message:
          '"${exercise.name}" will be removed from your exercise list. '
          'Plans and past workouts that use it keep their copy.',
    );
    if (!ok) return;
    try {
      await widget.db.deleteExercise(exercise.id);
      if (mounted) showMessage(context, 'Exercise deleted');
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Exercises')),
      floatingActionButton: FloatingActionButton(
        // No hero animation: several tabs each have a button, and a shared
        // default tag makes Flutter throw when a new screen opens.
        heroTag: null,
        tooltip: 'Add exercise',
        onPressed: _openForm,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search exercises',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) =>
                  setState(() => _search = v.trim().toLowerCase()),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _group == null,
                    onSelected: (_) => setState(() => _group = null),
                  ),
                ),
                ...Exercise.muscleGroups.map(
                  (g) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(g),
                      selected: _group == g,
                      onSelected: (_) => setState(() => _group = g),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Exercise>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErrorView(message: friendlyError(snap.error!));
                }
                if (!snap.hasData) return const LoadingView();
                final all = snap.data!;
                if (all.isEmpty) {
                  return EmptyState(
                    icon: Icons.fitness_center,
                    title: 'No exercises yet',
                    message: 'Add the exercises you do to use them in plans and workouts.',
                    actionLabel: 'Add exercise',
                    onAction: _openForm,
                  );
                }
                final shown = all.where((e) {
                  final matchesGroup =
                      _group == null || e.muscleGroup == _group;
                  final matchesSearch =
                      _search.isEmpty || e.name.toLowerCase().contains(_search);
                  return matchesGroup && matchesSearch;
                }).toList();
                if (shown.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    title: 'No matches',
                    message: 'Try another search or muscle group.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final e = shown[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(e.muscleGroup.characters.first),
                        ),
                        title: Text(e.name),
                        subtitle: Text(
                          [
                            e.muscleGroup,
                            if (e.equipment.isNotEmpty) e.equipment,
                          ].join(' • '),
                        ),
                        onTap: () => _openForm(e),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') _openForm(e);
                            if (value == 'delete') _delete(e);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
