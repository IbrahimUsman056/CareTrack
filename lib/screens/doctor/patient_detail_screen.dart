import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/patient.dart';
import '../../services/patient_service.dart';
import 'medicines_tab.dart';
import 'doctor_appointments_tab.dart';
import 'doctor_tests_tab.dart';
import '../../widgets/reading_list.dart';
import '../../widgets/reading_trends.dart';
import 'patient_form_screen.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/patient_access_card.dart';
import '../../widgets/state_views.dart';
import '../../models/reading.dart';

class PatientDetailScreen extends StatelessWidget {
  final String patientId;
  final PatientService _service = PatientService();

  PatientDetailScreen({super.key, required this.patientId});

  Future<void> _confirmDelete(BuildContext context, Patient patient) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete patient?'),
        content: Text(
          'This will permanently delete ${patient.name} and their medicines.',
        ),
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

    if (ok == true && context.mounted) {
      Navigator.pop(context); // leave this screen first
      await _service.deletePatient(patient.id, patient.doctorId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Patient?>(
      stream: _service.streamPatient(patientId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: const ErrorView(),
          );
        }

        final patient = snapshot.data;
        if (patient == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Patient not found')),
          );
        }

        return DefaultTabController(
          length: 5,
          child: Scaffold(
            appBar: AppBar(
              title: Text(patient.name),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PatientFormScreen(patient: patient),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context, patient),
                ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.white,
                unselectedLabelColor: Colors.white70,
                indicatorColor: AppColors.red,
                tabs: [
                  Tab(text: 'Overview'),
                  Tab(text: 'Readings'),
                  Tab(text: 'Medicines'),
                  Tab(text: 'Tests'),
                  Tab(text: 'Appointments'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _OverviewTab(patient: patient),
                ReadingList(
                  patientId: patient.id,
                  canDelete: false,
                  monitored: patient.monitoredReadings,
                ),
                MedicinesTab(patientId: patient.id),
                DoctorTestsTab(patientId: patient.id),
                DoctorAppointmentsTab(patientId: patient.id, patientName: patient.name, patientUid: patient.uid,),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final Patient patient;

  const _OverviewTab({required this.patient});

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
              UserAvatar(
                name: patient.name,
                photo: patient.photo,
                radius: 34,
                backgroundColor: AppColors.white,
                textColor: AppColors.indigo,
              ),
              const SizedBox(height: 12),
              Text(
                patient.name,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${patient.age} yrs • ${patient.gender}',
                style: const TextStyle(color: AppColors.white),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.phone, size: 16, color: Colors.white70),
                  const SizedBox(width: 6),
                  Text(
                    patient.phone,
                    style: const TextStyle(color: AppColors.white),
                  ),
                ],
              ),
              if (patient.email.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.email, size: 16, color: Colors.white70),
                    const SizedBox(width: 6),
                    Text(
                      patient.email,
                      style: const TextStyle(color: AppColors.white),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        PatientAccessCard(patient: patient),
        _InfoCard(
          title: 'Condition',
          icon: Icons.monitor_heart_outlined,
          text: patient.condition,
        ),
        _InfoCard(
          title: 'Care Instructions',
          icon: Icons.assignment_outlined,
          text: patient.careInstructions,
        ),
        _InfoCard(
          title: 'Follow-up Plan',
          icon: Icons.event_note_outlined,
          text: patient.followUpPlan,
        ),
        _InfoCard(
          title: 'Readings to monitor',
          icon: Icons.monitor_heart_outlined,
          text: Reading.allTypes
              .where(patient.monitoredReadings.contains)
              .map(Reading.labelFor)
              .join(', '),
        ),
        const SizedBox(height: 8),
        ReadingTrends(
          patientId: patient.id,
          monitored: patient.monitoredReadings,
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String text;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.text,
  });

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
}