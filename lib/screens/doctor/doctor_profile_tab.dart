import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/patient.dart';
import '../../providers/auth_provider.dart';
import '../../services/patient_service.dart';
import '../../widgets/logout_dialog.dart';
import '../../widgets/profile_photo_picker.dart';
import '../../widgets/status_chip.dart';

class DoctorProfileTab extends StatelessWidget {
  const DoctorProfileTab({super.key});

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
            Text(text),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          Center(
            child: ProfilePhotoPicker(
              name: user.name,
              photo: user.photo,
              onSave: (bytes) => context.read<AuthProvider>().savePhoto(bytes),
              onRemove: () => context.read<AuthProvider>().removePhoto(),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Dr. ${user.name}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: StatusChip(label: 'Doctor', color: AppColors.indigo),
          ),
          const SizedBox(height: 24),
          _item('Name', Icons.person_outline, user.name),
          _item('Email', Icons.email_outlined, user.email),
          StreamBuilder<List<Patient>>(
            stream: PatientService().streamDoctorPatients(user.uid),
            builder: (context, snapshot) {
              final count = snapshot.data?.length;
              return _item(
                'My patients',
                Icons.people_outline,
                count == null ? '...' : '$count',
              );
            },
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.red,
              side: const BorderSide(color: AppColors.red),
              minimumSize: const Size(double.infinity, 48),
            ),
            onPressed: () => confirmLogout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}