import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import 'dart:convert';
import 'dart:typed_data';
import '../core/utils/patient_code.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _service = AuthService();

  AppUser? _user;
  bool _isInitializing = true; // true while checking saved login
  bool _isLoading = false; // true while login/register is running
  String? _error;

  AppUser? get user => _user;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  String? get error => _error;

  AuthProvider() {
    _loadCurrentUser();
  }

  // Runs when the app starts: is someone already logged in?
  Future<void> _loadCurrentUser() async {
    final firebaseUser = _service.currentFirebaseUser;
    if (firebaseUser != null) {
      try {
        _user = await _service.getUser(firebaseUser.uid);
      } catch (_) {
        _user = null;
      }
    }
    _isInitializing = false;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _service.login(
        email: PatientCode.loginEmail(email),
        password: password,
      );
      if (_user == null) {
        _error = 'Account profile not found. Please register again.';
        await _service.logout();
      }
    } on FirebaseAuthException catch (e) {
      _error = _friendlyError(e);
    } catch (_) {
      _error = 'Something went wrong. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return _user != null;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _service.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
        role: role,
      );
    } on FirebaseAuthException catch (e) {
      _error = _friendlyError(e);
    } catch (_) {
      _error = 'Something went wrong. Please try again.';
    }

    _isLoading = false;
    notifyListeners();
    return _user != null;
  }

  Future<void> logout() async {
    await _service.logout();
    _user = null;
    notifyListeners();
    await NotificationService.instance.cancelAll();
  }

  Future<void> savePhoto(Uint8List bytes) async {
    final current = _user;
    if (current == null) return;
    await _service.saveUserPhoto(current.uid, bytes);
    _user = current.copyWith(photo: base64Encode(bytes));
    notifyListeners();
  }

  Future<void> removePhoto() async {
    final current = _user;
    if (current == null) return;
    await _service.removeUserPhoto(current.uid);
    _user = current.copyWith(photo: '');
    notifyListeners();
  }

  String _friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Please enter a valid email.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect login details. Please check your email or '
            'patient code and your password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes and try again.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}