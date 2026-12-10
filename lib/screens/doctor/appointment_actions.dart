import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../models/appointment.dart';
import '../../services/appointment_service.dart';

Future<bool> _confirm(
    BuildContext context,
    String title,
    String message,
    String yesLabel,
    ) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('No'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yesLabel, style: const TextStyle(color: AppColors.red)),
        ),
      ],
    ),
  );
  return ok == true;
}

void showDoctorAppointmentActions(BuildContext context, Appointment a) {
  final service = AppointmentService();

  Future<void> reschedule() async {
    final picked = await pickDateTime(context, initial: a.dateTime);
    if (picked != null) await service.reschedule(a.id, picked);
  }

  Future<void> cancelAppointment() async {
    final ok = await _confirm(
      context,
      'Cancel appointment?',
      'Mark this appointment as cancelled?',
      'Cancel it',
    );
    if (ok) await service.setStatus(a.id, Appointment.cancelled);
  }

  Future<void> deleteAppointment() async {
    final ok = await _confirm(
      context,
      'Delete appointment?',
      'This will remove it completely.',
      'Delete',
    );
    if (ok) await service.delete(a.id);
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      Widget action(
          IconData icon,
          String label,
          Future<void> Function() onTap, {
            Color color = AppColors.indigo,
          }) {
        return ListTile(
          leading: Icon(icon, color: color),
          title: Text(label),
          onTap: () async {
            Navigator.pop(ctx);
            await onTap();
          },
        );
      }

      final isCancelRequest = a.requestType == Appointment.requestCancel;

      return SafeArea(
        child: SingleChildScrollView(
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
                      a.patientName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('EEE, dd MMM yyyy • hh:mm a')
                          .format(a.dateTime),
                      style: const TextStyle(color: AppColors.greyText),
                    ),
                    if (a.reason.isNotEmpty) Text(a.reason),
                    const SizedBox(height: 12),
                    if (a.hasRequest)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.red.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isCancelRequest
                                  ? 'Patient asked to cancel'
                                  : 'Patient asked to reschedule',
                              style: const TextStyle(
                                color: AppColors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              a.requestNote.isEmpty
                                  ? 'No reason given'
                                  : a.requestNote,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (a.hasRequest) ...[
                if (isCancelRequest)
                  action(
                    Icons.event_busy,
                    'Approve cancellation',
                        () => service.setStatus(a.id, Appointment.cancelled),
                    color: AppColors.red,
                  )
                else
                  action(
                    Icons.event_repeat,
                    'Pick a new date and time',
                    reschedule,
                  ),
                action(
                  Icons.close,
                  'Decline request',
                      () => service.clearRequest(a.id),
                ),
                const Divider(),
              ],
              if (a.status == Appointment.scheduled) ...[
                action(
                  Icons.check_circle_outline,
                  'Mark as completed',
                      () => service.setStatus(a.id, Appointment.completed),
                ),
                action(Icons.event_repeat, 'Reschedule', reschedule),
                action(
                  Icons.event_busy,
                  'Cancel appointment',
                  cancelAppointment,
                  color: AppColors.red,
                ),
              ],
              action(
                Icons.delete_outline,
                'Delete appointment',
                deleteAppointment,
                color: AppColors.red,
              ),
            ],
          ),
        ),
      );
    },
  );
}