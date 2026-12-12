import 'package:cloud_firestore/cloud_firestore.dart';

class Appointment {
  // status values
  static const String scheduled = 'scheduled';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';

  // patient request values
  static const String requestNone = 'none';
  static const String requestChange = 'change';
  static const String requestCancel = 'cancel';

  final String id;
  final String patientId;
  final String patientUid; // login account id of the patient
  final String patientName;
  final String doctorId;
  final DateTime dateTime;
  final String reason;
  final String status;
  final String requestType;
  final String requestNote;

  Appointment({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.dateTime,
    this.reason = '',
    this.status = scheduled,
    this.requestType = requestNone,
    this.requestNote = '',
    this.patientUid = '',
  });

  // The patient has asked to change or cancel and the doctor has not answered
  bool get hasRequest => status == scheduled && requestType != requestNone;

  // Still "scheduled" but the time has already passed
  bool get isMissed => status == scheduled && dateTime.isBefore(DateTime.now());

  // Scheduled and still in the future
  bool get isUpcoming => status == scheduled && !isMissed;

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'patientUid': patientUid,
      'patientName': patientName,
      'doctorId': doctorId,
      'dateTime': Timestamp.fromDate(dateTime),
      'reason': reason,
      'status': status,
      'requestType': requestType,
      'requestNote': requestNote,
    };
  }

  factory Appointment.fromMap(Map<String, dynamic> map, String id) {
    return Appointment(
      id: id,
      patientId: map['patientId'] ?? '',
      patientUid: map['patientUid'] ?? '',
      patientName: map['patientName'] ?? '',
      doctorId: map['doctorId'] ?? '',
      dateTime: (map['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reason: map['reason'] ?? '',
      status: map['status'] ?? scheduled,
      requestType: map['requestType'] ?? requestNone,
      requestNote: map['requestNote'] ?? '',
    );
  }
}