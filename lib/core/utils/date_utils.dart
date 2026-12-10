import 'package:flutter/material.dart';

/// Shows a date picker, then a time picker.
/// Returns null if the user cancels or picks a time in the past.
Future<DateTime?> pickDateTime(
    BuildContext context, {
      DateTime? initial,
    }) async {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final start = (initial != null && initial.isAfter(today)) ? initial : today;

  final date = await showDatePicker(
    context: context,
    initialDate: start,
    firstDate: today,
    lastDate: today.add(const Duration(days: 365)),
  );
  if (date == null || !context.mounted) return null;

  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial ?? now),
  );
  if (time == null || !context.mounted) return null;

  final result = DateTime(date.year, date.month, date.day, time.hour, time.minute);

  if (result.isBefore(DateTime.now())) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please choose a time in the future')),
    );
    return null;
  }
  return result;
}