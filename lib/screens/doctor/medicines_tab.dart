import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/medicine.dart';
import '../../services/patient_service.dart';
import '../../widgets/medicine_planner.dart';
import 'medicine_form_screen.dart';
import '../../widgets/state_views.dart';

class MedicinesTab extends StatelessWidget {
  final String patientId;
  final PatientService _service = PatientService();

  MedicinesTab({super.key, required this.patientId});

  void _openForm(BuildContext context, [Medicine? medicine]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            MedicineFormScreen(patientId: patientId, medicine: medicine),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Medicine m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete medicine?'),
        content: Text('Remove ${m.name} from this patient?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        ],
      ),
    );

    if (ok == true) await _service.deleteMedicine(patientId, m.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<Medicine>>(
        stream: _service.streamMedicines(patientId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return const ErrorView();
          final medicines = snapshot.data ?? [];

          if (medicines.isEmpty) {
            return const Center(
              child: Text(
                'No medicines added yet.\nTap + to add one.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.greyText),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: [
              const Text(
                'Weekly Planner',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              const Text(
                'This is the schedule your patient sees.',
                style: TextStyle(fontSize: 12, color: AppColors.greyText),
              ),
              const SizedBox(height: 10),
              MedicinePlanner(medicines: medicines),
              const SizedBox(height: 24),
              const Text(
                'Medicines',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 2),
              const Text(
                'Tap a medicine to edit its dose, times or days.',
                style: TextStyle(fontSize: 12, color: AppColors.greyText),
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
                    onTap: () => _openForm(context, m),
                    leading:
                    const Icon(Icons.medication, color: AppColors.red),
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
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      color: AppColors.red,
                      onPressed: () => _confirmDelete(context, m),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}