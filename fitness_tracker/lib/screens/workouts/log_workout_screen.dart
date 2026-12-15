import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/workout_log.dart';
import '../../models/workout_plan.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/common.dart';
import '../../widgets/exercise_picker.dart';

/// Records a workout: exercises, sets, reps, weight and duration.
///
/// - New empty workout: no arguments.
/// - From a plan: pass [plan]; its exercises and target sets/reps are pre-filled.
/// - Edit a logged workout: pass [existing].
class LogWorkoutScreen extends StatefulWidget {
  const LogWorkoutScreen({
    super.key,
    required this.db,
    this.plan,
    this.existing,
  });

  final FirestoreService db;
  final WorkoutPlan? plan;
  final WorkoutLog? existing;

  @override
  State<LogWorkoutScreen> createState() => _LogWorkoutScreenState();
}

/// Text controllers for one set row.
class _SetRow {
  _SetRow({String reps = '', String weight = ''})
    : reps = TextEditingController(text: reps),
      weight = TextEditingController(text: weight);

  final TextEditingController reps;
  final TextEditingController weight;

  void dispose() {
    reps.dispose();
    weight.dispose();
  }
}

/// One exercise being logged, with its set rows.
class _ExerciseBlock {
  _ExerciseBlock({required this.exerciseId, required this.exerciseName});

  final String exerciseId;
  final String exerciseName;
  final List<_SetRow> sets = [];
}

class _LogWorkoutScreenState extends State<LogWorkoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;
  late final TextEditingController _notesController;
  late DateTime _date;
  final List<_ExerciseBlock> _blocks = [];
  bool _saving = false;

  // Optional stopwatch that fills in the duration.
  Timer? _timer;
  int _elapsedSeconds = 0;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final plan = widget.plan;
    _titleController = TextEditingController(
      text: existing?.title ?? plan?.name ?? 'Workout',
    );
    _durationController = TextEditingController(
      text: existing != null ? '${existing.durationMinutes}' : '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _date = existing?.date ?? DateTime.now();

    if (existing != null) {
      for (final entry in existing.entries) {
        final block = _ExerciseBlock(
          exerciseId: entry.exerciseId,
          exerciseName: entry.exerciseName,
        );
        for (final s in entry.sets) {
          block.sets.add(
            _SetRow(
              reps: '${s.reps}',
              weight: s.weightKg == 0 ? '' : formatNumber(s.weightKg),
            ),
          );
        }
        _blocks.add(block);
      }
    } else if (plan != null) {
      for (final pe in plan.exercises) {
        final block = _ExerciseBlock(
          exerciseId: pe.exerciseId,
          exerciseName: pe.exerciseName,
        );
        for (var i = 0; i < pe.targetSets; i++) {
          block.sets.add(_SetRow(reps: '${pe.targetReps}'));
        }
        _blocks.add(block);
      }
    }
    _initialSnapshot = _snapshot();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _titleController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    for (final b in _blocks) {
      for (final s in b.sets) {
        s.dispose();
      }
    }
    super.dispose();
  }

  void _toggleTimer() {
    if (_timer != null) {
      _timer!.cancel();
      setState(() {
        _timer = null;
        final minutes = (_elapsedSeconds / 60).ceil();
        _durationController.text = '${minutes < 1 ? 1 : minutes}';
      });
    } else {
      setState(() {
        _timer = Timer.periodic(const Duration(seconds: 1), (_) {
          setState(() => _elapsedSeconds++);
        });
      });
    }
  }

  String get _elapsedText {
    final m = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Everything the user can change, as one string, to detect edits.
  String _snapshot() => [
    _titleController.text.trim(),
    _date.toIso8601String(),
    _durationController.text.trim(),
    _notesController.text.trim(),
    for (final b in _blocks) ...[
      b.exerciseId,
      for (final s in b.sets) '${s.reps.text.trim()}x${s.weight.text.trim()}',
      '|',
    ],
  ].join(';');

  /// The form as it was when the screen opened.
  late final String _initialSnapshot;

  /// True when something was changed since the screen opened (or the
  /// timer was used), so leaving would lose data.
  bool _hasChanges() => _elapsedSeconds > 0 || _snapshot() != _initialSnapshot;

  Future<void> _pickDate() async {
    dismissKeyboard();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(
        () => _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        ),
      );
    }
  }

  Future<void> _addExercise() async {
    final picked = await pickExercise(context, widget.db);
    if (picked == null) return;
    setState(() {
      _blocks.add(
        _ExerciseBlock(exerciseId: picked.id, exerciseName: picked.name)
          ..sets.add(_SetRow()),
      );
    });
  }

  void _removeBlock(int index) {
    final removed = _blocks[index];
    setState(() => _blocks.removeAt(index));
    _disposeLater(removed.sets);
  }

  /// Disposes controllers after the next frame, once their fields are gone.
  void _disposeLater(List<_SetRow> rows) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final r in rows) {
        r.dispose();
      }
    });
  }

  void _addSet(_ExerciseBlock block) {
    setState(() {
      // Copy the previous set's values to save typing.
      final last = block.sets.isNotEmpty ? block.sets.last : null;
      block.sets.add(
        _SetRow(reps: last?.reps.text ?? '', weight: last?.weight.text ?? ''),
      );
    });
  }

  void _removeSet(_ExerciseBlock block, int index) {
    final removed = block.sets[index];
    setState(() => block.sets.removeAt(index));
    _disposeLater([removed]);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final entries = _blocks
        .where((b) => b.sets.isNotEmpty)
        .map(
          (b) => LoggedExercise(
            exerciseId: b.exerciseId,
            exerciseName: b.exerciseName,
            sets: b.sets
                .map(
                  (s) => SetEntry(
                    reps: int.parse(s.reps.text.trim()),
                    weightKg: double.tryParse(s.weight.text.trim()) ?? 0,
                  ),
                )
                .toList(),
          ),
        )
        .toList();
    if (entries.isEmpty) {
      showMessage(
        context,
        'Add at least one exercise with one set',
        error: true,
      );
      return;
    }
    _timer?.cancel();
    setState(() => _saving = true);
    final log = WorkoutLog(
      id: widget.existing?.id ?? '',
      planId: widget.existing?.planId ?? widget.plan?.id,
      title: _titleController.text.trim(),
      date: _date,
      durationMinutes: int.parse(_durationController.text.trim()),
      notes: _notesController.text.trim(),
      entries: entries,
    );
    try {
      if (_isEditing) {
        await widget.db.updateWorkout(log);
      } else {
        await widget.db.addWorkout(log);
      }
      if (!mounted) return;
      showMessage(context, _isEditing ? 'Workout updated' : 'Workout saved 💪');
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
    // Asks before the back button / gesture throws away entered data.
    return UnsavedChangesGuard(
      hasChanges: _hasChanges,
      child: _buildScaffold(theme),
    );
  }

  Widget _buildScaffold(ThemeData theme) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit workout' : 'Log workout')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Workout title *'),
                validator: (v) => Validators.requiredField(v, 'Title'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today),
                      label: Text(formatDate(_date)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Duration (minutes) *',
                      ),
                      validator: (v) => Validators.positiveInt(
                        v,
                        field: 'Duration',
                        max: 600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 56,
                    child: FilledButton.tonalIcon(
                      onPressed: _toggleTimer,
                      icon: Icon(_timer == null ? Icons.timer : Icons.stop),
                      label: Text(
                        _timer == null && _elapsedSeconds == 0
                            ? 'Timer'
                            : _elapsedText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Exercises',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addExercise,
                    icon: const Icon(Icons.add),
                    label: const Text('Add exercise'),
                  ),
                ],
              ),
              if (_blocks.isEmpty)
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('No exercises yet'),
                    subtitle: Text('Tap "Add exercise" to record your sets.'),
                  ),
                ),
              ..._blocks.asMap().entries.map(
                (entry) => _buildBlock(entry.key, entry.value, theme),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'How did it feel?',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              LoadingButton(
                label: _isEditing ? 'Save changes' : 'Save workout',
                loading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBlock(int index, _ExerciseBlock block, ThemeData theme) {
    return Padding(
      key: ObjectKey(block),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      block.exerciseName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove exercise',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _removeBlock(index),
                  ),
                ],
              ),
              ...block.sets.asMap().entries.map((s) {
                final i = s.key;
                final row = s.value;
                return Padding(
                  key: ObjectKey(row),
                  padding: const EdgeInsets.only(top: 8, right: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 48,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text('Set ${i + 1}'),
                        ),
                      ),
                      Expanded(
                        child: TextFormField(
                          controller: row.reps,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Reps',
                            isDense: true,
                          ),
                          validator: (v) => Validators.positiveInt(
                            v,
                            field: 'Reps',
                            max: 500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: row.weight,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Kg',
                            isDense: true,
                          ),
                          validator: (v) =>
                              Validators.optionalNumber(v, field: 'Weight'),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove set',
                        icon: const Icon(Icons.close),
                        onPressed: () => _removeSet(block, i),
                      ),
                    ],
                  ),
                );
              }),
              TextButton.icon(
                onPressed: () => _addSet(block),
                icon: const Icon(Icons.add),
                label: const Text('Add set'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
