import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'patient_appointments_tab.dart';
import 'patient_medicines_tab.dart';
import 'patient_tests_tab.dart';

class PatientCareTab extends StatelessWidget {
  final String patientId;

  const PatientCareTab({super.key, required this.patientId});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            labelColor: AppColors.indigo,
            unselectedLabelColor: AppColors.greyText,
            indicatorColor: AppColors.red,
            tabs: [
              Tab(text: 'Medicines'),
              Tab(text: 'Tests'),
              Tab(text: 'Appointments'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                PatientMedicinesTab(patientId: patientId),
                PatientTestsTab(patientId: patientId),
                PatientAppointmentsTab(patientId: patientId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}