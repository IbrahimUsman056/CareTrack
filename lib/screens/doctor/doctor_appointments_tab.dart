import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/appointment.dart';
import '../../services/appointment_service.dart';
import '../../widgets/appointment_card.dart';
import 'appointment_actions.dart';
import 'appointment_form_screen.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class DoctorAppointmentsTab extends StatefulWidget {
  final String patientId;
  final String patientName;
  final String patientUid;

  const DoctorAppointmentsTab({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.patientUid,
  });

  @override
  State<DoctorAppointmentsTab> createState() => _DoctorAppointmentsTabState();
}

class _DoctorAppointmentsTabState extends State<DoctorAppointmentsTab> {
  final _service = AppointmentService();
  late final Stream<List<Appointment>> _stream;

  @override
  void initState() {
    super.initState();
    final doctorId = context.read<AuthProvider>().user!.uid;
    _stream = _service.streamForPatientByDoctor(widget.patientId, doctorId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AppointmentFormScreen(
                patientId: widget.patientId,
                patientName: widget.patientName,
                patientUid: widget.patientUid,
              ),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<Appointment>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Could not load appointments.\n${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.red),
              ),
            );
          }

          final all = snapshot.data ?? [];
          if (all.isEmpty) {
            return const Center(
              child: Text(
                'No appointments yet.\nTap + to create one.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.greyText),
              ),
            );
          }

          // Upcoming first (soonest on top), then the rest (newest on top)
          final upcoming = all.where((a) => a.isUpcoming).toList();
          final others =
          all.where((a) => !a.isUpcoming).toList().reversed.toList();
          final list = [...upcoming, ...others];

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final a = list[index];
              return AppointmentCard(
                appointment: a,
                isDoctor: true,
                onTap: () => showDoctorAppointmentActions(context, a),
              );
            },
          );
        },
      ),
    );
  }
}