# P14 – Fitness and Workout Tracker

**Course:** System Analysis & Design – Project
**Team:** Mahmoud Mohamed Hamdy (224101560), Youssef Mahmoud Salah (224101567)
**Technology:** Flutter, Dart, Android Studio, Firebase Authentication, Cloud Firestore
**Source control:** Git and GitHub
**Submission date:** 16 December 2026

---

## 1. Problem and target users

### The problem
People who train at the gym or at home often track their workouts on paper or in their heads. They forget which exercises they did, what weight they lifted last time, and how often they actually trained this month. Without a record they cannot see whether they are improving, and they lose motivation.

### The solution
Fitness Tracker is an Android app where each user keeps:
- their own **exercise list**;
- **workout plans** (for example "Push Day") with target sets and reps, scheduled on chosen week days;
- a **workout log** of every session: sets, repetitions, weight and duration;
- a **workout history** they can open, edit or delete;
- **progress summaries**: totals, a 7-day chart, a training streak and personal bests.

Data is stored in Cloud Firestore and linked to the user's Firebase account, so it is kept after the app is closed and is available on any device after login.

### Target users
| User type | Description | What they can do |
|---|---|---|
| **Guest** (not logged in) | Someone who opened the app | Register, log in, request a password-reset email. No access to any fitness data. |
| **Registered user** (trainee) | A person who trains and wants to track it | Everything below, on **their own data only**. |

There is one main role. Each user's data is private (enforced by the Firestore security rules in section 6).

---

## 2. Functional requirements

### Project-specific requirements (from the catalog)
| # | Catalog requirement | How the app meets it | Screen(s) |
|---|---|---|---|
| R1 | Create and manage workout plans | Create, view, edit and delete plans with name, description, training days and exercises with target sets × reps | Plans, Plan form, Plan details |
| R2 | Maintain an exercise list | Add, edit, delete, search and filter exercises by muscle group. New accounts get 10 starter exercises. | Exercises, Exercise form |
| R3 | Record sets, repetitions and workout duration | The log screen records every set (reps + optional weight in kg) for each exercise, and the duration in minutes (typed or measured with the built-in timer) | Log workout |
| R4 | Maintain workout history | All workouts listed newest first. Open one for details, edit it, or delete it (swipe or delete button). | History, Workout details |
| R5 | Display progress summaries | Workouts, time, sets, reps and volume for 7 days / 30 days / all time; 7-day minutes chart; day streak; personal bests per exercise | Progress, Home |

### Common technical requirements
| Requirement | Where it is implemented |
|---|---|
| Registration, login, logout, password reset (Firebase Auth) | `lib/services/auth_service.dart`, `lib/screens/auth/*`, Profile screen |
| Input validation with clear messages | `lib/utils/validators.dart`, used by every form |
| Readable error messages (wrong password, no network, permission denied…) | `lib/utils/error_messages.dart` |
| Logged-out users cannot reach protected screens | `lib/screens/auth/auth_gate.dart` |
| Cloud Firestore CRUD | `lib/services/firestore_service.dart` |
| Loading indicators, empty states, confirmation before delete | `lib/widgets/common.dart` |
| Security rules | `firestore.rules` |
| Code organized in files and folders | See section 8 |

### Non-functional requirements
- **Persistence:** all data is in Cloud Firestore; it remains after closing and reopening the app.
- **Privacy:** a user can never read or change another user's data.
- **Usability:** consistent Material 3 design, bottom navigation, clear feedback (SnackBars) after every action.
- **Reliability:** every asynchronous action shows a loading state and handles failure.

---

## 3. Screen list

| # | Screen | Purpose | Protected? |
|---|---|---|---|
| 1 | Login | Email + password login, links to Register and Forgot password | No |
| 2 | Register | Name, email, password, confirm password | No |
| 3 | Forgot password | Sends a Firebase password-reset email | No |
| 4 | Home (dashboard) | Greeting, last-7-days stats, today's plans, recent workouts, "Log workout" button | Yes |
| 5 | Exercises | Exercise list with search and muscle-group filter | Yes |
| 6 | Exercise form | Add / edit / delete an exercise | Yes |
| 7 | Workout Plans | List of plans with days and exercise count | Yes |
| 8 | Plan form | Create / edit a plan, choose days and exercises, set target sets × reps | Yes |
| 9 | Plan details | View plan, edit, delete, **Start workout** | Yes |
| 10 | Log workout | Record exercises, sets, reps, weight, duration (with timer), date, notes. Also used to edit a logged workout. | Yes |
| 11 | Workout history | All logged workouts, swipe to delete | Yes |
| 12 | Workout details | Full sets table and totals, edit, delete | Yes |
| 13 | Progress | Summaries, chart, streak, personal bests | Yes |
| 14 | Profile | Account info, age, weight, height, BMI, goal, password reset, logout | Yes |
| 15 | Edit profile | Update profile fields | Yes |

The five minimum screens required by the project document (home, login, registration, profile, main function) are all included.

### Screenshots

Real screen captures of the running app on an Android emulator (Pixel 8), taken on 15 Dec 2026. All files are in [`screenshots/`](screenshots/).

| Login | Register | Home | Exercises |
|---|---|---|---|
| ![Login](screenshots/01_login.png) | ![Register](screenshots/02_register.png) | ![Home](screenshots/03_home.png) | ![Exercises](screenshots/04_exercises.png) |

| Exercise filter (Legs) | New exercise | Workout plans | Plan details |
|---|---|---|---|
| ![Filter](screenshots/05_exercises_filter.png) | ![Exercise form](screenshots/06_exercise_form.png) | ![Plans](screenshots/07_plans.png) | ![Plan details](screenshots/08_plan_details.png) |

| Edit plan | Log workout | Workout history | Workout details |
|---|---|---|---|
| ![Plan form](screenshots/09_plan_form.png) | ![Log workout](screenshots/10_log_workout.png) | ![History](screenshots/11_history.png) | ![Workout details](screenshots/12_workout_details.png) |

| Progress | Personal bests | Profile | Edit profile |
|---|---|---|---|
| ![Progress](screenshots/13_progress.png) | ![Personal bests](screenshots/14_progress_bests.png) | ![Profile](screenshots/15_profile.png) | ![Edit profile](screenshots/16_edit_profile.png) |

| Forgot password | Workout deleted while open | Plan deleted while open |
|---|---|---|
| ![Forgot password](screenshots/17_forgot_password.png) | ![Workout not found](screenshots/18_workout_not_found.png) | ![Plan not found](screenshots/19_plan_not_found.png) |

---

## 4. Use-case diagram

![Use-case diagram](diagrams/use_case.png)

Source: [`diagrams/use_case.mmd`](diagrams/use_case.mmd) (Mermaid, the same diagram as text).

**Notes**
- A Guest becomes a Registered User after a successful login or registration.
- "Start workout from plan" extends "Log a workout": the log form is pre-filled with the plan's exercises and target sets/reps.
- All Registered User use cases act only on that user's own data.

---

## 5. Navigation diagram

![Navigation diagram](diagrams/navigation.png)

Source: [`diagrams/navigation.mmd`](diagrams/navigation.mmd) (Mermaid, the same diagram as text).

---

## 6. Firestore database design

### Structure
All data for a user is stored **under that user's document**, `users/{uid}`, where `uid` is the Firebase Authentication user id. This links every record to its owner and makes the security rules simple.

```
users (collection)
└── {uid} (document)            ← profile
    ├── exercises (subcollection)
    │   └── {exerciseId}
    ├── plans (subcollection)
    │   └── {planId}
    └── workouts (subcollection) ← workout log / history
        └── {workoutId}
```

### `users/{uid}` – profile
| Field | Type | Example | Notes |
|---|---|---|---|
| name | string | "Mahmoud Hamdy" | required |
| email | string | "mahmoud@example.com" | copied from Auth |
| age | number \| null | 21 | optional |
| weightKg | number \| null | 78.5 | optional |
| heightCm | number \| null | 178 | optional; with weight gives BMI |
| goal | string | "Lose 5 kg" | optional |
| createdAt | timestamp | 15 Dec 2026 10:02 | server time |

### `users/{uid}/exercises/{exerciseId}` – exercise list
| Field | Type | Example |
|---|---|---|
| name | string | "Bench Press" |
| muscleGroup | string | "Chest" (Chest, Back, Legs, Shoulders, Arms, Core, Cardio, Full Body) |
| equipment | string | "Barbell" |
| notes | string | "Keep elbows at 45°" |
| createdAt | timestamp | server time |

### `users/{uid}/plans/{planId}` – workout plans
| Field | Type | Example |
|---|---|---|
| name | string | "Push Day" |
| description | string | "Chest, shoulders and triceps" |
| days | array\<string\> | ["Sat", "Tue"] |
| exercises | array\<map\> | see below |
| createdAt | timestamp | server time |
| updatedAt | timestamp | server time |

Each item of `exercises`:
| Field | Type | Example |
|---|---|---|
| exerciseId | string | "a8Fk2…" |
| exerciseName | string | "Bench Press" |
| targetSets | number | 4 |
| targetReps | number | 10 |

### `users/{uid}/workouts/{workoutId}` – workout log and history
| Field | Type | Example |
|---|---|---|
| title | string | "Push Day" |
| planId | string \| null | "Xy91…" (null if not from a plan) |
| date | timestamp | 15 Dec 2026 18:30 |
| durationMinutes | number | 55 |
| notes | string | "Felt strong" |
| entries | array\<map\> | see below |
| totalSets | number | 12 |
| totalReps | number | 104 |
| totalVolume | number | 3850 (sum of reps × kg) |
| createdAt | timestamp | server time |

Each item of `entries`:
| Field | Type | Example |
|---|---|---|
| exerciseId | string | "a8Fk2…" |
| exerciseName | string | "Bench Press" |
| sets | array\<map\> | `[{reps: 10, weightKg: 60}, {reps: 8, weightKg: 65}]` |

**Design decisions**
- **Names are copied** into plans and workouts (`exerciseName`). If an exercise is later renamed or deleted, past workouts still show what was actually done. History should not change.
- **Totals are stored** with each workout, so the history list and summaries can show them without recalculating.
- Sets are stored **inside** the workout document (not in their own collection) because they are always read together with the workout.

### Example document (JSON)
```json
// users/Qm3…/workouts/7Hb…
{
  "title": "Push Day",
  "planId": "Xy91…",
  "date": "2026-12-15T18:30:00Z",
  "durationMinutes": 55,
  "notes": "Felt strong",
  "entries": [
    { "exerciseId": "a8F…", "exerciseName": "Bench Press",
      "sets": [ { "reps": 10, "weightKg": 60 }, { "reps": 8, "weightKg": 65 } ] },
    { "exerciseId": "c2D…", "exerciseName": "Push-up",
      "sets": [ { "reps": 20, "weightKg": 0 } ] }
  ],
  "totalSets": 3,
  "totalReps": 38,
  "totalVolume": 1120
}
```

### Security rules (`firestore.rules`)
- A request is allowed only if `request.auth.uid == uid` of the document path. A user cannot read or change anyone else's data.
- On create/update the rules also check required fields: names and titles are non-empty strings, a plan has at least one exercise, a workout has a timestamp `date`, a positive whole-number `durationMinutes`, and at least one entry.
- Every path not listed is denied by default. The database is **not** in test mode.

---

## 7. CRUD operations

| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| Profile | On registration | Profile and Home screens | Edit profile | – |
| Exercise | Exercise form (+ 10 starter exercises at registration) | Exercises list, exercise picker | Exercise form | List menu or form, with confirmation |
| Workout plan | Plan form | Plans list, Plan details, Home ("today's plans") | Plan form (Edit) | Plan details, with confirmation |
| Workout (log) | Log workout (empty or from a plan) | History, Workout details, Home, Progress | Log workout in edit mode | Swipe in History or button in details, with confirmation |

All lists use Firestore real-time streams (`snapshots()`), so the screen updates right after any change.

---

## 8. Code organization

```
lib/
├── main.dart                 Firebase.initializeApp, then runApp
├── app.dart                  MaterialApp and theme
├── firebase_options.dart     generated by `flutterfire configure`
├── models/                   data classes + Firestore mapping
│   ├── user_profile.dart
│   ├── exercise.dart
│   ├── workout_plan.dart
│   └── workout_log.dart
├── services/
│   ├── auth_service.dart     Firebase Authentication
│   └── firestore_service.dart  all Firestore CRUD
├── screens/
│   ├── auth/       auth_gate, login, register, forgot_password
│   ├── home/       home_shell (bottom navigation), home
│   ├── exercises/  exercises list, exercise form
│   ├── plans/      plans list, plan form, plan details
│   ├── workouts/   log workout, history, workout details
│   ├── progress/   progress
│   └── profile/    profile + edit profile
├── utils/          validators, error messages, formatters
└── widgets/        shared widgets (loading, empty state, confirm dialog, exercise picker)
firestore.rules     Firestore security rules
test/               unit tests for validators and workout totals
```

---

## 9. Error handling

| Situation | What the user sees |
|---|---|
| Empty or invalid form field | Red message under the field (e.g. "Enter a valid email", "Reps must be between 1 and 500") |
| Wrong email or password | SnackBar: "Incorrect email or password." |
| Email already registered | SnackBar: "An account already exists with this email." |
| No internet | SnackBar: "No internet connection…" or an error view on the screen |
| Firestore permission denied | "You do not have permission to do this." |
| Record deleted while open | "Plan not found" / "Workout not found" screen |
| Empty lists | Friendly empty state with an action button |
| Any save/delete in progress | Button shows a spinner and cannot be pressed twice |
| Delete | Confirmation dialog first |

---

## 10. Test plan and results

All tests were run on 15 Dec 2026 on an Android emulator (Pixel 8, Android 15), first with the debug build and then again with the release APK.

| # | Test | Expected result | Result |
|---|---|---|---|
| 1 | Register with an invalid email / short password / mismatched confirm | Validation messages, no account created | Pass: "Name must be at least 2 characters", "Enter a valid email", "Password must be at least 6 characters", "Passwords do not match" |
| 2 | Register with valid data | Home screen opens; 10 starter exercises exist; `users/{uid}` doc created in Firestore | Pass |
| 2b | Register with an email that already has an account | Readable error | Pass: "An account already exists with this email." |
| 3 | Log out, then log in with a wrong password | "Incorrect email or password." | Pass |
| 4 | Log in with correct data | Home screen with the user's name | Pass, and all earlier data is still there |
| 5 | Forgot password with the registered email | Reset email arrives | Pass: the email arrived in the inbox. Empty and invalid emails are rejected. |
| 6 | Add, edit, then delete an exercise | List updates immediately; delete asks for confirmation | Pass; search and muscle-group filter also work |
| 7 | Create a plan with 2 exercises on today's day | Plan appears in Plans and in "Today's plans" on Home | Pass; a plan with no exercises is refused |
| 8 | Edit the plan (change sets/reps), then delete it | Changes shown; plan removed after confirmation | Pass |
| 9 | Start workout from a plan, use the timer, save | Workout appears in History and Home; stats update | Pass; sets and reps are pre-filled from the plan |
| 9b | Save a workout with no duration, a duration of 0, no exercise, or an empty reps field | Validation message, nothing saved | Pass |
| 10 | Open the workout, edit it, save | Details and totals update | Pass (duration 45 → 50 min shown at once) |
| 11 | Swipe a workout to delete; delete another from its details screen | Confirmation, then removed; Cancel keeps it | Pass |
| 12 | Open Progress, switch 7 / 30 / all-time | Numbers, chart, streak and personal bests change | Pass; totals checked by hand (2 workouts, 80 min, 9 sets, 86 reps, 2440 kg, 2-day streak) |
| 13 | Edit profile (weight + height) | BMI is calculated | Pass (78 → 79 kg, BMI 22.8 → 23.1) |
| 14 | Close the app completely and reopen | Still logged in, all data still there | Pass |
| 15 | Another user tries to read or change this user's data | Refused by the security rules | Pass: tested against Firestore with two test accounts (10/10 rule checks passed) |
| 16 | Turn off internet and try to log in | Readable network error | Pass: "No internet connection. Check your network and try again." |
| 17 | Press Back on a form with unsaved changes | "Discard changes?" dialog; no dialog when nothing was changed | Pass on the workout, plan, exercise and profile forms |
| 18 | Unit tests (`flutter test`) and static analysis (`flutter analyze`) | All pass, no issues | Pass: 6/6 tests, no analyzer issues |
| 19 | A workout or plan is deleted (from another device) while its details screen is open | "Workout not found" / "Plan not found" screen, no crash | Pass: the record was deleted through the Firestore REST API while the screen was open; the screen switched at once (screenshots 18 and 19) |
| 20 | Install the release APK and repeat a read, a create and a delete | Same behaviour as the debug build | Pass |
| 21 | Open the project in Android Studio | Recognised as a Flutter project, Flutter SDK and emulator detected | Pass: Android Studio 2026.1 with the Flutter and Dart plugins, Flutter SDK found, Dart 3.13.4 analysis running, emulator listed |

### Bugs found during testing and fixed

| Bug | Fix |
|---|---|
| Stat cards on the Progress and Workout details screens overflowed by a few pixels (yellow/black stripes) | Replaced the fixed-ratio grid with rows that size to their content (`StatGrid`) |
| Opening a screen from a tab threw "multiple heroes share the same tag", because several tabs each had a floating action button | Turned off the hero animation on those buttons (`heroTag: null`) |
| Pressing Back on the plan, exercise or profile form threw away typed data without asking | Added a shared "Discard changes?" guard (`UnsavedChangesGuard`) |
| Opening "Edit workout" and going back without changes still asked "Discard changes?" | The guard now compares the form with how it was when it opened |
| A pressed Back button on the keyboard could also close the workout form and lose the data | The form now asks before closing |
| The keyboard opened again by itself after closing a dialog | The keyboard is closed before every dialog and new screen |
| Lists said "1 exercises", "1 sets", "1 workout(s)" | Singular/plural fixed |

---

## 11. AI-use declaration (mandatory)

| Declaration item | Team response |
|---|---|
| Did you use any LLM or AI tool? | Yes |
| If yes, list the tools used. | Claude (Anthropic), through Claude Code in VS Code |
| Did an AI tool generate any code or project content? | Yes |
| Did the team review, understand, test, and modify AI-generated material? | Yes |

### Detailed record of AI assistance
| No. | LLM / AI tool | How was it used? | Relevant chat history |
|---|---|---|---|
| 1 | Claude (Claude Code) | Read the project requirements and P14 catalog entry and summarized them | [AI_CHAT_HISTORY.md](AI_CHAT_HISTORY.md) |
| 2 | Claude (Claude Code) | Installed Firebase CLI and FlutterFire CLI, configured the PATH, created and connected the Firebase project | [AI_CHAT_HISTORY.md](AI_CHAT_HISTORY.md) |
| 3 | Claude (Claude Code) | Generated the Flutter app code (screens, models, services), with the instructor's permission | [AI_CHAT_HISTORY.md](AI_CHAT_HISTORY.md) |
| 4 | Claude (Claude Code) | Wrote the Firestore security rules and this documentation (requirements, database design, test plan), and drew the use-case and navigation diagrams | [AI_CHAT_HISTORY.md](AI_CHAT_HISTORY.md) |
| 5 | Claude (Claude Code) | Tested every feature on the Android emulator through adb (tap / type / screenshot) with the team's test account, found and fixed the bugs listed in section 10, and captured the screenshots from the running app (real screen captures, not generated images) | [AI_CHAT_HISTORY.md](AI_CHAT_HISTORY.md) |
| 6 | Claude (Claude Code) | Recorded the demo videos by driving the app on the emulator (real screen recordings), built the release APK, set up Android Studio with the Flutter plugin, and produced this report as Word/PDF | [AI_CHAT_HISTORY.md](AI_CHAT_HISTORY.md) |
| 7 | Team (Mahmoud & Youssef) together with Claude | We worked on the project together with Claude: we chose the project (P14), set up the Firebase project and the test account, followed each step, reviewed the code, the test results, the screenshots and the videos, and checked the app on the emulator | [AI_CHAT_HISTORY.md](AI_CHAT_HISTORY.md) |

### Student declaration
We confirm that the information above is accurate, that all AI assistance has been disclosed, and that we understand and take responsibility for the submitted work.

| Student name | Student ID | Signature | Date |
|---|---|---|---|
| Mahmoud Mohamed Hamdy | 224101560 | Mahmoud Mohamed Hamdy | 15 December 2026 |
| Youssef Mahmoud Salah | 224101567 | Youssef Mahmoud Salah | 15 December 2026 |

---

## 12. Deliverables checklist

How each deliverable in section 7 of the project document is covered.

| # | Deliverable | Where |
|---|---|---|
| 1 | Project description, target users, functional requirements | Sections 1 and 2 of this report |
| 2 | Use-case diagram and navigation diagram | Sections 4 and 5; images in `docs/diagrams/` |
| 3 | Screenshots of the implemented screens | Section 3; 19 screenshots in `docs/screenshots/` |
| 4 | Flutter/Dart source code and Firebase configuration | The `fitness_tracker/` folder in the repository. `lib/firebase_options.dart` and `android/app/google-services.json` are included so the app runs: they hold the public Firebase app identifiers, which are not secrets (access is protected by the security rules). No passwords or private keys are in the repository. |
| 5 | Firestore collection/document structure | Section 6 and `firestore.rules` |
| 6 | Working authentication and CRUD demonstrations | Live demo (test plan in section 10) and four screen recordings of the real app: `1_auth_demo.mp4` (validation, wrong password, login, logout), `2_exercise_crud_demo.mp4` (create, search, update, delete an exercise), `3_plan_and_workout_create_demo.mp4` (create and edit a plan, start and save a workout from it), `4_workout_edit_delete_demo.mp4` (edit and delete a workout, delete a plan, progress) |
| 7 | APK or run on an emulator/device | `FitnessTracker-P14.apk` (release build), and a run from Android Studio on the emulator |
| 8 | Final report and live presentation | This report (also as Word and PDF); the live demo follows section 10 |
| – | AI-use declaration and chat history | Section 11 and [AI_CHAT_HISTORY.md](AI_CHAT_HISTORY.md) |

### How to run the project
1. Open the `fitness_tracker` folder in Android Studio (with the Flutter and Dart plugins).
2. Start an Android emulator (or connect a phone with USB debugging).
3. Run `flutter pub get`, then press **Run** (or `flutter run`).
4. Or install `FitnessTracker-P14.apk` directly on an Android device.
