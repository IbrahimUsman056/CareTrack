import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/medicine.dart';
import '../models/patient.dart';
import 'dart:convert';
import 'dart:typed_data';

class PatientService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _patients =>
      _db.collection('patients');

  // ---------- Patients ----------

  // Live list of one doctor's patients, sorted by name
  Stream<List<Patient>> streamDoctorPatients(String doctorId) {
    return _patients
        .where('doctorId', isEqualTo: doctorId)
        .snapshots()
        .map((snap) {
      final list =
      snap.docs.map((d) => Patient.fromMap(d.data(), d.id)).toList();
      list.sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return list;
    });
  }

  // Live data of a single patient
  Stream<Patient?> streamPatient(String patientId) {
    return _patients.doc(patientId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Patient.fromMap(doc.data()!, doc.id);
    });
  }

  Future<void> addPatient(Patient patient) async {
    await _patients.add({
      ...patient.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updatePatient(Patient patient) async {
    await _patients.doc(patient.id).update(patient.toMap());
  }

  Future<void> deletePatient(String patientId) async {
    // Delete the medicines inside this patient first
    final meds = await _patients.doc(patientId).collection('medicines').get();
    for (final doc in meds.docs) {
      await doc.reference.delete();
    }

    final readings = await _patients.doc(patientId).collection('readings').get();
    for (final doc in readings.docs) {
      await doc.reference.delete();
    }

    final tests = await _patients.doc(patientId).collection('tests').get();
    for (final doc in tests.docs) {
      await doc.reference.collection('files').doc('report').delete();
      await doc.reference.delete();
    }

    final appointments = await _db
        .collection('appointments')
        .where('patientId', isEqualTo: patientId)
        .get();
    for (final doc in appointments.docs) {
      await doc.reference.delete();
    }

    await _patients.doc(patientId).delete();
  }

  // Finds the patient record that matches a patient's login email
  Stream<Patient?> streamPatientByEmail(String email) {
    return _patients
        .where('email', isEqualTo: email.trim().toLowerCase())
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      final doc = snap.docs.first;
      return Patient.fromMap(doc.data(), doc.id);
    });
  }

  // ---------- Profile picture ----------

  Future<void> savePatientPhoto(String patientId, Uint8List bytes) async {
    await _patients.doc(patientId).update({'photo': base64Encode(bytes)});
  }

  Future<void> removePatientPhoto(String patientId) async {
    await _patients.doc(patientId).update({'photo': ''});
  }

  // ---------- Medicines ----------

  Stream<List<Medicine>> streamMedicines(String patientId) {
    return _patients
        .doc(patientId)
        .collection('medicines')
        .snapshots()
        .map((snap) =>
        snap.docs.map((d) => Medicine.fromMap(d.data(), d.id)).toList());
  }

  Future<void> addMedicine(String patientId, Medicine medicine) async {
    await _patients
        .doc(patientId)
        .collection('medicines')
        .add(medicine.toMap());
  }

  Future<void> updateMedicine(String patientId, Medicine medicine) async {
    await _patients
        .doc(patientId)
        .collection('medicines')
        .doc(medicine.id)
        .update(medicine.toMap());
  }

  Future<void> deleteMedicine(String patientId, String medicineId) async {
    await _patients
        .doc(patientId)
        .collection('medicines')
        .doc(medicineId)
        .delete();
  }
}