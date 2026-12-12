import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/patient.dart';
import '../screens/patient/change_password_screen.dart';

class SecurityCard extends StatelessWidget {
  final Patient patient;

  const SecurityCard({super.key, required this.patient});

  @override
  Widget build(BuildContext context) {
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
            const Row(
              children: [
                Icon(Icons.lock_outline, color: AppColors.red, size: 20),
                SizedBox(width: 8),
                Text(
                  'Login and security',
                  style: TextStyle(
                    color: AppColors.indigo,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (patient.patientCode.isNotEmpty) ...[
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
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.indigo,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangePasswordScreen(patientId: patient.id),
                  ),
                );
              },
              icon: const Icon(Icons.password, size: 18),
              label: const Text('Change password'),
            ),
          ],
        ),
      ),
    );
  }
}