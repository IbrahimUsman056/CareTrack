import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/patient.dart';
import '../../models/reading.dart';
import '../../widgets/reading_trends.dart';
import 'add_reading_screen.dart';

class PatientDashboardTab extends StatelessWidget {
  final Patient patient;
  final VoidCallback onSeeHistory;

  const PatientDashboardTab({
    super.key,
    required this.patient,
    required this.onSeeHistory,
  });

  void _openAdd(BuildContext context, String type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddReadingScreen(
          patientId: patient.id,
          initialType: type,
        ),
      ),
    );
  }

  Widget _quickAdd(BuildContext context, String type, String label) {
    return Expanded(
      child: InkWell(
        onTap: () => _openAdd(context, type),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.lightGrey,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(Reading.iconFor(type), color: AppColors.red, size: 28),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.indigo,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${patient.name}',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Condition: ${patient.condition}',
                style: const TextStyle(color: AppColors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Add a reading',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _quickAdd(context, Reading.sugar, 'Blood Sugar'),
            const SizedBox(width: 10),
            _quickAdd(context, Reading.bp, 'Blood Pressure'),
            const SizedBox(width: 10),
            _quickAdd(context, Reading.weight, 'Weight'),
          ],
        ),
        const SizedBox(height: 24),
        ReadingTrends(patientId: patient.id),
        Center(
          child: TextButton(
            onPressed: onSeeHistory,
            child: const Text(
              'View all readings',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        ),
      ],
    );
  }
}