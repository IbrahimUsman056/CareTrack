import '../constants/app_strings.dart';

class InviteMessage {
  static String build({
    required String patientName,
    required String doctorName,
    required String code,
    required String password,
  }) {
    final lines = <String>[
      'Assalam o Alaikum $patientName,',
      '',
      '$doctorName has added you to ${AppStrings.appName} to track your '
          'health between clinic visits.',
      '',
      'Patient code: $code',
      'Temporary password: $password',
      '',
      if (AppStrings.appDownloadLink.isNotEmpty)
        'Download the app: ${AppStrings.appDownloadLink}',
      'Open the app, enter your patient code and password, then choose '
          'your own password.',
      '',
      'Please do not share these details with anyone.',
    ];
    return lines.join('\n');
  }
}