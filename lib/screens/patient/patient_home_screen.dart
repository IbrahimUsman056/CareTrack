import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/patient.dart';
import '../../providers/auth_provider.dart';
import '../../services/patient_service.dart';
import '../../widgets/reading_list.dart';
import '../../widgets/logout_dialog.dart';
import 'add_reading_screen.dart';
import 'patient_dashboard_tab.dart';
import 'patient_care_tab.dart';
import 'patient_profile_tab.dart';
import '../../widgets/medicine_reminder_sync.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key});

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  final _service = PatientService();
  late final Stream<Patient?> _patientStream;
  int _index = 0;

  static const _titles = [
    'My Health',
    'My Readings',
    'My Care',
    'My Profile',
  ];

  @override
  void initState() {
    super.initState();
    final email = context.read<AuthProvider>().user!.email;
    _patientStream = _service.streamPatientByEmail(email);
  }

  void _logout() => confirmLogout(context);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Patient?>(
      stream: _patientStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final patient = snapshot.data;

        // Doctor has not added a profile with this email yet
        if (patient == null) {
          final email = context.read<AuthProvider>().user!.email;
          return Scaffold(
            appBar: AppBar(
              title: const Text('My Health'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: _logout,
                ),
              ],
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.link_off,
                      size: 64,
                      color: AppColors.indigo,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Your clinic has not set up your profile yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Ask your doctor to add you as a patient using this '
                          'email:\n$email',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.greyText),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_index]),
            actions: [
              IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
            ],
          ),
          body: MedicineReminderSync(
            key: ValueKey(patient.id),
            patientId: patient.id,
            child: IndexedStack(
              index: _index,
              children: [
                PatientDashboardTab(
                  patient: patient,
                  onSeeHistory: () => setState(() => _index = 1),
                ),
                ReadingList(patientId: patient.id),
                PatientCareTab(patientId: patient.id),
                PatientProfileTab(patient: patient),
              ],
            ),
          ),
          floatingActionButton: _index == 1
              ? FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddReadingScreen(patientId: patient.id),
                ),
              );
            },
            child: const Icon(Icons.add),
          )
              : null,
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _index,
            onTap: (i) => setState(() => _index = i),
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppColors.indigo,
            unselectedItemColor: AppColors.greyText,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.monitor_heart_outlined),
                activeIcon: Icon(Icons.monitor_heart),
                label: 'Readings',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.medical_services_outlined),
                activeIcon: Icon(Icons.medical_services),
                label: 'Care',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                activeIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}