import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/exercise.dart';
import '../models/user_profile.dart';
import '../models/workout_log.dart';
import '../models/workout_plan.dart';

/// All Cloud Firestore reads and writes for one signed-in user.
///
/// Every record lives under `users/{uid}`, so the security rules can
/// allow each user to reach only their own data.
class FirestoreService {
  FirestoreService(this.uid);

  final String uid;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(uid);
  CollectionReference<Map<String, dynamic>> get _exercises =>
      _userDoc.collection('exercises');
  CollectionReference<Map<String, dynamic>> get _plans =>
      _userDoc.collection('plans');
  CollectionReference<Map<String, dynamic>> get _workouts =>
      _userDoc.collection('workouts');

  // ---------------- Profile ----------------

  Future<void> createProfile({required String name, required String email}) {
    return _userDoc.set({
      'name': name,
      'email': email,
      'age': null,
      'weightKg': null,
      'heightCm': null,
      'goal': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<UserProfile?> watchProfile() => _userDoc.snapshots().map(
    (doc) => doc.exists ? UserProfile.fromDoc(doc) : null,
  );

  Future<void> updateProfile(UserProfile profile) {
    // merge: true also recreates the document if it was missing.
    return _userDoc.set(profile.toEditableMap(), SetOptions(merge: true));
  }

  // ---------------- Exercises (CRUD) ----------------

  Stream<List<Exercise>> watchExercises() => _exercises
      .orderBy('name')
      .snapshots()
      .map((snap) => snap.docs.map(Exercise.fromDoc).toList());

  Future<void> addExercise(Exercise exercise) {
    return _exercises.add({
      ...exercise.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateExercise(Exercise exercise) {
    return _exercises.doc(exercise.id).update(exercise.toMap());
  }

  Future<void> deleteExercise(String id) => _exercises.doc(id).delete();

  /// Gives a new account a few common exercises so the lists are not empty.
  Future<void> seedStarterExercises() {
    const starters = [
      Exercise(name: 'Bench Press', muscleGroup: 'Chest', equipment: 'Barbell'),
      Exercise(name: 'Push-up', muscleGroup: 'Chest', equipment: 'Bodyweight'),
      Exercise(name: 'Pull-up', muscleGroup: 'Back', equipment: 'Bar'),
      Exercise(name: 'Barbell Row', muscleGroup: 'Back', equipment: 'Barbell'),
      Exercise(name: 'Squat', muscleGroup: 'Legs', equipment: 'Barbell'),
      Exercise(name: 'Lunges', muscleGroup: 'Legs', equipment: 'Dumbbells'),
      Exercise(
        name: 'Shoulder Press',
        muscleGroup: 'Shoulders',
        equipment: 'Dumbbells',
      ),
      Exercise(name: 'Bicep Curl', muscleGroup: 'Arms', equipment: 'Dumbbells'),
      Exercise(name: 'Plank', muscleGroup: 'Core', equipment: 'Bodyweight'),
      Exercise(name: 'Running', muscleGroup: 'Cardio', equipment: 'Treadmill'),
    ];
    final batch = _db.batch();
    for (final e in starters) {
      batch.set(_exercises.doc(), {
        ...e.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return batch.commit();
  }

  // ---------------- Workout plans (CRUD) ----------------

  Stream<List<WorkoutPlan>> watchPlans() => _plans
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(WorkoutPlan.fromDoc).toList());

  Stream<WorkoutPlan?> watchPlan(String id) => _plans
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? WorkoutPlan.fromDoc(doc) : null);

  Future<void> addPlan(WorkoutPlan plan) {
    return _plans.add({
      ...plan.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updatePlan(WorkoutPlan plan) {
    return _plans.doc(plan.id).update({
      ...plan.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletePlan(String id) => _plans.doc(id).delete();

  // ---------------- Workout log / history (CRUD) ----------------

  Stream<List<WorkoutLog>> watchWorkouts() => _workouts
      .orderBy('date', descending: true)
      .snapshots()
      .map((snap) => snap.docs.map(WorkoutLog.fromDoc).toList());

  Stream<WorkoutLog?> watchWorkout(String id) => _workouts
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? WorkoutLog.fromDoc(doc) : null);

  Future<void> addWorkout(WorkoutLog log) {
    return _workouts.add({
      ...log.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateWorkout(WorkoutLog log) {
    return _workouts.doc(log.id).update(log.toMap());
  }

  Future<void> deleteWorkout(String id) => _workouts.doc(id).delete();
}
