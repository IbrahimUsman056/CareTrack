import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/appointment.dart';
import '../../providers/auth_provider.dart';
import '../../services/appointment_service.dart';
import '../../widgets/appointment_card.dart';
import 'appointment_actions.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({super.key});

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen> {
  final _service = AppointmentService();
  late final Stream<List<Appointment>> _stream;
  String _filter = 'upcoming'; // upcoming | requests | past

  @override
  void initState() {
    super.initState();
    final doctorId = context.read<AuthProvider>().user!.uid;
    _stream = _service.streamForDoctor(doctorId);
  }

  Widget _chip(String value, String label) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.indigo,
        showCheckmark: false,
        labelStyle: TextStyle(
          color: selected ? AppColors.white : AppColors.black,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appointments')),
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
          final upcoming = all.where((a) => a.isUpcoming).toList();
          final requests = all.where((a) => a.hasRequest).toList();
          final past =
          all.where((a) => !a.isUpcoming).toList().reversed.toList();

          final list = _filter == 'upcoming'
              ? upcoming
              : _filter == 'requests'
              ? requests
              : past;

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: [
                    _chip('upcoming', 'Upcoming (${upcoming.length})'),
                    _chip('requests', 'Requests (${requests.length})'),
                    _chip('past', 'Past (${past.length})'),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const Center(
                  child: Text(
                    'Nothing here.',
                    style: TextStyle(color: AppColors.greyText),
                  ),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final a = list[index];
                    return AppointmentCard(
                      appointment: a,
                      showPatientName: true,
                      isDoctor: true,
                      onTap: () =>
                          showDoctorAppointmentActions(context, a),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}