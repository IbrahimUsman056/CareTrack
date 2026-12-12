import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/medicine.dart';
import '../../services/patient_service.dart';
import '../../widgets/medicine_planner.dart';
import '../../widgets/state_views.dart';

class PatientMedicinesTab extends StatefulWidget {
  final String patientId;

  const PatientMedicinesTab({super.key, required this.patientId});

  @override
  State<PatientMedicinesTab> createState() => _PatientMedicinesTabState();
}

class _PatientMedicinesTabState extends State<PatientMedicinesTab> {
  final _service = PatientService();
  late final Stream<List<Medicine>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = _service.streamMedicines(widget.patientId);
  }

  // "Today" card: medicines grouped by time of day
  Widget _todayCard(List<Medicine> medicines) {
    final now = DateTime.now();
    final todays = medicines.where((m) => m.takenOn(now.weekday)).toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.indigo,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Today's medicines",
            style: TextStyle(
              color: AppColors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            DateFormat('EEEE, dd MMM').format(now),
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          if (todays.isEmpty)
            const Text(
              'No medicines scheduled for today.',
              style: TextStyle(color: AppColors.white),
            )
          else
            for (final time in Medicine.allTimes)
              if (todays.any((m) => m.hasTime(time)))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Medicine.timeIcon(time),
                        color: AppColors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Medicine.timeLabel(time),
                              style: const TextStyle(
                                color: AppColors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            for (final m in todays.where((m) => m.hasTime(time)))
                              Text(
                                m.dose.isEmpty ? m.name : '${m.name} • ${m.dose}',
                                style: const TextStyle(color: Colors.white70),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Medicine>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) return const ErrorView();
        final medicines = snapshot.data ?? [];

        if (medicines.isEmpty) {
          return const Center(
            child: Text(
              'Your doctor has not added any medicines yet.',
              style: TextStyle(color: AppColors.greyText),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _todayCard(medicines),
            const SizedBox(height: 24),
            const Text(
              'Weekly Planner',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            const Text(
              'The highlighted row is today.',
              style: TextStyle(fontSize: 12, color: AppColors.greyText),
            ),
            const SizedBox(height: 10),
            MedicinePlanner(medicines: medicines),
            const SizedBox(height: 24),
            const Text(
              'All medicines',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            for (final m in medicines)
              Card(
                color: AppColors.lightGrey,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  leading: const Icon(Icons.medication, color: AppColors.red),
                  title: Text(
                    m.dose.isEmpty ? m.name : '${m.name} • ${m.dose}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    [
                      '${m.daysSummary} • ${m.timesSummary}',
                      m.notes,
                    ].where((s) => s.isNotEmpty).join('\n'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}