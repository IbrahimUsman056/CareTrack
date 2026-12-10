class AppUser {
  final String uid;
  final String name;
  final String email;
  final String role; // 'doctor' or 'patient'
  final String photo; // profile picture (base64 text), '' = none

  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.photo = '',
  });

  bool get isDoctor => role == 'doctor';
  bool get isPatient => role == 'patient';

  AppUser copyWith({String? photo}) {
    return AppUser(
      uid: uid,
      name: name,
      email: email,
      role: role,
      photo: photo ?? this.photo,
    );
  }

  // The picture is saved separately, so it is NOT part of toMap
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'role': role,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map, String uid) {
    return AppUser(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'patient',
      photo: map['photo'] ?? '',
    );
  }
}