import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReportService {
  // A Firestore document can hold at most 1 MB, and base64 makes a file about
  // one third bigger, so files up to about 700 KB are allowed.
  static const int maxBytes = 700 * 1000;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _testDoc(
      String patientId,
      String testId,
      ) {
    return _db
        .collection('patients')
        .doc(patientId)
        .collection('tests')
        .doc(testId);
  }

  // The file itself is kept in its own small sub-document
  DocumentReference<Map<String, dynamic>> _fileDoc(
      String patientId,
      String testId,
      ) {
    return _testDoc(patientId, testId).collection('files').doc('report');
  }

  Future<void> upload({
    required String patientId,
    required String testId,
    required Uint8List bytes,
    required String fileName,
    required String type, // 'image' or 'pdf'
  }) async {
    await _fileDoc(patientId, testId).set({'data': base64Encode(bytes)});

    // Only small info goes on the test, so the tests list stays fast
    await _testDoc(patientId, testId).update({
      'reportName': fileName,
      'reportType': type,
      'reportUploadedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<Uint8List?> download(String patientId, String testId) async {
    final doc = await _fileDoc(patientId, testId).get();
    if (!doc.exists) return null;
    return base64Decode(doc.data()!['data'] as String);
  }

  Future<void> remove(String patientId, String testId) async {
    await _fileDoc(patientId, testId).delete();
    await _testDoc(patientId, testId).update({
      'reportName': '',
      'reportType': '',
      'reportUploadedAt': FieldValue.delete(),
    });
  }
}