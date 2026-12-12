# CareTrack Build Plan

Flutter + Firebase (Auth, Firestore) | Android only | IDE: Android Studio

---

## Phases

### Phase 0: Setup (Week 1)
- Install Flutter SDK + Dart plugin in Android Studio, create the project (`flutter create caretrack`), set up an emulator.
- Create the Firebase project, add the Android app (package name + SHA-1), download `google-services.json` into `android/app/`.
- Add dependencies: `firebase_core`, `firebase_auth`, `cloud_firestore`, `provider`, `fl_chart`, `flutter_local_notifications`, `intl`, `timezone`.
- Set up Git and push to GitHub.

### Phase 1: Auth and roles (Week 2)
- Login, register, logout, and role routing (doctor vs patient).
- Store `role` in `users/{uid}` and route to the right dashboard after sign-in.

### Phase 2: Doctor patient management (Week 3)
- Add, edit, search, and view patient profiles.
- Condition, medicines, care instructions, and follow-up plan.

### Phase 3: Patient side and readings (Week 4)
- Patient home, profile, and readings entry forms (sugar, BP, weight).
- Reading history list.

### Phase 4: Charts (Week 5)
- `fl_chart` line charts per reading type with a date filter.

### Phase 5: Appointments and tests (Week 6)
- Doctor creates appointments and tests with due dates.
- Patient views appointments and sends a change/cancel request; doctor confirms or updates.
- Test status computed as upcoming or overdue.

### Phase 6: Reminders (Week 7)
- Local notifications for medicines

### Phase 7: Doctor alerts dashboard (Week 8)      X X X X X X X X
- Rule-based flags: no recent reading, overdue test, missed appointment.

### Phase 8: Security, testing, polish (Week 9)
- Firestore security rules per role, input validation, empty and error states, testing on a real phone.

### Phase 9: Release and docs (Week 10)
- App icon, signed AAB, privacy policy, report, slides, demo script.
- Play Store listing only if time allows.

> Adjust week numbers to your actual deadlines. If short on time, Phases 6 and 7 can be trimmed to the simplest version.

---

## App Screens

### Common
1. Splash
2. Login
3. Register
4. Forgot password (optional)

### Doctor
5. Doctor dashboard (patient count and alert summary)
6. Patient list and search
7. Add/Edit patient
8. Patient detail (tabs: Overview, Readings, Medicines, Tests, Appointments)
9. Add/Edit medicine
10. Add/Edit test
11. Appointments list and create/edit
12. Appointment requests (confirm or update)
13. Alerts dashboard
14. Doctor profile and settings

### Patient
15. Patient home (today's reminders and next appointment)
16. Add reading (sugar, BP, weight)
17. Reading history and charts
18. My medicines and schedule
19. My tests
20. My appointments and request change/cancel
21. My profile

---

## Folder Structure

```
caretrack/
├── android/
│   └── app/google-services.json
├── assets/
│   ├── images/
│   └── icons/
├── lib/
│   ├── main.dart
│   ├── app.dart                    # MaterialApp, theme, routes
│   ├── firebase_options.dart       # if you use FlutterFire CLI
│   │
│   ├── core/
│   │   ├── constants/
│   │   │   ├── app_colors.dart
│   │   │   ├── app_strings.dart
│   │   │   └── firestore_paths.dart
│   │   ├── theme/
│   │   │   └── app_theme.dart
│   │   ├── routes/
│   │   │   └── app_routes.dart
│   │   └── utils/
│   │       ├── validators.dart
│   │       ├── date_utils.dart
│   │       └── alert_rules.dart    # overdue/missed/no-reading logic
│   │
│   ├── models/
│   │   ├── app_user.dart
│   │   ├── patient.dart
│   │   ├── reading.dart
│   │   ├── medicine.dart
│   │   ├── test_item.dart
│   │   └── appointment.dart
│   │
│   ├── services/
│   │   ├── auth_service.dart
│   │   ├── patient_service.dart
│   │   ├── reading_service.dart
│   │   ├── medicine_service.dart
│   │   ├── test_service.dart
│   │   ├── appointment_service.dart
│   │   └── notification_service.dart
│   │
│   ├── providers/
│   │   ├── auth_provider.dart
│   │   ├── patient_provider.dart
│   │   ├── reading_provider.dart
│   │   └── appointment_provider.dart
│   │
│   ├── screens/
│   │   ├── common/
│   │   │   ├── splash_screen.dart
│   │   │   ├── login_screen.dart
│   │   │   └── register_screen.dart
│   │   ├── doctor/
│   │   │   ├── doctor_dashboard.dart
│   │   │   ├── patient_list_screen.dart
│   │   │   ├── patient_form_screen.dart
│   │   │   ├── patient_detail_screen.dart
│   │   │   ├── medicine_form_screen.dart
│   │   │   ├── test_form_screen.dart
│   │   │   ├── appointment_manage_screen.dart
│   │   │   └── alerts_screen.dart
│   │   └── patient/
│   │       ├── patient_home_screen.dart
│   │       ├── add_reading_screen.dart
│   │       ├── reading_history_screen.dart
│   │       ├── my_medicines_screen.dart
│   │       ├── my_tests_screen.dart
│   │       └── my_appointments_screen.dart
│   │
│   └── widgets/
│       ├── custom_button.dart
│       ├── custom_text_field.dart
│       ├── reading_chart.dart
│       ├── alert_card.dart
│       ├── patient_card.dart
│       └── loading_indicator.dart
│
├── test/
├── firestore.rules
└── pubspec.yaml
```

**Why this layout:** screens only show UI, services talk to Firestore, providers hold state, and models convert Firestore documents to Dart objects. Each file stays small and bugs are easy to find.

---

## Firestore Collections

| Path | Fields |
|------|--------|
| `users/{uid}` | name, email, role |
| `patients/{patientId}` | linked `uid`, `doctorId`, condition, care instructions, follow-up plan |
| `patients/{id}/readings/{readingId}` | type, value(s), timestamp |
| `patients/{id}/medicines/{id}` | name, dose, schedule, instructions |
| `patients/{id}/tests/{id}` | name, dueDate, status |
| `appointments/{id}` | patientId, doctorId, dateTime, status, request |

Subcollections for readings, medicines, and tests keep queries simple and make security rules easier.

---

## Tips

- Finish one full vertical slice early (login, add patient, add reading, see it on a chart), then add the rest.
- Commit after every working feature.
- Test on a real phone before Phase 6, since notifications behave differently on emulators.
- Use plain `setState` or Provider; skip Bloc.

Whenever you modify your app, use these three commands:
git add .
git commit -m "Updated app features"
git push