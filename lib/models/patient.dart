import 'reading.dart';

class Patient {
  final String id;
  final String doctorId;
  final String name;
  final int age;
  final String gender;
  final String phone;
  final String email;
  final String condition;
  final String careInstructions;
  final String followUpPlan;
  final String photo; // profile picture (base64 text), '' = none
  final String uid; // login account id ('' = older patient, email login)
  final String patientCode; // 6-digit code ('' = none)
  final bool passwordSet; // false until the patient chooses a password
  final List<String> monitoredReadings; // readings this patient should record

  Patient({
    required this.id,
    required this.doctorId,
    required this.name,
    required this.age,
    required this.gender,
    required this.phone,
    required this.email,
    required this.condition,
    required this.careInstructions,
    required this.followUpPlan,
    this.photo = '',
    this.uid = '',
    this.patientCode = '',
    this.passwordSet = true,
    this.monitoredReadings = Reading.defaultMonitored,
  });

  Map<String, dynamic> toMap() {
    return {
      'doctorId': doctorId,
      'name': name,
      'age': age,
      'gender': gender,
      'phone': phone,
      'email': email,
      'condition': condition,
      'careInstructions': careInstructions,
      'followUpPlan': followUpPlan,
      'monitoredReadings': monitoredReadings,
    };
  }

  factory Patient.fromMap(Map<String, dynamic> map, String id) {
    return Patient(
      id: id,
      doctorId: map['doctorId'] ?? '',
      name: map['name'] ?? '',
      age: (map['age'] as num?)?.toInt() ?? 0,
      gender: map['gender'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      condition: map['condition'] ?? '',
      careInstructions: map['careInstructions'] ?? '',
      followUpPlan: map['followUpPlan'] ?? '',
      photo: map['photo'] ?? '',
      uid: map['uid'] ?? '',
      patientCode: map['patientCode'] ?? '',
      passwordSet: map['passwordSet'] ?? true,
      monitoredReadings: map['monitoredReadings'] == null
          ? Reading.defaultMonitored
          : (map['monitoredReadings'] as List)
          .map((e) => e.toString())
          .toList(),
    );
  }
}