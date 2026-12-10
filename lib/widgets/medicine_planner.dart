import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/medicine.dart';

// Weekly chart: one row per day, one column per time of day.
// Medicines taken at the same time on the same day are grouped in one cell.
class MedicinePlanner extends StatelessWidget {
  final List<Medicine> medicines;

  const MedicinePlanner({super.key, required this.medicines});

  List<Medicine> _at(int weekday, String time) {
    final list = medicines
        .where((m) => m.takenOn(weekday) && m.hasTime(time))
        .toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Widget _headerCell(String time) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Medicine.timeIcon(time), color: AppColors.white, size: 18),
          const SizedBox(height: 2),
          Text(
            Medicine.timeLabel(time),
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayCell(int weekday, bool isToday) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            Medicine.dayName(weekday),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: isToday ? AppColors.indigo : AppColors.black,
            ),
          ),
          if (isToday)
            const Text(
              'Today',
              style: TextStyle(
                fontSize: 9,
                color: AppColors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  Widget _medCell(List<Medicine> list) {
    if (list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(10),
        child: Center(
          child: Text('-', style: TextStyle(color: AppColors.greyText)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final m in list)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                m.name,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.lightGrey, width: 2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Table(
          columnWidths: const {0: FixedColumnWidth(50)},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: const TableBorder(
            horizontalInside: BorderSide(color: AppColors.lightGrey),
            verticalInside: BorderSide(color: AppColors.lightGrey),
          ),
          children: [
            // Header row
            TableRow(
              decoration: const BoxDecoration(color: AppColors.indigo),
              children: [
                const SizedBox(height: 48),
                for (final time in Medicine.allTimes) _headerCell(time),
              ],
            ),
            // One row per day
            for (final day in Medicine.allDays)
              TableRow(
                decoration: BoxDecoration(
                  color: day == today
                      ? AppColors.indigo.withValues(alpha: 0.08)
                      : AppColors.white,
                ),
                children: [
                  _dayCell(day, day == today),
                  for (final time in Medicine.allTimes)
                    _medCell(_at(day, time)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}