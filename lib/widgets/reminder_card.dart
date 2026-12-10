import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/medicine.dart';
import '../services/notification_service.dart';
import 'status_chip.dart';

class ReminderCard extends StatelessWidget {
  const ReminderCard({super.key});

  @override
  Widget build(BuildContext context) {
    final service = NotificationService.instance;

    return Card(
      color: AppColors.lightGrey,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: AppColors.red,
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  'Medicine reminders',
                  style: TextStyle(
                    color: AppColors.indigo,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'You get one reminder at each time below, only when you have '
                  'medicines for that time.',
              style: TextStyle(fontSize: 12, color: AppColors.greyText),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<Set<String>>(
              valueListenable: service.activeSlots,
              builder: (context, active, _) {
                return Column(
                  children: [
                    for (final slot in Medicine.allTimes)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(
                              Medicine.timeIcon(slot),
                              color: AppColors.indigo,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${Medicine.timeLabel(slot)} • '
                                    '${NotificationService.timeText(slot)}',
                              ),
                            ),
                            StatusChip(
                              label: active.contains(slot)
                                  ? 'On'
                                  : 'No medicines',
                              color: active.contains(slot)
                                  ? AppColors.indigo
                                  : AppColors.greyText,
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: service.blocked,
              builder: (context, blocked, _) {
                if (!blocked) return const SizedBox.shrink();
                return const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'Notifications are turned off for CareTrack in your phone '
                        'settings, so reminders cannot show.',
                    style: TextStyle(fontSize: 12, color: AppColors.red),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}