import 'package:cloud_firestore/cloud_firestore.dart';

/// An exercise inside a plan, with the target sets and reps.
class PlanExercise {
  final String exerciseId;
  final String exerciseName;
  final int targetSets;
  final int targetReps;

  const PlanExercise({
    required this.exerciseId,
    required this.exerciseName,
    required this.targetSets,
    required this.targetReps,
  });

  factory PlanExercise.fromMap(Map<String, dynamic> map) => PlanExercise(
        exerciseId: map['exerciseId'] as String? ?? '',
        exerciseName: map['exerciseName'] as String? ?? '',
        targetSets: (map['targetSets'] as num?)?.toInt() ?? 3,
        targetReps: (map['targetReps'] as num?)?.toInt() ?? 10,
      );

  Map<String, dynamic> toMap() => {
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'targetSets': targetSets,
        'targetReps': targetReps,
      };

  PlanExercise copyWith({int? targetSets, int? targetReps}) => PlanExercise(
        exerciseId: exerciseId,
        exerciseName: exerciseName,
        targetSets: targetSets ?? this.targetSets,
        targetReps: targetReps ?? this.targetReps,
      );
}

/// A workout plan: `users/{uid}/plans/{id}`.
class WorkoutPlan {
  final String id;
  final String name;
  final String description;
  final List<String> days;
  final List<PlanExercise> exercises;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const WorkoutPlan({
    this.id = '',
    required this.name,
    this.description = '',
    this.days = const [],
    this.exercises = const [],
    this.createdAt,
    this.updatedAt,
  });

  static const weekDays = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

  factory WorkoutPlan.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final rawExercises = data['exercises'] as List<dynamic>? ?? [];
    return WorkoutPlan(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      days: List<String>.from(data['days'] as List<dynamic>? ?? []),
      exercises: rawExercises
          .map((e) => PlanExercise.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'days': days,
        'exercises': exercises.map((e) => e.toMap()).toList(),
      };
}
