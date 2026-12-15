import 'package:cloud_firestore/cloud_firestore.dart';

/// One exercise in the user's exercise list: `users/{uid}/exercises/{id}`.
class Exercise {
  final String id;
  final String name;
  final String muscleGroup;
  final String equipment;
  final String notes;
  final DateTime? createdAt;

  const Exercise({
    this.id = '',
    required this.name,
    required this.muscleGroup,
    this.equipment = '',
    this.notes = '',
    this.createdAt,
  });

  /// Muscle groups offered in the exercise form.
  static const muscleGroups = [
    'Chest',
    'Back',
    'Legs',
    'Shoulders',
    'Arms',
    'Core',
    'Cardio',
    'Full Body',
  ];

  factory Exercise.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Exercise(
      id: doc.id,
      name: data['name'] as String? ?? '',
      muscleGroup: data['muscleGroup'] as String? ?? 'Full Body',
      equipment: data['equipment'] as String? ?? '',
      notes: data['notes'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'muscleGroup': muscleGroup,
        'equipment': equipment,
        'notes': notes,
      };
}
