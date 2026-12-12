class Validators {
  static String? required(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter $fieldName';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    if (!value.contains('@') || !value.contains('.')) {
      return 'Please enter a valid email';
    }
    return null;
  }

  // Login box: an email (doctors) or a 6-digit patient code (patients)
  static String? emailOrCode(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Please enter your email or patient code';

    if (text.contains('@')) {
      if (!text.contains('.')) return 'Please enter a valid email';
      return null;
    }

    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 6) return 'Patient code must be 6 digits';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  // Registration: at least 8 characters, with a letter and a number
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) return 'Please enter a password';
    if (value.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Use letters and numbers';
    }
    return null;
  }
}