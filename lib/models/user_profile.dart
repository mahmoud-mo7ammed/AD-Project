import 'package:cloud_firestore/cloud_firestore.dart';

/// The profile document stored at `users/{uid}`.
class UserProfile {
  final String uid;
  final String name;
  final String email;
  final int? age;
  final double? weightKg;
  final double? heightCm;
  final String goal;
  final DateTime? createdAt;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.age,
    this.weightKg,
    this.heightCm,
    this.goal = '',
    this.createdAt,
  });

  factory UserProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return UserProfile(
      uid: doc.id,
      name: data['name'] as String? ?? '',
      email: data['email'] as String? ?? '',
      age: (data['age'] as num?)?.toInt(),
      weightKg: (data['weightKg'] as num?)?.toDouble(),
      heightCm: (data['heightCm'] as num?)?.toDouble(),
      goal: data['goal'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Fields the user is allowed to edit from the profile screen.
  Map<String, dynamic> toEditableMap() => {
        'name': name,
        'age': age,
        'weightKg': weightKg,
        'heightCm': heightCm,
        'goal': goal,
      };

  /// Body Mass Index, or null when weight or height is missing.
  double? get bmi {
    if (weightKg == null || heightCm == null || heightCm == 0) return null;
    final m = heightCm! / 100;
    return weightKg! / (m * m);
  }
}
