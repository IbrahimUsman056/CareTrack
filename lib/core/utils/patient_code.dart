import '../constants/app_strings.dart';

class PatientCode {
  // 482913 -> 482913@patients.caretrack.app (the patient never sees this)
  static String toEmail(String code) {
    return '$code@${AppStrings.patientEmailDomain}';
  }

  static String digitsOnly(String text) {
    return text.replaceAll(RegExp(r'[^0-9]'), '');
  }

  // What was typed in the login box (an email or a patient code)
  // -> the email used to sign in with Firebase
  static String loginEmail(String input) {
    final text = input.trim();
    if (text.contains('@')) return text;
    return toEmail(digitsOnly(text));
  }
}