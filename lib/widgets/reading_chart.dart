import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../models/reading.dart';

class ReadingChart extends StatelessWidget {
  final List<Reading> readings;
  final String type;

  const ReadingChart({super.key, required this.readings, required this.type});

  // Picks a round step (1, 2, 5, 10 ...) so the left labels look neat
  double _niceInterval(double range) {
    const steps = [1.0, 2.0, 5.0, 10.0, 20.0, 25.0, 50.0, 100.0, 200.0, 500.0];
    for (final s in steps) {
      if (range / s <= 5) return s;
    }
    return 500;
  }

  Widget _legend(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (readings.isEmpty) return const SizedBox.shrink();

    final isBp = type == Reading.bp;

    // Oldest first, so the line runs from left (old) to right (new)
    final data = [...readings]
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    // X axis = number of days since the first reading
    final start = data.first.dateTime;
    double xOf(Reading r) => r.dateTime.difference(start).inMinutes / 1440.0;

    final mainSpots = data.map((r) => FlSpot(xOf(r), r.value)).toList();
    final diaSpots = isBp
        ? data.map((r) => FlSpot(xOf(r), r.value2 ?? 0)).toList()
        : <FlSpot>[];

    // ---------- Y axis range ----------
    final allY = [...mainSpots.map((s) => s.y), ...diaSpots.map((s) => s.y)];
    var minY = allY.reduce(math.min);
    var maxY = allY.reduce(math.max);

    final gap = maxY - minY;
    final pad = gap < 1 ? math.max(2.0, maxY * 0.1) : gap * 0.2;
    minY -= pad;
    maxY += pad;

    final yInterval = _niceInterval(maxY - minY);
    minY = (minY / yInterval).floorToDouble() * yInterval;
    maxY = (maxY / yInterval).ceilToDouble() * yInterval;
    if (minY < 0) minY = 0;
    if (type == Reading.spo2 && maxY > 100) maxY = 100;

    // ---------- X axis range ----------
    final realSpan = mainSpots.last.x;
    final maxX = realSpan == 0 ? 1.0 : realSpan;
    final xInterval = maxX / 2; // 3 labels: start, middle, end
    final dateFormat =
    realSpan < 1 ? DateFormat('hh:mm a') : DateFormat('dd MMM');

    DateTime dateOf(double x) =>
        start.add(Duration(minutes: (x * 1440).round()));

    LineChartBarData line(List<FlSpot> spots, Color color) {
      return LineChartBarData(
        spots: spots,
        isCurved: true,
        preventCurveOverShooting: true,
        color: color,
        barWidth: 3,
        dotData: FlDotData(show: spots.length <= 40),
        belowBarData: BarAreaData(
          show: !isBp,
          color: color.withValues(alpha: 0.1),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isBp)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                _legend(AppColors.indigo, 'Systolic'),
                _legend(AppColors.red, 'Diastolic'),
              ],
            ),
          ),
        SizedBox(
          height: 260,
          child: Padding(
            padding: const EdgeInsets.only(right: 16, top: 8),
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: maxX,
                minY: minY,
                maxY: maxY,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: yInterval,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Colors.grey.shade300, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: yInterval,
                      getTitlesWidget: (value, meta) => Text(
                        Reading.fmt(value),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.greyText,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: xInterval,
                      getTitlesWidget: (value, meta) {
                        // Hide labels that sit beyond the last reading
                        if (value > realSpan + 0.001) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            dateFormat.format(dateOf(value)),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.greyText,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (spot) => AppColors.black,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final date = DateFormat('dd MMM, hh:mm a')
                            .format(dateOf(spot.x));
                        final value = Reading.fmt(spot.y);

                        String text;
                        if (isBp) {
                          text = spot.barIndex == 0
                              ? '$date\nSystolic: $value'
                              : 'Diastolic: $value';
                        } else {
                          text = '$date\n$value ${Reading.unitFor(type)}';
                        }

                        return LineTooltipItem(
                          text,
                          const TextStyle(
                            color: AppColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  line(mainSpots, AppColors.indigo),
                  if (isBp) line(diaSpots, AppColors.red),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}