import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/reading.dart';

class ReadingService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _readings(String patientId) {
    return _db.collection('patients').doc(patientId).collection('readings');
  }

  // Live list, newest first
  Stream<List<Reading>> streamReadings(String patientId) {
    return _readings(patientId)
        .orderBy('dateTime', descending: true)
        .snapshots()
        .map((snap) =>
        snap.docs.map((d) => Reading.fromMap(d.data(), d.id)).toList());
  }

  Future<void> addReading(String patientId, Reading reading) async {
    await _readings(patientId).add(reading.toMap());
  }

  Future<void> deleteReading(String patientId, String readingId) async {
    await _readings(patientId).doc(readingId).delete();
  }
}