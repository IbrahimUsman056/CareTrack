import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/appointment.dart';
import '../../services/appointment_service.dart';
import '../../widgets/appointment_card.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class PatientAppointmentsTab extends StatefulWidget {
  final String patientId;

  const PatientAppointmentsTab({super.key, required this.patientId});

  @override
  State<PatientAppointmentsTab> createState() => _PatientAppointmentsTabState();
}

class _PatientAppointmentsTabState extends State<PatientAppointmentsTab> {
  final _service = AppointmentService();
  late final Stream<List<Appointment>> _stream;

  @override
  void initState() {
    super.initState();
    final uid = context.read<AuthProvider>().user!.uid;
    _stream = _service.streamForPatientUser(uid);
  }

  Future<String?> _askNote(String title) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Reason (optional)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Back'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(80, 40)),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  Future<void> _request(Appointment a, String type) async {
    final note = await _askNote(
      type == Appointment.requestCancel
          ? 'Request cancellation'
          : 'Request reschedule',
    );
    if (note == null) return; // user pressed Back

    await _service.sendRequest(a.id, type, note);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Request sent to your doctor')),
    );
  }

  void _openSheet(Appointment a) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEE, dd MMM yyyy • hh:mm a')
                          .format(a.dateTime),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (a.reason.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(a.reason),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
              if (a.hasRequest) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    a.requestType == Appointment.requestCancel
                        ? 'You asked to cancel this visit. Waiting for your doctor.'
                        : 'You asked to reschedule this visit. Waiting for your doctor.',
                    style: const TextStyle(color: AppColors.greyText),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.undo, color: AppColors.indigo),
                  title: const Text('Withdraw request'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _service.clearRequest(a.id);
                  },
                ),
              ] else ...[
                ListTile(
                  leading:
                  const Icon(Icons.event_repeat, color: AppColors.indigo),
                  title: const Text('Request to reschedule'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _request(a, Appointment.requestChange);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.event_busy, color: AppColors.red),
                  title: const Text('Request to cancel'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _request(a, Appointment.requestCancel);
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppColors.indigo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Appointment>>(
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
              'Your doctor has not scheduled any appointments yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.greyText),
            ),
          );
        }

        final upcoming = all.where((a) => a.isUpcoming).toList();
        final past = all.where((a) => !a.isUpcoming).toList().reversed.toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _heading('Upcoming'),
            if (upcoming.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'No upcoming appointments.',
                  style: TextStyle(color: AppColors.greyText),
                ),
              )
            else ...[
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Tap a visit to request a change or cancellation.',
                  style: TextStyle(fontSize: 12, color: AppColors.greyText),
                ),
              ),
              ...upcoming.map(
                    (a) => AppointmentCard(
                  appointment: a,
                  onTap: () => _openSheet(a),
                ),
              ),
            ],
            if (past.isNotEmpty) ...[
              const SizedBox(height: 8),
              _heading('Past'),
              ...past.map((a) => AppointmentCard(appointment: a)),
            ],
          ],
        );
      },
    );
  }
}