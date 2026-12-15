import 'package:flutter/material.dart';

import '../../models/workout_plan.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/validators.dart';
import '../../widgets/common.dart';
import '../../widgets/exercise_picker.dart';

/// Create a workout plan, or update one when [plan] is given.
class PlanFormScreen extends StatefulWidget {
  const PlanFormScreen({super.key, required this.db, this.plan});

  final FirestoreService db;
  final WorkoutPlan? plan;

  @override
  State<PlanFormScreen> createState() => _PlanFormScreenState();
}

class _PlanFormScreenState extends State<PlanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.plan?.name ?? '',
  );
  late final _descriptionController = TextEditingController(
    text: widget.plan?.description ?? '',
  );
  late final Set<String> _days = {...?widget.plan?.days};
  late final List<PlanExercise> _exercises = [...?widget.plan?.exercises];
  bool _saving = false;

  bool get _isEditing => widget.plan != null;

  /// Everything the user can change, as one string, to detect edits.
  String _snapshot() => [
    _nameController.text.trim(),
    _descriptionController.text.trim(),
    ...WorkoutPlan.weekDays.where(_days.contains),
    for (final e in _exercises)
      '${e.exerciseId}:${e.targetSets}x${e.targetReps}',
  ].join(';');

  /// The form as it was when the screen opened.
  late final String _initialSnapshot;

  @override
  void initState() {
    super.initState();
    _initialSnapshot = _snapshot();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _addExercise() async {
    final picked = await pickExercise(context, widget.db);
    if (picked == null) return;
    setState(() {
      _exercises.add(
        PlanExercise(
          exerciseId: picked.id,
          exerciseName: picked.name,
          targetSets: 3,
          targetReps: 10,
        ),
      );
    });
  }

  /// Small dialog to change the target sets and reps of one plan exercise.
  Future<void> _editTargets(int index) async {
    dismissKeyboard();
    final item = _exercises[index];
    final setsController = TextEditingController(text: '${item.targetSets}');
    final repsController = TextEditingController(text: '${item.targetReps}');
    final dialogKey = GlobalKey<FormState>();
    final updated = await showDialog<PlanExercise>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.exerciseName),
        content: Form(
          key: dialogKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: setsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Sets'),
                  validator: (v) =>
                      Validators.positiveInt(v, field: 'Sets', max: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: repsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Reps'),
                  validator: (v) =>
                      Validators.positiveInt(v, field: 'Reps', max: 200),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!dialogKey.currentState!.validate()) return;
              Navigator.pop(
                context,
                item.copyWith(
                  targetSets: int.parse(setsController.text.trim()),
                  targetReps: int.parse(repsController.text.trim()),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    // The controllers are not disposed here: the dialog still uses them
    // during its closing animation. They are garbage-collected afterwards.
    if (updated != null) setState(() => _exercises[index] = updated);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_exercises.isEmpty) {
      showMessage(
        context,
        'Add at least one exercise to the plan',
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    // Keep the days in week order.
    final days = WorkoutPlan.weekDays.where(_days.contains).toList();
    final plan = WorkoutPlan(
      id: widget.plan?.id ?? '',
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      days: days,
      exercises: _exercises,
    );
    try {
      if (_isEditing) {
        await widget.db.updatePlan(plan);
      } else {
        await widget.db.addPlan(plan);
      }
      if (!mounted) return;
      showMessage(context, _isEditing ? 'Plan updated' : 'Plan created');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return UnsavedChangesGuard(
      hasChanges: () => _snapshot() != _initialSnapshot,
      child: _buildScaffold(theme),
    );
  }

  Widget _buildScaffold(ThemeData theme) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit plan' : 'New plan')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Plan name *',
                  hintText: 'e.g. Push Day',
                ),
                validator: (v) => Validators.requiredField(v, 'Plan name'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),
              Text('Training days', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: WorkoutPlan.weekDays
                    .map(
                      (d) => FilterChip(
                        label: Text(d),
                        selected: _days.contains(d),
                        onSelected: (on) =>
                            setState(() => on ? _days.add(d) : _days.remove(d)),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Exercises (${_exercises.length})',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addExercise,
                    icon: const Icon(Icons.add),
                    label: const Text('Add'),
                  ),
                ],
              ),
              if (_exercises.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('No exercises added'),
                    subtitle: Text(
                      'Tap "Add" to choose from your exercise list.',
                    ),
                  ),
                )
              else
                ..._exercises.asMap().entries.map((entry) {
                  final i = entry.key;
                  final e = entry.value;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(child: Text('${i + 1}')),
                        title: Text(e.exerciseName),
                        subtitle: Text(
                          '${e.targetSets} sets × ${e.targetReps} reps  (tap to edit)',
                        ),
                        onTap: () => _editTargets(i),
                        trailing: IconButton(
                          tooltip: 'Remove',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () =>
                              setState(() => _exercises.removeAt(i)),
                        ),
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 24),
              LoadingButton(
                label: _isEditing ? 'Save changes' : 'Create plan',
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
