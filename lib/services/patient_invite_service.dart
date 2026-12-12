import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../core/utils/patient_code.dart';
import '../models/patient.dart';

// What the doctor needs to send to the patient
class PatientInvite {
  final String patientId;
  final String patientName;
  final String phone; // as typed by the doctor
  final String code;
  final String tempPassword;

  const PatientInvite({
    required this.patientId,
    required this.patientName,
    required this.phone,
    required this.code,
    required this.tempPassword,
  });
}

class PatientInviteService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final Random _random = Random.secure();

  static const String _secondaryAppName = 'patientCreator';

  // No 0/O and 1/l/I, so the password is easy to read and type
  static const String _passwordChars =
      'ABCDEFGHJKMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789';
  static const int _passwordLength = 8;

  String _randomPassword() {
    return List.generate(
      _passwordLength,
          (_) => _passwordChars[_random.nextInt(_passwordChars.length)],
    ).join();
  }

  // Reserves a brand-new 6-digit code. The transaction guarantees that two
  // patients can never get the same code. Old codes are never deleted, because
  // their login accounts still exist and the same code could not be used again.
  Future<String> _reserveCode({
    required String patientId,
    required String doctorId,
  }) async {
    for (var attempt = 0; attempt < 20; attempt++) {
      final code = (100000 + _random.nextInt(900000)).toString();
      final ref = _db.collection('patientCodes').doc(code);

      final reserved = await _db.runTransaction<bool>((tx) async {
        final snap = await tx.get(ref);
        if (snap.exists) return false; // taken, try another code

        tx.set(ref, {
          'patientId': patientId,
          'doctorId': doctorId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return true;
      });

      if (reserved) return code;
    }
    throw Exception('Could not create a unique patient code.');
  }

  // A second Firebase "app" is used to create the patient's login, so the
  // doctor stays signed in on the main app.
  Future<FirebaseApp> _secondaryApp() async {
    try {
      return Firebase.app(_secondaryAppName);
    } catch (_) {
      try {
        return await Firebase.initializeApp(
          name: _secondaryAppName,
          options: Firebase.app().options,
        );
      } on FirebaseException catch (e) {
        if (e.code == 'duplicate-app') return Firebase.app(_secondaryAppName);
        rethrow;
      }
    }
  }

  // Creates the login account and returns its uid
  Future<String> _createAccount({
    required String code,
    required String password,
    required String name,
  }) async {
    final app = await _secondaryApp();
    final auth = FirebaseAuth.instanceFor(app: app);
    final email = PatientCode.toEmail(code);

    final cred = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = cred.user!.uid;

    // The patient's profile (written as the new patient)
    await FirebaseFirestore.instanceFor(app: app)
        .collection('users')
        .doc(uid)
        .set({'name': name, 'email': email, 'role': 'patient'});

    await auth.signOut(); // only signs out the second app
    return uid;
  }

  // Add a new patient + create their login
  Future<PatientInvite> createPatient({
    required Patient patient,
    required String doctorId,
  }) async {
    final ref = _db.collection('patients').doc(); // id is created first

    final code = await _reserveCode(patientId: ref.id, doctorId: doctorId);
    final password = _randomPassword();
    final uid = await _createAccount(
      code: code,
      password: password,
      name: patient.name,
    );

    await ref.set({
      ...patient.toMap(),
      'uid': uid,
      'patientCode': code,
      'passwordSet': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return PatientInvite(
      patientId: ref.id,
      patientName: patient.name,
      phone: patient.phone,
      code: code,
      tempPassword: password,
    );
  }

  // New code + new temporary password for an existing patient.
  // The old code stops working because the patient record points to the
  // new login account.
  Future<PatientInvite> resetAccess({
    required Patient patient,
    required String doctorId,
  }) async {
    final code = await _reserveCode(patientId: patient.id, doctorId: doctorId);
    final password = _randomPassword();
    final uid = await _createAccount(
      code: code,
      password: password,
      name: patient.name,
    );

    await _db.collection('patients').doc(patient.id).update({
      'uid': uid,
      'patientCode': code,
      'passwordSet': false,
    });

    // Appointments follow the patient to the new login account
    final appointments = await _db
        .collection('appointments')
        .where('doctorId', isEqualTo: doctorId)
        .where('patientId', isEqualTo: patient.id)
        .get();
    for (final doc in appointments.docs) {
      await doc.reference.update({'patientUid': uid});
    }

    return PatientInvite(
      patientId: patient.id,
      patientName: patient.name,
      phone: patient.phone,
      code: code,
      tempPassword: password,
    );
  }
}