import 'package:fitness_tracker/models/workout_log.dart';
import 'package:fitness_tracker/utils/formatters.dart';
import 'package:fitness_tracker/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('user@example.com'), isNull);
    });

    test('password needs at least 6 characters', () {
      expect(Validators.password('123'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('positiveInt range', () {
      expect(Validators.positiveInt('0', field: 'Reps'), isNotNull);
      expect(Validators.positiveInt('abc', field: 'Reps'), isNotNull);
      expect(Validators.positiveInt('12', field: 'Reps'), isNull);
    });

    test('optionalNumber allows empty', () {
      expect(Validators.optionalNumber(''), isNull);
      expect(Validators.optionalNumber('-5'), isNotNull);
      expect(Validators.optionalNumber('42.5'), isNull);
    });
  });

  test('workout totals', () {
    final log = WorkoutLog(
      title: 'Push',
      date: DateTime(2026, 12, 15),
      durationMinutes: 45,
      entries: const [
        LoggedExercise(exerciseId: 'a', exerciseName: 'Bench', sets: [
          SetEntry(reps: 10, weightKg: 50),
          SetEntry(reps: 8, weightKg: 60),
        ]),
        LoggedExercise(exerciseId: 'b', exerciseName: 'Push-up', sets: [
          SetEntry(reps: 20),
        ]),
      ],
    );
    expect(log.totalSets, 3);
    expect(log.totalReps, 38);
    expect(log.totalVolume, 980); // 10*50 + 8*60
  });

  test('formatDuration', () {
    expect(formatDuration(40), '40m');
    expect(formatDuration(60), '1h');
    expect(formatDuration(75), '1h 15m');
  });
}
