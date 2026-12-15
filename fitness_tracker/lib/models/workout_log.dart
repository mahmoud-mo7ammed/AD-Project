import 'package:cloud_firestore/cloud_firestore.dart';

/// One performed set: how many reps, with what weight.
class SetEntry {
  final int reps;
  final double weightKg;

  const SetEntry({required this.reps, this.weightKg = 0});

  factory SetEntry.fromMap(Map<String, dynamic> map) => SetEntry(
        reps: (map['reps'] as num?)?.toInt() ?? 0,
        weightKg: (map['weightKg'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toMap() => {'reps': reps, 'weightKg': weightKg};
}

/// An exercise performed during a workout, with all its sets.
class LoggedExercise {
  final String exerciseId;
  final String exerciseName;
  final List<SetEntry> sets;

  const LoggedExercise({
    required this.exerciseId,
    required this.exerciseName,
    this.sets = const [],
  });

  factory LoggedExercise.fromMap(Map<String, dynamic> map) => LoggedExercise(
        exerciseId: map['exerciseId'] as String? ?? '',
        exerciseName: map['exerciseName'] as String? ?? '',
        sets: (map['sets'] as List<dynamic>? ?? [])
            .map((s) => SetEntry.fromMap(Map<String, dynamic>.from(s as Map)))
            .toList(),
      );

  Map<String, dynamic> toMap() => {
        'exerciseId': exerciseId,
        'exerciseName': exerciseName,
        'sets': sets.map((s) => s.toMap()).toList(),
      };

  int get totalReps => sets.fold(0, (total, s) => total + s.reps);
  double get volume => sets.fold(0.0, (total, s) => total + s.reps * s.weightKg);
  double get bestWeight =>
      sets.fold(0.0, (best, s) => s.weightKg > best ? s.weightKg : best);
}

/// One completed workout session: `users/{uid}/workouts/{id}`.
/// This collection is the workout history.
class WorkoutLog {
  final String id;
  final String? planId;
  final String title;
  final DateTime date;
  final int durationMinutes;
  final String notes;
  final List<LoggedExercise> entries;

  const WorkoutLog({
    this.id = '',
    this.planId,
    required this.title,
    required this.date,
    required this.durationMinutes,
    this.notes = '',
    this.entries = const [],
  });

  factory WorkoutLog.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return WorkoutLog(
      id: doc.id,
      planId: data['planId'] as String?,
      title: data['title'] as String? ?? 'Workout',
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      durationMinutes: (data['durationMinutes'] as num?)?.toInt() ?? 0,
      notes: data['notes'] as String? ?? '',
      entries: (data['entries'] as List<dynamic>? ?? [])
          .map((e) =>
              LoggedExercise.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  /// Totals are stored too, so lists and summaries can read them directly.
  Map<String, dynamic> toMap() => {
        'planId': planId,
        'title': title,
        'date': Timestamp.fromDate(date),
        'durationMinutes': durationMinutes,
        'notes': notes,
        'entries': entries.map((e) => e.toMap()).toList(),
        'totalSets': totalSets,
        'totalReps': totalReps,
        'totalVolume': totalVolume,
      };

  int get totalSets => entries.fold(0, (total, e) => total + e.sets.length);
  int get totalReps => entries.fold(0, (total, e) => total + e.totalReps);
  double get totalVolume => entries.fold(0.0, (total, e) => total + e.volume);
}
