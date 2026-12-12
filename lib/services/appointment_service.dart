import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/appointment.dart';

class AppointmentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('appointments');

  // Oldest first. Sorting here avoids needing a Firestore index.
  Stream<List<Appointment>> _stream(Query<Map<String, dynamic>> query) {
    return query.snapshots().map((snap) {
      final list =
      snap.docs.map((d) => Appointment.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return list;
    });
  }

  // Doctor: the appointments of ONE of their patients
  Stream<List<Appointment>> streamForPatientByDoctor(
      String patientId,
      String doctorId,
      ) =>
      _stream(
        _col
            .where('doctorId', isEqualTo: doctorId)
            .where('patientId', isEqualTo: patientId),
      );

  // Patient: their own appointments (matched by login account)
  Stream<List<Appointment>> streamForPatientUser(String patientUid) =>
      _stream(_col.where('patientUid', isEqualTo: patientUid));

  Stream<List<Appointment>> streamForDoctor(String doctorId) =>
      _stream(_col.where('doctorId', isEqualTo: doctorId));

  Future<void> add(Appointment a) async {
    await _col.add({
      ...a.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Doctor: new date/time (also clears any pending request)
  Future<void> reschedule(String id, DateTime dateTime) async {
    await _col.doc(id).update({
      'dateTime': Timestamp.fromDate(dateTime),
      'requestType': Appointment.requestNone,
      'requestNote': '',
    });
  }

  // Doctor: completed / cancelled (also clears any pending request)
  Future<void> setStatus(String id, String status) async {
    await _col.doc(id).update({
      'status': status,
      'requestType': Appointment.requestNone,
      'requestNote': '',
    });
  }

  // Patient: ask to change or cancel
  Future<void> sendRequest(String id, String type, String note) async {
    await _col.doc(id).update({
      'requestType': type,
      'requestNote': note,
    });
  }

  // Patient withdraws, or doctor declines
  Future<void> clearRequest(String id) async {
    await _col.doc(id).update({
      'requestType': Appointment.requestNone,
      'requestNote': '',
    });
  }

  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}