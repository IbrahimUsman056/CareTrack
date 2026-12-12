import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/reading.dart';
import '../services/reading_service.dart';
import 'reading_chart.dart';

// This widget is placed INSIDE a scrolling screen (doctor Overview and
// patient Home), so it does not scroll on its own.
class ReadingTrends extends StatefulWidget {
  final String patientId;
  final List<String> monitored;

  const ReadingTrends({
    super.key,
    required this.patientId,
    this.monitored = Reading.defaultMonitored,
  });

  @override
  State<ReadingTrends> createState() => _ReadingTrendsState();
}

class _ReadingTrendsState extends State<ReadingTrends> {
  final _service = ReadingService();
  late final Stream<List<Reading>> _stream;

  late String _type;
  int _days = 30; // 0 means "All"

  @override
  void initState() {
    super.initState();
    _type = Reading.sortedFor(widget.monitored).first;
    _stream = _service.streamReadings(widget.patientId);
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.indigo,
        showCheckmark: false,
        labelStyle: TextStyle(
          color: selected ? AppColors.white : AppColors.black,
          fontWeight: FontWeight.w600,
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }

  Widget _statCard(String label, String value) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.lightGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.greyText),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.indigo,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // [list] is newest first (that is how the service returns it)
  Widget _statsRow(List<Reading> list) {
    final isBp = _type == Reading.bp;

    final latest = list.first;

    final sorted = [...list]..sort((a, b) => a.value.compareTo(b.value));
    final low = sorted.first;
    final high = sorted.last;

    final avg = list.fold<double>(0, (sum, r) => sum + r.value) / list.length;
    final avg2 =
        list.fold<double>(0, (sum, r) => sum + (r.value2 ?? 0)) / list.length;

    final avgText = isBp ? '${avg.round()}/${avg2.round()}' : Reading.fmt(avg);

    return Row(
      children: [
        _statCard('Latest', latest.displayValue),
        _statCard('Average', avgText),
        _statCard('Highest', high.displayValue),
        _statCard('Lowest', low.displayValue),
      ],
    );
  }

  Widget _message(String text, {bool error = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(color: error ? AppColors.red : AppColors.greyText),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Health Trends',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        // Reading type chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final type in Reading.sortedFor(widget.monitored))
                _chip(
                  Reading.chipLabel(type),
                  _type == type,
                      () => setState(() => _type = type),
                ),
            ],
          ),
        ),
        // Date range chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip('7 days', _days == 7, () => setState(() => _days = 7)),
              _chip('30 days', _days == 30, () => setState(() => _days = 30)),
              _chip('90 days', _days == 90, () => setState(() => _days = 90)),
              _chip('All', _days == 0, () => setState(() => _days = 0)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<Reading>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return _message(
                'Could not load readings.\n${snapshot.error}',
                error: true,
              );
            }

            final all = snapshot.data ?? [];
            final cutoff = DateTime.now().subtract(Duration(days: _days));
            final list = all.where((r) {
              if (r.type != _type) return false;
              return _days == 0 || r.dateTime.isAfter(cutoff);
            }).toList();

            if (list.isEmpty) {
              return _message(
                'No ${Reading.labelFor(_type).toLowerCase()} readings '
                    'in this period.',
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _statsRow(list),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.lightGrey, width: 2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${Reading.labelFor(_type)} (${Reading.unitFor(_type)})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.indigo,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${list.length} '
                            '${list.length == 1 ? 'reading' : 'readings'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.greyText,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ReadingChart(readings: list, type: _type),
                    ],
                  ),
                ),
                if (list.length < 2)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Center(
                      child: Text(
                        'Add more readings to see a trend line.',
                        style: TextStyle(color: AppColors.greyText),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                const Center(
                  child: Text(
                    'Tap a point on the chart to see its value and date. '
                        'Charts show recorded readings only and are not '
                        'medical advice.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppColors.greyText),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}