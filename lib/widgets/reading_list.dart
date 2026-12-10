import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../models/reading.dart';
import '../services/reading_service.dart';

class ReadingList extends StatefulWidget {
  final String patientId;
  final bool canDelete;

  const ReadingList({
    super.key,
    required this.patientId,
    this.canDelete = true,
  });

  @override
  State<ReadingList> createState() => _ReadingListState();
}

class _ReadingListState extends State<ReadingList> {
  final _service = ReadingService();
  late final Stream<List<Reading>> _stream;
  String _filter = 'all';
  DateTimeRange? _range;

  @override
  void initState() {
    super.initState();
    _stream = _service.streamReadings(widget.patientId);
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: _range,
      helpText: 'Select dates',
    );
    if (picked != null) setState(() => _range = picked);
  }

  String get _rangeLabel {
    final f = DateFormat('dd MMM yyyy');
    final r = _range!;
    final sameDay = r.start.year == r.end.year &&
        r.start.month == r.end.month &&
        r.start.day == r.end.day;
    return sameDay ? f.format(r.start) : '${f.format(r.start)} - ${f.format(r.end)}';
  }

  Future<void> _confirmDelete(Reading reading) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete reading?'),
        content: Text(
          '${reading.typeLabel}: ${reading.displayValue} ${reading.unit}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.red),
            ),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _service.deleteReading(widget.patientId, reading.id);
    }
  }

  Widget _filterChip(String value, String label) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.indigo,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.black,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              _filterChip('all', 'All'),
              const SizedBox(width: 8),
              _filterChip(Reading.sugar, 'Sugar'),
              const SizedBox(width: 8),
              _filterChip(Reading.bp, 'Blood Pressure'),
              const SizedBox(width: 8),
              _filterChip(Reading.weight, 'Weight'),
            ],
          ),
        ),
        // Date filter
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: Row(
            children: [
              Flexible(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.indigo,
                  ),
                  onPressed: _pickRange,
                  icon: const Icon(Icons.date_range, size: 18),
                  label: Text(
                    _range == null ? 'Filter by date' : _rangeLabel,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (_range != null)
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Clear date filter',
                  onPressed: () => setState(() => _range = null),
                ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Reading>>(
            stream: _stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load readings.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.red),
                    ),
                  ),
                );
              }

              final all = snapshot.data ?? [];

              // 1) filter by type
              var readings = _filter == 'all'
                  ? all
                  : all.where((r) => r.type == _filter).toList();

              // 2) filter by date range (whole days, start to end inclusive)
              if (_range != null) {
                final from = DateTime(
                  _range!.start.year,
                  _range!.start.month,
                  _range!.start.day,
                );
                final to = DateTime(
                  _range!.end.year,
                  _range!.end.month,
                  _range!.end.day,
                ).add(const Duration(days: 1));

                readings = readings
                    .where((r) =>
                !r.dateTime.isBefore(from) && r.dateTime.isBefore(to))
                    .toList();
              }

              if (readings.isEmpty) {
                return Center(
                  child: Text(
                    _range == null
                        ? 'No readings yet.'
                        : 'No readings found for these dates.',
                    style: const TextStyle(color: AppColors.greyText),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                itemCount: readings.length,
                itemBuilder: (context, index) {
                  final r = readings[index];
                  final date =
                  DateFormat('dd MMM yyyy, hh:mm a').format(r.dateTime);

                  return Card(
                    color: AppColors.lightGrey,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(r.icon, color: AppColors.red),
                      title: Text(
                        r.typeLabel,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        r.note.isEmpty ? date : '$date\n${r.note}',
                      ),
                      isThreeLine: r.note.isNotEmpty,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${r.displayValue} ${r.unit}',
                            style: const TextStyle(
                              color: AppColors.indigo,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (widget.canDelete)
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              color: AppColors.red,
                              onPressed: () => _confirmDelete(r),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}