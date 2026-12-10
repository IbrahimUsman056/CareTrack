import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/patient.dart';
import 'user_avatar.dart';

class PatientCard extends StatelessWidget {
  final Patient patient;
  final VoidCallback onTap;

  const PatientCard({super.key, required this.patient, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.lightGrey,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        leading: UserAvatar(
          name: patient.name,
          photo: patient.photo,
          radius: 22,
        ),
        title: Text(
          patient.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${patient.condition} • ${patient.age} yrs'),
        trailing: const Icon(Icons.chevron_right, color: AppColors.indigo),
      ),
    );
  }
}