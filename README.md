# Fitness and Workout Tracker (P14)

System Analysis & Design project: a Flutter + Firebase Android app for creating workout plans, logging workouts (sets, reps, weight, duration), keeping a workout history and viewing progress summaries.

**Team:** Mahmoud Mohamed Hamdy (224101560), Youssef Mahmoud Salah (224101567)

## Features
- Firebase Authentication: register, login, logout, password reset
- Exercise list: add, edit, delete, search, filter by muscle group
- Workout plans: create, edit, delete, schedule on week days, start a workout from a plan
- Workout log: sets × reps × weight per exercise, duration with a built-in timer
- Workout history: view details, edit, delete (swipe)
- Progress: totals for 7 days / 30 days / all time, 7-day chart, streak, personal bests
- Firestore security rules: each user can only access their own data

## Documentation
- [docs/PROJECT_DOCUMENTATION.md](docs/PROJECT_DOCUMENTATION.md): requirements, use-case and navigation diagrams, Firestore design, test plan, AI-use declaration
- [docs/CODE_GUIDE_AR.md](docs/CODE_GUIDE_AR.md): code walkthrough (Arabic)

## Run it
Requirements: Flutter SDK, Android Studio (emulator), Firebase CLI, FlutterFire CLI.

```powershell
flutter pub get
flutterfire configure          # select your Firebase project, Android + Web
firebase deploy --only firestore:rules
flutter run
```

In the Firebase Console, enable **Authentication → Email/Password** and create a **Firestore Database**.

## Structure
```
lib/
  main.dart, app.dart
  models/      user_profile, exercise, workout_plan, workout_log
  services/    auth_service, firestore_service
  screens/     auth, home, exercises, plans, workouts, progress, profile
  utils/       validators, error_messages, formatters
  widgets/     common widgets, exercise picker
firestore.rules
```
