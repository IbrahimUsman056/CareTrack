import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/app_user.dart';
import 'dart:convert';
import 'dart:typed_data';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentFirebaseUser => _auth.currentUser;

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = AppUser(
      uid: cred.user!.uid,
      name: name,
      email: email,
      role: role,
    );

    await _db.collection('users').doc(user.uid).set(user.toMap());
    return user;
  }

  Future<AppUser?> login({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return getUser(cred.user!.uid);
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(doc.data()!, doc.id);
  }

  Future<void> saveUserPhoto(String uid, Uint8List bytes) async {
    await _db
        .collection('users')
        .doc(uid)
        .update({'photo': base64Encode(bytes)});
  }

  Future<void> removeUserPhoto(String uid) async {
    await _db.collection('users').doc(uid).update({'photo': ''});
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}