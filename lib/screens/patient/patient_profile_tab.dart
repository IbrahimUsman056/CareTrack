import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/patient.dart';
import '../../widgets/reminder_card.dart';
import '../../services/patient_service.dart';
import '../../widgets/profile_photo_picker.dart';
import '../../widgets/security_card.dart';

class PatientProfileTab extends StatelessWidget {
  final Patient patient;

  const PatientProfileTab({super.key, required this.patient});

  Widget _item(String title, IconData icon, String text) {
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
                Icon(icon, color: AppColors.red, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.indigo,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(text.isEmpty ? 'Not added' : text),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ProfilePhotoPicker(
            name: patient.name,
            photo: patient.photo,
            onSave: (bytes) =>
                PatientService().savePatientPhoto(patient.id, bytes),
            onRemove: () => PatientService().removePatientPhoto(patient.id),
          ),
        ),
        const SizedBox(height: 16),
        _item('Name', Icons.person_outline, patient.name),
        _item(
          'Age and gender',
          Icons.cake_outlined,
          '${patient.age} yrs • ${patient.gender}',
        ),
        _item('WhatsApp number', Icons.phone_outlined, patient.phone),
        if (patient.email.isNotEmpty)
          _item('Email', Icons.email_outlined, patient.email),
        _item('Condition', Icons.monitor_heart_outlined, patient.condition),
        _item(
          'Care instructions',
          Icons.assignment_outlined,
          patient.careInstructions,
        ),
        _item(
          'Follow-up plan',
          Icons.event_note_outlined,
          patient.followUpPlan,
        ),
        SecurityCard(patient: patient),
        const SizedBox(height: 4),
        const ReminderCard(),
      ],
    );
  }
}