import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/constants/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'models/app_user.dart';
import 'models/appointment.dart';
import 'models/medicine.dart';
import 'models/patient.dart';
import 'models/reading.dart';
import 'models/test_item.dart';

// =====================================================================
//  CareTrack database seeder  (run this file instead of main.dart)
//
//  1. DELETES all data in: users, patients (+ readings, medicines, tests,
//     test reports) and appointments.
//  2. Creates 1 doctor + 3 patient login accounts.
//  3. Fills the database with demo records.
//
//  Run:  flutter run -t lib/seed.dart
// =====================================================================

typedef DocRef = DocumentReference<Map<String, dynamic>>;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SeedApp());
}

// ---------------------------------------------------------------------
//  Small helper: collects writes and saves them in batches of 400
// ---------------------------------------------------------------------
class _Writer {
  final FirebaseFirestore db;
  final List<MapEntry<DocRef, Map<String, dynamic>>> _ops = [];

  _Writer(this.db);

  int get count => _ops.length;

  void set(DocRef ref, Map<String, dynamic> data) {
    _ops.add(MapEntry(ref, data));
  }

  Future<void> commit(void Function(int done, int total) onProgress) async {
    final total = _ops.length;
    for (var i = 0; i < total; i += 400) {
      final end = min(i + 400, total);
      final batch = db.batch();
      for (final op in _ops.sublist(i, end)) {
        batch.set(op.key, op.value);
      }
      await batch.commit();
      onProgress(end, total);
    }
    _ops.clear();
  }
}

class _Account {
  final String name;
  final String email;
  final String role;

  const _Account(this.name, this.email, this.role);
}

// ---------------------------------------------------------------------
//  The seeder
// ---------------------------------------------------------------------
class DatabaseSeeder {
  static const String password = 'caretrack123';

  static const _Account doctor =
  _Account('Rashaf Jamil', 'rashaf@caretrack.test', 'doctor');
  // Patients log in with a 6-digit code (the hidden email is code@patients...)
  static const _Account ibrahim =
  _Account('Ibrahim', '482913@patients.caretrack.app', 'patient');
  static const _Account abdullah =
  _Account('Abdullah', '571024@patients.caretrack.app', 'patient');
  static const _Account durefishan =
  _Account('Durefishan', '639875@patients.caretrack.app', 'patient');

  static const List<_Account> accounts = [
    doctor,
    ibrahim,
    abdullah,
    durefishan,
  ];

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Random _rnd = Random(7); // fixed seed = similar data every run
  final DateTime _now = DateTime.now();
  late final _Writer _writer = _Writer(_db);
  final Map<String, String> _uidByName = {}; // patient name -> login uid
  final Map<String, String> _patientUidById = {}; // patient doc id -> login uid

  int _readingCount = 0;
  int _medicineCount = 0;
  int _testCount = 0;
  int _appointmentCount = 0;

  // ---------------------------------------------------------------
  //  Main flow
  // ---------------------------------------------------------------
  Future<void> run(void Function(String) log) async {
    log('Signing out of any current session...');
    await _auth.signOut();

    log('Deleting old data...');
    final deleted = await _wipe();
    log('Deleted $deleted old documents.');

    log('Creating login accounts...');
    final uids = <String, String>{};
    for (final a in accounts) {
      final uid = await _ensureAccount(a.email);
      uids[a.email] = uid;
      _uidByName[a.name] = uid;
      _writer.set(
        _db.collection('users').doc(uid),
        AppUser(uid: uid, name: a.name, email: a.email, role: a.role).toMap(),
      );
      log('  ${a.role}: ${a.email}');
    }
    final doctorUid = uids[doctor.email]!;

    log('Preparing patient Ibrahim...');
    _seedIbrahim(doctorUid);
    log('Preparing patient Abdullah...');
    _seedAbdullah(doctorUid);
    log('Preparing patient Durefishan...');
    _seedDurefishan(doctorUid);

    log('Saving ${_writer.count} documents...');
    await _writer.commit((done, total) => log('  saved $done / $total'));

    await _auth.signOut();

    log('');
    log('DONE');
    log('Readings: $_readingCount');
    log('Medicines: $_medicineCount');
    log('Tests: $_testCount');
    log('Appointments: $_appointmentCount');
  }

  // ---------------------------------------------------------------
  //  Delete old data
  // ---------------------------------------------------------------
  Future<int> _wipe() async {
    var deleted = 0;

    final patients = await _db.collection('patients').get();
    for (final p in patients.docs) {
      deleted += await _deleteAll(p.reference.collection('readings'));
      deleted += await _deleteAll(p.reference.collection('medicines'));

      final tests = await p.reference.collection('tests').get();
      for (final t in tests.docs) {
        await t.reference.collection('files').doc('report').delete();
      }
      deleted += await _deleteAll(p.reference.collection('tests'));
    }

    deleted += await _deleteAll(_db.collection('patients'));
    deleted += await _deleteAll(_db.collection('appointments'));
    deleted += await _deleteAll(_db.collection('patientCodes'));
    deleted += await _deleteAll(_db.collection('users'));
    return deleted;
  }

  Future<int> _deleteAll(Query<Map<String, dynamic>> query) async {
    var total = 0;
    while (true) {
      final snap = await query.limit(400).get();
      if (snap.docs.isEmpty) break;

      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      total += snap.docs.length;
    }
    return total;
  }

  // ---------------------------------------------------------------
  //  Login accounts
  // ---------------------------------------------------------------
  Future<String> _ensureAccount(String email) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return cred.user!.uid;
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;

      try {
        final cred = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        return cred.user!.uid;
      } on FirebaseAuthException {
        throw Exception(
          '$email already exists with another password. Delete it in '
              'Firebase console > Authentication > Users, then run again.',
        );
      }
    }
  }

  // ---------------------------------------------------------------
  //  Helpers
  // ---------------------------------------------------------------
  bool _chance(double p) => _rnd.nextDouble() < p;

  double _noise(double range) => (_rnd.nextDouble() * 2 - 1) * range;

  // [daysAgo] days before today at [hour] (plus a few random minutes)
  DateTime _when(int daysAgo, int hour, [int minute = 0]) {
    return DateTime(
      _now.year,
      _now.month,
      _now.day - daysAgo,
      hour,
      minute + _rnd.nextInt(20),
    );
  }

  DocRef _createPatient(Patient patient) {
    final account = accounts.firstWhere((a) => a.name == patient.name);
    final uid = _uidByName[patient.name]!;
    final code = account.email.split('@').first;

    final ref = _db.collection('patients').doc();
    _patientUidById[ref.id] = uid;

    _writer.set(ref, {
      ...patient.toMap(),
      'email': '', // patients log in with their code, not an email
      'uid': uid,
      'patientCode': code,
      'passwordSet': true, // demo patients keep the demo password
      'createdAt': FieldValue.serverTimestamp(),
    });

    // The code is reserved, exactly like in the real "Add patient" flow
    _writer.set(_db.collection('patientCodes').doc(code), {
      'patientId': ref.id,
      'doctorId': patient.doctorId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref;
  }

  void _reading(
      DocRef patient,
      String type,
      double value,
      DateTime when, {
        double? value2,
        String note = '',
      }) {
    if (when.isAfter(_now)) return; // no readings in the future

    final isWeight = type == Reading.weight;
    final reading = Reading(
      id: '',
      type: type,
      value: isWeight ? (value * 10).round() / 10 : value.roundToDouble(),
      value2: value2?.roundToDouble(),
      note: note,
      dateTime: when,
    );
    _writer.set(patient.collection('readings').doc(), reading.toMap());
    _readingCount++;
  }

  void _medicine(
      DocRef patient,
      String name,
      String dose,
      List<String> times, {
        List<int> days = Medicine.allDays,
        String notes = '',
      }) {
    final medicine = Medicine(
      id: '',
      name: name,
      dose: dose,
      notes: notes,
      days: days,
      times: times,
    );
    _writer.set(patient.collection('medicines').doc(), medicine.toMap());
    _medicineCount++;
  }

  void _test(
      DocRef patient,
      String name,
      int daysFromNow, {
        bool done = false,
        String notes = '',
      }) {
    final test = TestItem(
      id: '',
      name: name,
      dueDate: DateTime(_now.year, _now.month, _now.day + daysFromNow),
      notes: notes,
      isDone: done,
    );
    _writer.set(patient.collection('tests').doc(), test.toMap());
    _testCount++;
  }

  void _appointment(
      DocRef patient,
      String patientName,
      String doctorUid,
      int daysFromNow,
      int hour,
      String reason, {
        String status = Appointment.scheduled,
        String requestType = Appointment.requestNone,
        String requestNote = '',
      }) {
    final appointment = Appointment(
      id: '',
      patientId: patient.id,
      patientUid: _patientUidById[patient.id] ?? '',
      patientName: patientName,
      doctorId: doctorUid,
      dateTime: DateTime(_now.year, _now.month, _now.day + daysFromNow, hour),
      reason: reason,
      status: status,
      requestType: requestType,
      requestNote: requestNote,
    );
    _writer.set(_db.collection('appointments').doc(), {
      ...appointment.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    _appointmentCount++;
  }

  // ---------------------------------------------------------------
  //  Patient 1: Ibrahim (Type 2 Diabetes)
  // ---------------------------------------------------------------
  void _seedIbrahim(String doctorUid) {
    final p = _createPatient(
      Patient(
        id: '',
        doctorId: doctorUid,
        name: 'Ibrahim',
        age: 45,
        gender: 'Male',
        phone: '03001000001',
        email: ibrahim.email,
        condition: 'Type 2 Diabetes',
        careInstructions:
        'Check fasting and after-dinner blood sugar every day. '
            'Walk for 30 minutes daily. Limit sugary drinks and white rice.',
        followUpPlan: 'Monthly clinic visit. HbA1c test every 3 months.',
      ),
    );

    // 90 days of readings
    for (var d = 89; d >= 0; d--) {
      if (d >= 25 && d <= 28) continue; // 4 days with no readings at all
      final progress = (89 - d) / 89; // 0 = oldest day, 1 = today

      if (_chance(0.9)) {
        _reading(p, Reading.sugar, 165 - 40 * progress + _noise(12),
            _when(d, 7), note: 'Fasting');
      }
      if (_chance(0.85)) {
        _reading(p, Reading.sugar, 210 - 50 * progress + _noise(20),
            _when(d, 21), note: 'After dinner');
      }
      if (d % 7 == 0) {
        _reading(p, Reading.weight, 88.5 - 3.0 * progress + _noise(0.3),
            _when(d, 8));
      }
      if (d % 5 == 0) {
        _reading(p, Reading.bp, 140 - 8 * progress + _noise(5),
            _when(d, 8, 30),
            value2: 90 - 5 * progress + _noise(3));
      }
    }

    // Medicines
    _medicine(p, 'Metformin', '500 mg',
        [Medicine.morning, Medicine.evening],
        notes: 'After meals');
    _medicine(p, 'Glimepiride', '2 mg', [Medicine.morning],
        notes: 'Before breakfast');
    _medicine(p, 'Atorvastatin', '10 mg', [Medicine.evening],
        notes: 'At bedtime');
    _medicine(p, 'Vitamin B12', '500 mcg', [Medicine.morning],
        days: [1, 3, 5]);
    _medicine(p, 'Vitamin D3', '60000 IU', [Medicine.afternoon],
        days: [7], notes: 'Once a week');

    // Tests
    _test(p, 'HbA1c', -10, done: true, notes: 'Done at clinic lab');
    _test(p, 'Urine albumin', -40, done: true);
    _test(p, 'Fasting blood sugar (lab)', -3, notes: 'Overdue, please book');
    _test(p, 'Eye examination', 0, notes: 'Retina check');
    _test(p, 'Lipid profile', 12);
    _test(p, 'Kidney function (creatinine)', 30);

    // Appointments
    _appointment(p, 'Ibrahim', doctorUid, -75, 10, 'Initial consultation',
        status: Appointment.completed);
    _appointment(p, 'Ibrahim', doctorUid, -45, 11, 'Blood sugar review',
        status: Appointment.completed);
    _appointment(p, 'Ibrahim', doctorUid, -30, 9, 'Follow-up visit',
        status: Appointment.cancelled);
    _appointment(p, 'Ibrahim', doctorUid, -14, 10, 'Medication review',
        status: Appointment.completed);
    _appointment(p, 'Ibrahim', doctorUid, 4, 10, 'Monthly check-up');
    _appointment(p, 'Ibrahim', doctorUid, 20, 11, 'Lab results review',
        requestType: Appointment.requestChange,
        requestNote:
        'I have a class that day. Can we move it to another day?');
  }

  // ---------------------------------------------------------------
  //  Patient 2: Abdullah (Hypertension)
  // ---------------------------------------------------------------
  void _seedAbdullah(String doctorUid) {
    final p = _createPatient(
      Patient(
        id: '',
        doctorId: doctorUid,
        name: 'Abdullah',
        age: 58,
        gender: 'Male',
        phone: '03001000002',
        email: abdullah.email,
        condition: 'Hypertension (High Blood Pressure)',
        careInstructions:
        'Check blood pressure every morning and evening. '
            'Reduce salt in food. Avoid smoking.',
        followUpPlan: 'Clinic visit every 4 weeks for blood pressure review.',
      ),
    );

    for (var d = 89; d >= 0; d--) {
      final progress = (89 - d) / 89;

      if (_chance(0.92)) {
        _reading(p, Reading.bp, 154 - 22 * progress + _noise(6), _when(d, 8),
            value2: 98 - 14 * progress + _noise(4), note: 'Morning');
      }
      if (_chance(0.92)) {
        _reading(p, Reading.bp, 150 - 20 * progress + _noise(6), _when(d, 20),
            value2: 96 - 12 * progress + _noise(4), note: 'Evening');
      }
      if (d % 7 == 2) {
        _reading(p, Reading.weight, 84 - 2 * progress + _noise(0.4),
            _when(d, 7));
      }
      if (d % 10 == 3) {
        _reading(p, Reading.sugar, 104 + _noise(9), _when(d, 7),
            note: 'Fasting');
      }
    }

    _medicine(p, 'Amlodipine', '5 mg', [Medicine.morning]);
    _medicine(p, 'Losartan', '50 mg', [Medicine.evening]);
    _medicine(p, 'Hydrochlorothiazide', '12.5 mg', [Medicine.morning],
        days: [1, 3, 5], notes: 'Take with water');
    _medicine(p, 'Aspirin', '75 mg', [Medicine.afternoon],
        notes: 'After lunch');
    _medicine(p, 'Omega-3', '1000 mg',
        [Medicine.afternoon, Medicine.evening]);

    _test(p, 'ECG', -20, done: true);
    _test(p, 'Lipid profile', -8, notes: 'Overdue, please book');
    _test(p, 'Fasting blood sugar', 9);
    _test(p, 'Kidney function (creatinine)', 5);
    _test(p, 'Blood electrolytes', 20);

    _appointment(p, 'Abdullah', doctorUid, -80, 10, 'Initial consultation',
        status: Appointment.completed);
    _appointment(p, 'Abdullah', doctorUid, -50, 11, 'Blood pressure review',
        status: Appointment.completed);
    _appointment(p, 'Abdullah', doctorUid, -20, 9, 'Follow-up visit',
        status: Appointment.completed);
    // Still "scheduled" but in the past = shows as Missed
    _appointment(p, 'Abdullah', doctorUid, -4, 10, 'BP follow-up');
    _appointment(p, 'Abdullah', doctorUid, 2, 10, 'BP follow-up',
        requestType: Appointment.requestCancel,
        requestNote: 'I will be out of town that day.');
    _appointment(p, 'Abdullah', doctorUid, 15, 11, 'Monthly check-up');
  }

  // ---------------------------------------------------------------
  //  Patient 3: Durefishan (Asthma)
  //  Her last reading is 6 days ago (good for testing alerts later)
  // ---------------------------------------------------------------
  void _seedDurefishan(String doctorUid) {
    final p = _createPatient(
      Patient(
        id: '',
        doctorId: doctorUid,
        name: 'Durefishan',
        age: 39,
        gender: 'Female',
        phone: '03001000003',
        email: durefishan.email,
        condition: 'Asthma',
        careInstructions:
        'Use the controller inhaler every day and rinse your mouth '
            'afterwards. Avoid dust and smoke.',
        followUpPlan: 'Review every 6 weeks. Lung function test every '
            '3 months.',
      ),
    );

    for (var d = 89; d >= 6; d--) {
      final progress = (89 - d) / 89;

      if (d % 2 == 0) {
        _reading(p, Reading.bp, 118 + _noise(5), _when(d, 9),
            value2: 76 + _noise(3), note: 'Morning');
      }
      if (d % 3 == 0) {
        _reading(p, Reading.weight, 64 + 0.8 * progress + _noise(0.3),
            _when(d, 8));
      }
      if (d % 7 == 1 && d >= 8) {
        _reading(p, Reading.sugar, 92 + _noise(6), _when(d, 7),
            note: 'Fasting');
      }
    }

    _medicine(p, 'Budesonide/Formoterol inhaler', '2 puffs',
        [Medicine.morning, Medicine.evening],
        notes: 'Rinse mouth after use');
    _medicine(p, 'Montelukast', '10 mg', [Medicine.evening]);
    _medicine(p, 'Cetirizine', '10 mg', [Medicine.evening],
        days: [1, 2, 3, 4, 5]);
    _medicine(p, 'Vitamin D3', '1000 IU', [Medicine.afternoon]);
    _medicine(p, 'Vitamin C', '500 mg', [Medicine.morning],
        days: [2, 4, 6]);

    _test(p, 'Chest X-ray', -60, done: true);
    _test(p, 'Spirometry (lung function)', -15,
        notes: 'Overdue, please book');
    _test(p, 'Vitamin D level', 2);
    _test(p, 'Allergy panel', 7);
    _test(p, 'Complete blood count (CBC)', 45);

    _appointment(p, 'Durefishan', doctorUid, -60, 10, 'Initial consultation',
        status: Appointment.completed);
    _appointment(p, 'Durefishan', doctorUid, -45, 15, 'Allergy consultation',
        status: Appointment.cancelled);
    _appointment(p, 'Durefishan', doctorUid, -30, 11, 'Asthma review',
        status: Appointment.completed);
    // Still "scheduled" but in the past = shows as Missed
    _appointment(p, 'Durefishan', doctorUid, -9, 14, 'Lung function review');
    _appointment(p, 'Durefishan', doctorUid, 6, 10, 'Asthma review');
    _appointment(p, 'Durefishan', doctorUid, 25, 11, 'Annual check-up');
  }
}

// ---------------------------------------------------------------------
//  Screen
// ---------------------------------------------------------------------
class SeedApp extends StatelessWidget {
  const SeedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CareTrack Seeder',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SeedScreen(),
    );
  }
}

class SeedScreen extends StatefulWidget {
  const SeedScreen({super.key});

  @override
  State<SeedScreen> createState() => _SeedScreenState();
}

class _SeedScreenState extends State<SeedScreen> {
  final List<String> _log = [];
  bool _running = false;
  bool _done = false;

  Future<void> _confirmAndRun() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete ALL existing data?'),
        content: const Text(
          'This permanently deletes everything in users, patients '
              '(readings, medicines, tests, reports) and appointments, then '
              'adds the demo data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete and seed',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() {
      _running = true;
      _done = false;
      _log.clear();
    });

    try {
      await DatabaseSeeder().run((message) {
        if (mounted) setState(() => _log.add(message));
      });
      if (mounted) setState(() => _done = true);
    } catch (e) {
      if (mounted) setState(() => _log.add('ERROR: $e'));
    }

    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CareTrack Seeder')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Warning: this deletes all current data in the database '
                      'and replaces it with demo data.',
                  style: TextStyle(color: AppColors.red),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _running ? null : _confirmAndRun,
                child: Text(_running ? 'Working...' : 'Delete old data and seed'),
              ),
              if (_running) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListView.builder(
                    itemCount: _log.length,
                    itemBuilder: (context, index) => Text(
                      _log[index],
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
              if (_done) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.indigo,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const SelectableText(
                    'Login accounts (password for all: '
                        '${DatabaseSeeder.password})\n\n'
                        'Doctor (email): rashaf@caretrack.test\n'
                        'Ibrahim (code): 482913\n'
                        'Abdullah (code): 571024\n'
                        'Durefishan (code): 639875',
                    style: TextStyle(color: AppColors.white),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}