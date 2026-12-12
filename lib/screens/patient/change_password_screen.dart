import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../services/patient_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/logout_dialog.dart';

class ChangePasswordScreen extends StatefulWidget {
  final String patientId;
  final bool forced; // true = first login, the patient must choose a password

  const ChangePasswordScreen({
    super.key,
    required this.patientId,
    this.forced = false,
  });

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _hide = true;
  bool _saving = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String _friendly(FirebaseAuthException e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
        return widget.forced
            ? 'The temporary password is not correct.'
            : 'The current password is not correct.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'requires-recent-login':
        return 'Please log out, log in again and try once more.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a few minutes.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return 'Could not change the password. Please try again.';
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.red),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      await AuthService().changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      await PatientService().markPasswordSet(widget.patientId);
      if (!mounted) return;

      setState(() => _saving = false);

      if (!widget.forced) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.pop(context);
        messenger.showSnackBar(
          const SnackBar(content: Text('Password changed')),
        );
      }
      // When forced, the home screen switches over by itself.
    } on FirebaseAuthException catch (e) {
      _fail(_friendly(e));
    } catch (_) {
      _fail('Could not change the password. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.forced,
        title: Text(widget.forced ? 'Choose your password' : 'Change password'),
        actions: [
          if (widget.forced)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => confirmLogout(context),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.forced) ...[
                  const Text(
                    'Welcome to CareTrack!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.indigo,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'For your safety, please replace the temporary password '
                        'from your message with a password only you know.',
                    style: TextStyle(color: AppColors.greyText),
                  ),
                  const SizedBox(height: 20),
                ],
                CustomTextField(
                  controller: _currentController,
                  label: widget.forced
                      ? 'Temporary password (from your message)'
                      : 'Current password',
                  icon: Icons.lock_outline,
                  obscureText: _hide,
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Please enter your current password'
                      : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _newController,
                  label: 'New password',
                  icon: Icons.lock_reset,
                  obscureText: _hide,
                  validator: (v) {
                    if (v == null || v.length < 8) {
                      return 'Use at least 8 characters';
                    }
                    if (v == _currentController.text) {
                      return 'Choose a different password';
                    }
                    return null;
                  },
                  suffixIcon: IconButton(
                    icon: Icon(
                      _hide ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _confirmController,
                  label: 'Confirm new password',
                  icon: Icons.lock_reset,
                  obscureText: _hide,
                  validator: (v) => v != _newController.text
                      ? 'Passwords do not match'
                      : null,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      color: AppColors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('Save password'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}