import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../models/patient.dart';
import '../providers/auth_provider.dart';
import '../screens/doctor/patient_invite_screen.dart';
import '../services/patient_invite_service.dart';
import 'status_chip.dart';

class PatientAccessCard extends StatefulWidget {
  final Patient patient;

  const PatientAccessCard({super.key, required this.patient});

  @override
  State<PatientAccessCard> createState() => _PatientAccessCardState();
}

class _PatientAccessCardState extends State<PatientAccessCard> {
  bool _busy = false;

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset access?'),
        content: const Text(
          'This creates a NEW patient code and temporary password. The old '
              'code stops working. Use this if the patient forgot their password '
              'or never received the message.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Reset',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    final doctorId = context.read<AuthProvider>().user!.uid;
    setState(() => _busy = true);

    try {
      final invite = await PatientInviteService().resetAccess(
        patient: widget.patient,
        doctorId: doctorId,
      );
      if (!mounted) return;
      setState(() => _busy = false);

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => PatientInviteScreen(invite: invite)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not reset access. Please try again.'),
          backgroundColor: AppColors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final patient = widget.patient;

    // Older patients (email login) have no code
    if (patient.patientCode.isEmpty) return const SizedBox.shrink();

    final active = patient.passwordSet;

    return Card(
      color: AppColors.lightGrey,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.vpn_key_outlined,
                    color: AppColors.red, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Patient login',
                    style: TextStyle(
                      color: AppColors.indigo,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                StatusChip(
                  label: active ? 'Active' : 'Invited',
                  color: active ? AppColors.indigo : AppColors.red,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Patient code: '),
                SelectableText(
                  patient.patientCode,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              active
                  ? 'The patient has logged in and chosen their own password.'
                  : 'Waiting for the patient to log in and choose a password.',
              style: const TextStyle(fontSize: 12, color: AppColors.greyText),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.indigo,
              ),
              onPressed: _busy ? null : _reset,
              icon: _busy
                  ? const SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Icon(Icons.refresh, size: 18),
              label: const Text('Reset access and resend invite'),
            ),
            const SizedBox(height: 4),
            const Text(
              'Use this if the patient forgot their password or did not '
                  'receive the message.',
              style: TextStyle(fontSize: 11, color: AppColors.greyText),
            ),
          ],
        ),
      ),
    );
  }
}