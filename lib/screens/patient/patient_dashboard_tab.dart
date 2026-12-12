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
          monitored: patient.monitoredReadings,
        ),
      ),
    );
  }

  // Big tile for a reading the doctor asked for
  Widget _quickAdd(BuildContext context, String type) {
    return InkWell(
      onTap: () => _openAdd(context, type),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 96,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.lightGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Reading.iconFor(type), color: AppColors.red, size: 28),
            const SizedBox(height: 6),
            Text(
              Reading.labelFor(type),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assigned = Reading.allTypes
        .where(patient.monitoredReadings.contains)
        .toList();
    final others = Reading.allTypes
        .where((type) => !patient.monitoredReadings.contains(type))
        .toList();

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
          'Your readings',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const Text(
          'Chosen by your doctor. Tap one to add a reading.',
          style: TextStyle(fontSize: 12, color: AppColors.greyText),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            const spacing = 10.0;
            final tileWidth = (constraints.maxWidth - spacing * 2) / 3;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final type in assigned)
                  SizedBox(
                    width: tileWidth,
                    child: _quickAdd(context, type),
                  ),
              ],
            );
          },
        ),
        if (others.isNotEmpty)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              iconColor: AppColors.indigo,
              textColor: AppColors.indigo,
              title: const Text(
                'Other readings',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Not required by your doctor, but you can record them if '
                    'needed',
                style: TextStyle(fontSize: 12, color: AppColors.greyText),
              ),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final type in others)
                        ActionChip(
                          avatar: Icon(
                            Reading.iconFor(type),
                            size: 18,
                            color: AppColors.indigo,
                          ),
                          label: Text(Reading.chipLabel(type)),
                          onPressed: () => _openAdd(context, type),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        const SizedBox(height: 16),
        ReadingTrends(
          patientId: patient.id,
          monitored: patient.monitoredReadings,
        ),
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