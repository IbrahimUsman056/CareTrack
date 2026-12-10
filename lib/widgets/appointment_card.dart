import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../models/appointment.dart';
import 'status_chip.dart';

class AppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final bool showPatientName;
  final bool isDoctor;
  final VoidCallback? onTap;

  const AppointmentCard({
    super.key,
    required this.appointment,
    this.showPatientName = false,
    this.isDoctor = false,
    this.onTap,
  });

  String get _statusLabel {
    final a = appointment;
    if (a.status == Appointment.cancelled) return 'Cancelled';
    if (a.status == Appointment.completed) return 'Completed';
    if (a.isMissed) return 'Missed';
    return 'Scheduled';
  }

  Color get _statusColor {
    final a = appointment;
    if (a.isMissed) return AppColors.red;
    if (a.status == Appointment.scheduled) return AppColors.indigo;
    return AppColors.greyText;
  }

  String? get _requestLabel {
    final a = appointment;
    if (!a.hasRequest) return null;
    final isCancel = a.requestType == Appointment.requestCancel;
    if (isDoctor) {
      return isCancel ? 'Patient asked to cancel' : 'Patient asked to reschedule';
    }
    return isCancel ? 'Cancellation requested' : 'Reschedule requested';
  }

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    final title = showPatientName
        ? a.patientName
        : (a.reason.isEmpty ? 'Clinic visit' : a.reason);
    final time = DateFormat('hh:mm a').format(a.dateTime);
    final subtitle =
    (showPatientName && a.reason.isNotEmpty) ? '$time • ${a.reason}' : time;
    final requestLabel = _requestLabel;

    return Card(
      color: AppColors.lightGrey,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _statusColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      DateFormat('dd').format(a.dateTime),
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      DateFormat('MMM').format(a.dateTime),
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        StatusChip(label: _statusLabel, color: _statusColor),
                        if (requestLabel != null)
                          StatusChip(label: requestLabel, color: AppColors.red),
                      ],
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(Icons.chevron_right, color: AppColors.indigo),
            ],
          ),
        ),
      ),
    );
  }
}