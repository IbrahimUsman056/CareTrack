import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/appointment.dart';
import '../../providers/auth_provider.dart';
import '../../services/appointment_service.dart';
import '../../widgets/custom_text_field.dart';

class AppointmentFormScreen extends StatefulWidget {
  final String patientId;
  final String patientName;
  final String patientUid;

  const AppointmentFormScreen({
    super.key,
    required this.patientId,
    required this.patientName,
    required this.patientUid,
  });

  @override
  State<AppointmentFormScreen> createState() => _AppointmentFormScreenState();
}

class _AppointmentFormScreenState extends State<AppointmentFormScreen> {
  final _service = AppointmentService();
  final _reasonController = TextEditingController();

  DateTime? _date;
  TimeOfDay? _time;
  bool _saving = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.red),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (_date == null || _time == null) {
      _showError('Please choose a date and a time');
      return;
    }

    final dateTime = DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );

    if (dateTime.isBefore(DateTime.now())) {
      _showError('Please choose a time in the future');
      return;
    }

    final doctorId = context.read<AuthProvider>().user!.uid;
    setState(() => _saving = true);

    try {
      await _service.add(
        Appointment(
          id: '',
          patientId: widget.patientId,
          patientName: widget.patientName,
          patientUid: widget.patientUid,
          doctorId: doctorId,
          dateTime: dateTime,
          reason: _reasonController.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        _showError('Could not save. Please try again.');
      }
    }
  }

  Widget _pickerTile(IconData icon, String text, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.lightGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.indigo),
            const SizedBox(width: 12),
            Text(text),
            const Spacer(),
            const Text('Change', style: TextStyle(color: AppColors.red)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Appointment')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.person, color: AppColors.indigo),
                  const SizedBox(width: 8),
                  Text(
                    widget.patientName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _pickerTile(
                Icons.calendar_today_outlined,
                _date == null
                    ? 'Select date'
                    : DateFormat('EEE, dd MMM yyyy').format(_date!),
                _pickDate,
              ),
              const SizedBox(height: 12),
              _pickerTile(
                Icons.access_time,
                _time == null ? 'Select time' : _time!.format(context),
                _pickTime,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _reasonController,
                label: 'Reason (e.g. Monthly check-up)',
                icon: Icons.notes_outlined,
                maxLines: 2,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    color: AppColors.white,
                    strokeWidth: 2,
                  ),
                )
                    : const Text('Save Appointment'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}