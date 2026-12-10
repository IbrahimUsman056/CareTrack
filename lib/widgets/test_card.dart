import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../models/test_item.dart';
import 'status_chip.dart';

class TestCard extends StatelessWidget {
  final TestItem test;
  final Widget? trailing;
  final VoidCallback? onTap;

  const TestCard({super.key, required this.test, this.trailing, this.onTap});

  Color get _color {
    if (test.isDone) return AppColors.greyText;
    if (test.isOverdue) return AppColors.red;
    return AppColors.indigo;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.lightGrey,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          test.isDone ? Icons.check_circle : Icons.science_outlined,
          color: _color,
        ),
        title: Text(
          test.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: test.isDone ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Due ${DateFormat('dd MMM yyyy').format(test.dueDate)}'),
            if (test.notes.isNotEmpty) Text(test.notes),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                StatusChip(label: test.statusLabel, color: _color),
                if (test.hasReport)
                  const StatusChip(
                    label: 'Report attached',
                    color: AppColors.black,
                  ),
              ],
            ),
          ],
        ),
        trailing: trailing,
      ),
    );
  }
}