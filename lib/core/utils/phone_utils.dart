class PhoneUtils {
  // 0300 1234567, +92 300 1234567 and 923001234567 all become 923001234567
  static String toInternational(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.startsWith('00')) {
      digits = digits.substring(2); // 0092300... -> 92300...
    } else if (digits.startsWith('0')) {
      digits = '92${digits.substring(1)}'; // 0300... -> 92300...
    } else if (digits.length == 10 && digits.startsWith('3')) {
      digits = '92$digits'; // 300... -> 92300...
    }
    return digits;
  }

  static bool isValid(String raw) {
    final digits = toInternational(raw);
    return digits.length >= 11 && digits.length <= 15;
  }
}