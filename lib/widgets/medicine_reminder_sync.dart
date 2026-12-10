import 'dart:async';
import 'package:flutter/material.dart';
import '../models/medicine.dart';
import '../services/notification_service.dart';
import '../services/patient_service.dart';

// Wrap a screen with this widget. While the screen is open, every change to
// the patient's medicines refreshes the phone's reminders.
class MedicineReminderSync extends StatefulWidget {
  final String patientId;
  final Widget child;

  const MedicineReminderSync({
    super.key,
    required this.patientId,
    required this.child,
  });

  @override
  State<MedicineReminderSync> createState() => _MedicineReminderSyncState();
}

class _MedicineReminderSyncState extends State<MedicineReminderSync> {
  StreamSubscription<List<Medicine>>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = PatientService().streamMedicines(widget.patientId).listen(
          (medicines) {
        NotificationService.instance.syncMedicineReminders(medicines);
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}