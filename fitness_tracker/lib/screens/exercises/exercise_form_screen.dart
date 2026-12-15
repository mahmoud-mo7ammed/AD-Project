import 'package:flutter/material.dart';

import '../../models/exercise.dart';
import '../../services/firestore_service.dart';
import '../../utils/error_messages.dart';
import '../../utils/validators.dart';
import '../../widgets/common.dart';

/// Create a new exercise, or update an existing one when [exercise] is given.
class ExerciseFormScreen extends StatefulWidget {
  const ExerciseFormScreen({super.key, required this.db, this.exercise});

  final FirestoreService db;
  final Exercise? exercise;

  @override
  State<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends State<ExerciseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.exercise?.name ?? '',
  );
  late final _equipmentController = TextEditingController(
    text: widget.exercise?.equipment ?? '',
  );
  late final _notesController = TextEditingController(
    text: widget.exercise?.notes ?? '',
  );
  late String _muscleGroup = widget.exercise?.muscleGroup ?? 'Chest';
  bool _saving = false;

  bool get _isEditing => widget.exercise != null;

  /// Everything the user can change, as one string, to detect edits.
  String _snapshot() => [
    _nameController.text.trim(),
    _muscleGroup,
    _equipmentController.text.trim(),
    _notesController.text.trim(),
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
    _equipmentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final exercise = Exercise(
      id: widget.exercise?.id ?? '',
      name: _nameController.text.trim(),
      muscleGroup: _muscleGroup,
      equipment: _equipmentController.text.trim(),
      notes: _notesController.text.trim(),
    );
    try {
      if (_isEditing) {
        await widget.db.updateExercise(exercise);
      } else {
        await widget.db.addExercise(exercise);
      }
      if (!mounted) return;
      showMessage(context, _isEditing ? 'Exercise updated' : 'Exercise added');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await confirmDelete(
      context,
      title: 'Delete exercise?',
      message: '"${widget.exercise!.name}" will be removed from your list.',
    );
    if (!ok) return;
    try {
      await widget.db.deleteExercise(widget.exercise!.id);
      if (!mounted) return;
      showMessage(context, 'Exercise deleted');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return UnsavedChangesGuard(
      hasChanges: () => _snapshot() != _initialSnapshot,
      child: _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    // Keep an unknown stored group selectable instead of crashing the dropdown.
    final groups = {...Exercise.muscleGroups, _muscleGroup}.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit exercise' : 'New exercise'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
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
                decoration: const InputDecoration(labelText: 'Exercise name *'),
                validator: (v) => Validators.requiredField(v, 'Exercise name'),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _muscleGroup,
                decoration: const InputDecoration(labelText: 'Muscle group *'),
                items: groups
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) => setState(() => _muscleGroup = v!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _equipmentController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Equipment',
                  hintText: 'e.g. Barbell, Dumbbells, Bodyweight',
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Form tips, machine settings...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              LoadingButton(
                label: _isEditing ? 'Save changes' : 'Add exercise',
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
