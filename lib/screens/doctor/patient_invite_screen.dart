import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/invite_message.dart';
import '../../core/utils/phone_utils.dart';
import '../../providers/auth_provider.dart';
import '../../services/patient_invite_service.dart';

class PatientInviteScreen extends StatelessWidget {
  final PatientInvite invite;

  const PatientInviteScreen({super.key, required this.invite});

  String _message(BuildContext context) {
    final user = context.read<AuthProvider>().user;
    final doctorName = user == null ? 'Your doctor' : 'Dr. ${user.name}';

    return InviteMessage.build(
      patientName: invite.patientName,
      doctorName: doctorName,
      code: invite.code,
      password: invite.tempPassword,
    );
  }

  void _snack(BuildContext context, String text, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? AppColors.red : null,
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    _snack(context, '$label copied');
  }

  // Opens WhatsApp with the message ready. The doctor taps Send.
  Future<void> _sendWhatsApp(BuildContext context) async {
    final message = _message(context);
    final number = PhoneUtils.toInternational(invite.phone);
    final uri = Uri.parse(
      'https://wa.me/$number?text=${Uri.encodeComponent(message)}',
    );

    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }

    if (!opened && context.mounted) {
      _snack(
        context,
        'Could not open WhatsApp. Tap "Copy message" and paste it into a chat.',
        error: true,
      );
    }
  }

  Widget _credential(
      BuildContext context, {
        required String label,
        required String value,
        required String note,
      }) {
    return Card(
      color: AppColors.lightGrey,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.greyText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    value,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppColors.indigo,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.greyText,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.copy, color: AppColors.indigo),
              tooltip: 'Copy',
              onPressed: () => _copy(context, value, label),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final message = _message(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Patient added')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Center(
              child: Icon(
                Icons.check_circle,
                size: 64,
                color: AppColors.indigo,
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                '${invite.patientName} has been added',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'WhatsApp: ${invite.phone}',
                style: const TextStyle(color: AppColors.greyText),
              ),
            ),
            const SizedBox(height: 20),
            _credential(
              context,
              label: 'Patient code',
              value: invite.code,
              note: 'The patient types this to log in.',
            ),
            _credential(
              context,
              label: 'Temporary password',
              value: invite.tempPassword,
              note: 'Shown only now and not saved anywhere. The patient '
                  'chooses their own password at first login.',
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () => _sendWhatsApp(context),
              icon: const Icon(Icons.chat),
              label: const Text('Send on WhatsApp'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.indigo,
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: () => _copy(context, message, 'Message'),
              icon: const Icon(Icons.copy),
              label: const Text('Copy message'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Message preview',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.indigo,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.lightGrey,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(message, style: const TextStyle(fontSize: 13)),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Done',
                style: TextStyle(color: AppColors.red),
              ),
            ),
          ],
        ),
      ),
    );
  }
}