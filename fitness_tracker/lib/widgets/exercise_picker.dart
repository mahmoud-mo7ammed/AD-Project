import 'package:flutter/material.dart';

import '../models/exercise.dart';
import '../services/firestore_service.dart';
import '../utils/error_messages.dart';
import 'common.dart';

/// Opens a bottom sheet listing the user's exercises and returns the one tapped.
Future<Exercise?> pickExercise(BuildContext context, FirestoreService db) {
  dismissKeyboard();
  return showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (context, scrollController) => StreamBuilder<List<Exercise>>(
        stream: db.watchExercises(),
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(message: friendlyError(snap.error!));
          }
          if (!snap.hasData) return const LoadingView();
          final exercises = snap.data!;
          if (exercises.isEmpty) {
            return const EmptyState(
              icon: Icons.fitness_center,
              title: 'No exercises',
              message: 'Add exercises in the Exercises tab first.',
            );
          }
          return ListView.builder(
            controller: scrollController,
            itemCount: exercises.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Choose an exercise',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                );
              }
              final e = exercises[i - 1];
              return ListTile(
                leading: const Icon(Icons.fitness_center),
                title: Text(e.name),
                subtitle: Text(e.muscleGroup),
                onTap: () => Navigator.pop(context, e),
              );
            },
          );
        },
      ),
    ),
  );
}
