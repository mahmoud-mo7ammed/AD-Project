# شرح الكود — عشان تبقوا جاهزين للمناقشة

الملف ده بيشرح كل جزء في المشروع بيعمل إيه وليه. ذاكروه كويس قبل العرض، لأن الدكتور ممكن يسأل أي واحد فيكم عن أي جزء أو يطلب تعديل بسيط.

---

## 1. الفكرة العامة في سطرين
- **Firebase Auth** مسؤول عن الحسابات (تسجيل، دخول، خروج، نسيت الباسورد).
- **Cloud Firestore** فيه كل الداتا، وكل يوزر الداتا بتاعته تحت `users/{uid}`، و `uid` ده الـ ID بتاعه في Firebase Auth.

```
users/{uid}                ← بروفايل اليوزر
users/{uid}/exercises/...  ← التمارين
users/{uid}/plans/...      ← خطط التمرين
users/{uid}/workouts/...   ← سجل التمارين (الهيستوري)
```

---

## 2. التطبيق بيبدأ إزاي؟ (`main.dart` و `app.dart`)
1. `WidgetsFlutterBinding.ensureInitialized()`: لازم قبل أي حاجة async قبل `runApp`.
2. `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`: بيوصّل التطبيق بمشروع Firebase. الـ options جاية من `firebase_options.dart` اللي `flutterfire configure` عمله.
3. `runApp(FitnessApp())`: الـ `MaterialApp` فيه الثيم، وأول شاشة هي `AuthGate`.

---

## 3. حماية الشاشات (`screens/auth/auth_gate.dart`)
- `AuthGate` عبارة عن `StreamBuilder` بيسمع لـ `authStateChanges()`.
- لو `user == null` يعرض `LoginScreen`، ولو فيه يوزر يعرض `HomeShell`.
- **إزاي اليوزر اللي مش عامل login ميقدرش يدخل الشاشات المحمية؟** كل الشاشات المحمية مبتتفتحش غير من جوه `HomeShell`، و `HomeShell` نفسها مبتظهرش غير لو فيه يوزر. ولما يعمل logout، الـ stream بيبعت `null` فالـ `AuthGate` يرجع لشاشة الـ Login لوحده.
- `ValueKey(user.uid)`: لو يوزر تاني دخل، `HomeShell` تتبني من الأول ومفيش داتا قديمة تفضل.

---

## 4. الـ Authentication (`services/auth_service.dart`)
| الدالة | بتعمل إيه |
|---|---|
| `register` | `createUserWithEmailAndPassword`، وبعدها تحط الاسم، وتعمل document البروفايل، وتضيف 10 تمارين جاهزة |
| `login` | `signInWithEmailAndPassword` |
| `sendPasswordReset` | `sendPasswordResetEmail`، وفايربيز بيبعت إيميل فيه لينك |
| `logout` | `signOut()` |

- الكلاس ده **Singleton** (`AuthService.instance`)، يعني نسخة واحدة بس في التطبيق كله.
- بعد الـ login مش بنعمل `Navigator.push` للهوم، لأن الـ `AuthGate` بيلاحظ التغيير ويغيّر الشاشة لوحده.
- في الـ Register بنعمل `popUntil(isFirst)` عشان نقفل شاشة التسجيل ونرجع للـ `AuthGate` اللي بقى بيعرض الهوم.

---

## 5. الـ Firestore (`services/firestore_service.dart`)
كل عمليات الداتابيز في الملف ده، وبياخد `uid` في الـ constructor.

| العملية | الدالة في Firestore | مثال |
|---|---|---|
| **C**reate | `collection.add({...})` | `addExercise`, `addPlan`, `addWorkout` |
| **R**ead | `collection.snapshots()` (Stream) | `watchExercises`, `watchPlans`, `watchWorkouts` |
| **U**pdate | `doc(id).update({...})` | `updateExercise`, `updatePlan`, `updateWorkout` |
| **D**elete | `doc(id).delete()` | `deleteExercise`, `deletePlan`, `deleteWorkout` |

- **ليه Stream (`snapshots`) مش `get()`؟** لأن الـ stream بيبعت الداتا الجديدة أول ما تتغير، فالشاشة بتتحدث لوحدها بعد أي إضافة أو تعديل أو مسح (ده مطلوب في 5.5).
- `FieldValue.serverTimestamp()`: الوقت بييجي من سيرفر Firebase مش من الموبايل.
- `seedStarterExercises`: بيستخدم **batch**، يعني 10 كتابات في عملية واحدة.
- `updateProfile` بيستخدم `set(..., SetOptions(merge: true))`: لو الـ document موجود بيعدّل الحقول دي بس، ولو مش موجود بيعمله.

---

## 6. الـ Models (`models/`)
كل model فيه:
- `fromDoc(doc)`: بيحوّل document من Firestore لـ object في Dart.
- `toMap()`: بيحوّل الـ object لـ Map عشان نكتبه في Firestore.

| Model | فيه إيه |
|---|---|
| `UserProfile` | name, email, age, weightKg, heightCm, goal، و getter اسمه `bmi` بيحسب الوزن ÷ (الطول بالمتر)² |
| `Exercise` | name, muscleGroup, equipment, notes |
| `WorkoutPlan` + `PlanExercise` | الخطة، وجواها list تمارين، كل تمرين ليه targetSets و targetReps |
| `WorkoutLog` + `LoggedExercise` + `SetEntry` | التمرينة المتسجلة، وجواها تمارين، وكل تمرين جواه sets (reps + weightKg) |

- `totalSets` و `totalReps` و `totalVolume` بيتحسبوا بـ `fold` (زي sum). والـ volume = reps × weight.
- **ليه بنحفظ `exerciseName` جوه الخطة والتمرينة؟** عشان لو التمرين اتمسح أو اسمه اتغير، الهيستوري القديم يفضل زي ما هو.

---

## 7. الشاشات
| الشاشة | الملف | أهم حاجة فيها |
|---|---|---|
| Login | `auth/login_screen.dart` | `Form` + `GlobalKey<FormState>` + `validate()`، وزرار فيه loading |
| Register | `auth/register_screen.dart` | بتتأكد إن الباسورد زي الـ confirm |
| Forgot password | `auth/forgot_password_screen.dart` | بتبعت إيميل reset |
| HomeShell | `home/home_shell.dart` | `NavigationBar` فيه 5 تابات، و `IndexedStack` بيحفظ حالة كل تاب |
| Home | `home/home_screen.dart` | إحصائيات آخر 7 أيام، وخطط النهارده، وآخر 3 تمارين |
| Exercises | `exercises/exercises_screen.dart` | بحث + فلتر بالـ `ChoiceChip` + قايمة + menu للتعديل والمسح |
| Exercise form | `exercises/exercise_form_screen.dart` | نفس الشاشة للإضافة والتعديل (`_isEditing`) |
| Plans | `plans/plans_screen.dart` | قايمة الخطط |
| Plan form | `plans/plan_form_screen.dart` | الأيام بـ `FilterChip`، والتمارين من الـ picker، و dialog لتعديل sets/reps |
| Plan details | `plans/plan_details_screen.dart` | عرض + Edit + Delete + **Start workout** |
| Log workout | `workouts/log_workout_screen.dart` | أهم شاشة: بتسجل sets/reps/weight والمدة، وفيها Timer |
| History | `workouts/workout_history_screen.dart` | `Dismissible`، يعني اسحب للشمال عشان تمسح |
| Workout details | `workouts/workout_details_screen.dart` | جدول الـ sets والإجماليات |
| Progress | `progress/progress_screen.dart` | ملخصات، و chart، و streak، و personal bests |
| Profile | `profile/profile_screen.dart` | بيانات اليوزر و BMI، وتعديل، و reset، و logout |

### شاشة Log workout بالتفصيل
- كل تمرين عبارة عن `_ExerciseBlock`، وجواه list من `_SetRow`، وكل `_SetRow` فيه 2 `TextEditingController` (reps و weight).
- لو فاتحها من خطة (`plan`): بتتملى أوتوماتيك بتمارين الخطة وعدد الـ sets والـ reps.
- لو فاتحها لتعديل تمرينة (`existing`): بتتملى بالداتا القديمة، وعند الحفظ بتعمل `update` بدل `add`.
- الـ Timer: `Timer.periodic` كل ثانية بيزوّد `_elapsedSeconds`، ولما تدوس Stop بيحسب الدقايق ويحطها في خانة Duration.
- الـ controllers بتتعمل لها `dispose` بعد الـ frame (`addPostFrameCallback`) عشان متتمسحش وهي لسه معروضة.

### شاشة Progress بالتفصيل
- `_filter`: بيفلتر التمارين حسب الفترة (7 أيام، 30 يوم، الكل).
- `_streak`: بيعد الأيام المتتالية اللي فيها تمرين، لحد النهارده أو امبارح.
- `_WeekChart`: chart معمول بـ `Container`s من غير أي package. طول كل عمود = (دقايق اليوم ÷ أكبر قيمة) × 120.
- `_personalBests`: لكل تمرين أكبر وزن وأكبر عدد reps اتعملوا في set واحد.

---

## 8. الـ Validation والأخطاء
- `utils/validators.dart`: كل validator بيرجع رسالة خطأ أو `null` لو القيمة سليمة. مثلاً `Validators.email`، و `Validators.password` (6 حروف على الأقل)، و `positiveInt` للـ reps والـ sets.
- `utils/error_messages.dart`: `friendlyError` بتحوّل أكواد أخطاء Firebase (زي `invalid-credential` و `network-request-failed` و `permission-denied`) لرسالة مفهومة.
- `widgets/common.dart`:
  - `LoadingView` و `LoadingButton`: loading وقت العمليات الـ async.
  - `EmptyState`: لما القايمة فاضية.
  - `ErrorView`: لما الـ stream يفشل.
  - `confirmDelete`: dialog تأكيد قبل أي مسح.
  - `showMessage`: SnackBar.
  - `StatCard` و `StatGrid`: كروت الأرقام. `StatGrid` بيرصّها 2 جنب بعض، وكل صف طوله على قد المحتوى، فمفيش overflow مهما كان حجم الخط.
  - `UnsavedChangesGuard`: بيلف أي شاشة فيها form، وجواه `PopScope(canPop: false)`. لما المستخدم يدوس Back بيشوف الأول: لو في تغيير (عن طريق مقارنة `_snapshot()` بالقيمة اللي اتاخدت في `initState`) يطلعله dialog "Discard changes?"، ولو مفيش تغيير يرجع على طول. الحفظ نفسه بيقفل الشاشة بـ `Navigator.pop` عادي، و `PopScope` مابيمنعوش.
  - `dismissKeyboard()`: بيقفل الكيبورد قبل أي dialog أو شاشة جديدة، عشان Flutter مايرجعش الـ focus للـ text field والكيبورد يفتح تاني لوحده.
- في كل شاشة فيها حفظ: `try { await ... } catch (e) { showMessage(friendlyError(e)) } finally { loading = false }`.
- `if (!mounted) return;`: عشان منستخدمش `context` بعد ما الشاشة تتقفل.

---

## 9. الـ Security Rules (`firestore.rules`)
```
function isOwner(uid) {
  return request.auth != null && request.auth.uid == uid;
}
match /users/{uid} { allow read: if isOwner(uid); ... }
```
- اليوزر مينفعش يقرا أو يكتب غير تحت `users/` بالـ uid بتاعه.
- وكمان بنتأكد من الحقول: الاسم مش فاضي، والخطة فيها تمرين واحد على الأقل، والتمرينة فيها `durationMinutes` رقم صحيح أكبر من صفر.
- أي path تاني مرفوض. **مش test mode.**

---

## 10. أسئلة متوقعة في المناقشة
| السؤال | الإجابة |
|---|---|
| الداتا بتفضل بعد ما أقفل التطبيق إزاي؟ | الداتا متخزنة في Cloud Firestore مش في الموبايل، و Firebase Auth بيفتكر الـ login. |
| إزاي يوزر ميشوفش داتا يوزر تاني؟ | الداتا تحت `users/{uid}`، والـ rules بتقارن `request.auth.uid` بالـ uid اللي في الـ path. |
| إزاي الشاشة بتتحدث بعد الإضافة؟ | بنستخدم `snapshots()` (Stream) مع `StreamBuilder`، فأي تغيير بيوصل لوحده. |
| فين الـ CRUD؟ | `firestore_service.dart`: `add` و `snapshots` و `update` و `delete`. |
| إزاي بتمنع الدخول من غير login؟ | `AuthGate` مع `authStateChanges()`. |
| إيه الفرق بين `StatelessWidget` و `StatefulWidget`؟ | الـ Stateful عنده `State` بيتغير، وبنعمل `setState` عشان الشاشة تتبني تاني (زي الـ loading والـ timer). |
| ليه `dispose` للـ controllers؟ | عشان نفضي الميموري لما الشاشة تتقفل. |
| لو عايز أضيف حقل جديد للتمرين؟ | أضيفه في `Exercise` (الـ field و `fromDoc` و `toMap`)، وبعدين `TextFormField` في `exercise_form_screen.dart`. |
| لو النت فاصل؟ | Firestore بيرجع error، و `friendlyError` بيعرض رسالة مفهومة. |

**نصيحة:** جربوا بنفسكم تعدلوا حاجة صغيرة قبل المناقشة، زي إضافة muscle group جديد في `Exercise.muscleGroups` أو تغيير لون الثيم في `app.dart`، عشان تبقوا واثقين لو اتطلب منكم تعديل.
