import 'package:flutter/material.dart';

class Medicine {
  // Times of day
  static const String morning = 'morning';
  static const String afternoon = 'afternoon';
  static const String evening = 'evening';
  static const List<String> allTimes = [morning, afternoon, evening];

  // Days follow DateTime.weekday: Monday = 1 ... Sunday = 7
  static const List<int> allDays = [1, 2, 3, 4, 5, 6, 7];
  static const List<String> dayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static String dayName(int weekday) => dayNames[weekday - 1];

  static String timeLabel(String time) {
    switch (time) {
      case afternoon:
        return 'Afternoon';
      case evening:
        return 'Evening';
      default:
        return 'Morning';
    }
  }

  static IconData timeIcon(String time) {
    switch (time) {
      case afternoon:
        return Icons.wb_sunny;
      case evening:
        return Icons.nights_stay;
      default:
        return Icons.wb_twilight;
    }
  }

  final String id;
  final String name;
  final String dose;
  final String notes;
  final List<int> days; // which weekdays
  final List<String> times; // morning / afternoon / evening

  Medicine({
    required this.id,
    required this.name,
    this.dose = '',
    this.notes = '',
    this.days = allDays,
    this.times = const [morning],
  });

  bool takenOn(int weekday) => days.contains(weekday);
  bool hasTime(String time) => times.contains(time);

  // "Every day" or "Mon, Wed, Fri"
  String get daysSummary {
    if (days.length == 7) return 'Every day';
    final sorted = [...days]..sort();
    return sorted.map(dayName).join(', ');
  }

  // "Morning, Evening"
  String get timesSummary {
    return allTimes.where(times.contains).map(timeLabel).join(', ');
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'dose': dose,
      'notes': notes,
      'days': days,
      'times': times,
    };
  }

  factory Medicine.fromMap(Map<String, dynamic> map, String id) {
    final rawDays = map['days'] as List?;
    final rawTimes = map['times'] as List?;

    return Medicine(
      id: id,
      name: map['name'] ?? '',
      dose: map['dose'] ?? '',
      notes: map['notes'] ?? '',
      // Medicines saved before this update have no schedule:
      // they are treated as "every day, morning".
      days: rawDays == null
          ? allDays
          : rawDays.map((e) => (e as num).toInt()).toList(),
      times: rawTimes == null
          ? const [morning]
          : rawTimes.map((e) => e.toString()).toList(),
    );
  }
}