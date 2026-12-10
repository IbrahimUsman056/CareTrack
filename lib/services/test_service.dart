import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/test_item.dart';

class TestService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _tests(String patientId) {
    return _db.collection('patients').doc(patientId).collection('tests');
  }

  // Pending tests first (earliest due date first), finished tests last
  Stream<List<TestItem>> streamTests(String patientId) {
    return _tests(patientId).snapshots().map((snap) {
      final list =
      snap.docs.map((d) => TestItem.fromMap(d.data(), d.id)).toList();
      list.sort((a, b) {
        if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
        return a.dueDate.compareTo(b.dueDate);
      });
      return list;
    });
  }

  Future<void> addTest(String patientId, TestItem test) async {
    await _tests(patientId).add(test.toMap());
  }

  Future<void> setDone(String patientId, String testId, bool done) async {
    await _tests(patientId).doc(testId).update({'isDone': done});
  }

  Future<void> deleteTest(String patientId, String testId) async {
    final test = _tests(patientId).doc(testId);
    await test.collection('files').doc('report').delete();
    await test.delete();
  }
}