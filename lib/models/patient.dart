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
    );
  }
}