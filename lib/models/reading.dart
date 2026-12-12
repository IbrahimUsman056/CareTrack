import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Reading {
  // ---------- Supported reading types ----------
  static const String sugar = 'sugar';
  static const String bp = 'bp';
  static const String weight = 'weight';
  static const String temperature = 'temperature';
  static const String heartRate = 'heartRate';
  static const String spo2 = 'spo2';

  // All supported readings, in the order they are shown
  static const List<String> allTypes = [
    sugar,
    bp,
    weight,
    temperature,
    heartRate,
    spo2,
  ];

  // Patients saved before the doctor could choose get these three
  static const List<String> defaultMonitored = [sugar, bp, weight];

  // Body temperature unit. For Celsius, change these three lines
  // to '°C', 32 and 43.
  static const String tempUnit = '°F';
  static const int tempMin = 90;
  static const int tempMax = 110;

  // The patient's assigned readings first (usual order), then all the others
  static List<String> sortedFor(List<String> monitored) {
    return [
      ...allTypes.where(monitored.contains),
      ...allTypes.where((type) => !monitored.contains(type)),
    ];
  }

  // ---------- Names, units and icons ----------

  static String labelFor(String type) {
    switch (type) {
      case bp:
        return 'Blood Pressure';
      case weight:
        return 'Weight';
      case temperature:
        return 'Body Temperature';
      case heartRate:
        return 'Heart Rate';
      case spo2:
        return 'Blood Oxygen (SpO₂)';
      default:
        return 'Blood Sugar';
    }
  }

  // Short name for filter chips
  static String chipLabel(String type) {
    switch (type) {
      case bp:
        return 'Blood Pressure';
      case weight:
        return 'Weight';
      case temperature:
        return 'Temperature';
      case heartRate:
        return 'Heart Rate';
      case spo2:
        return 'SpO₂';
      default:
        return 'Blood Sugar';
    }
  }

  // Label of the input box on the Add reading screen
  static String inputLabel(String type) {
    switch (type) {
      case weight:
        return 'Weight (kg)';
      case temperature:
        return 'Body temperature ($tempUnit)';
      case heartRate:
        return 'Heart rate (bpm)';
      case spo2:
        return 'Blood oxygen SpO₂ (%)';
      default:
        return 'Blood sugar (mg/dL)';
    }
  }

  static String unitFor(String type) {
    switch (type) {
      case bp:
        return 'mmHg';
      case weight:
        return 'kg';
      case temperature:
        return tempUnit;
      case heartRate:
        return 'bpm';
      case spo2:
        return '%';
      default:
        return 'mg/dL';
    }
  }

  static IconData iconFor(String type) {
    switch (type) {
      case bp:
        return Icons.favorite;
      case weight:
        return Icons.monitor_weight_outlined;
      case temperature:
        return Icons.thermostat;
      case heartRate:
        return Icons.monitor_heart;
      case spo2:
        return Icons.air;
      default:
        return Icons.water_drop;
    }
  }

  // Smallest and largest value the app accepts (blood pressure has its own
  // two boxes, so it is not used here)
  static int minFor(String type) {
    switch (type) {
      case weight:
        return 1;
      case temperature:
        return tempMin;
      case heartRate:
        return 20;
      case spo2:
        return 50;
      default:
        return 10;
    }
  }

  static int maxFor(String type) {
    switch (type) {
      case weight:
        return 500;
      case temperature:
        return tempMax;
      case heartRate:
        return 250;
      case spo2:
        return 100;
      default:
        return 1000;
    }
  }

  // 120.0 -> "120", 72.5 -> "72.5"
  static String fmt(double v) {
    return v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  }

  // ---------- One reading ----------

  final String id;
  final String type;
  final double value; // BP: systolic
  final double? value2; // BP: diastolic
  final String note;
  final DateTime dateTime;

  Reading({
    required this.id,
    required this.type,
    required this.value,
    this.value2,
    this.note = '',
    required this.dateTime,
  });

  String get typeLabel => labelFor(type);
  String get unit => unitFor(type);
  IconData get icon => iconFor(type);

  String get displayValue {
    if (type == bp) return '${fmt(value)}/${fmt(value2 ?? 0)}';
    return fmt(value);
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'value': value,
      if (value2 != null) 'value2': value2,
      'note': note,
      'dateTime': Timestamp.fromDate(dateTime),
    };
  }

  factory Reading.fromMap(Map<String, dynamic> map, String id) {
    return Reading(
      id: id,
      type: map['type'] ?? sugar,
      value: (map['value'] as num?)?.toDouble() ?? 0,
      value2: (map['value2'] as num?)?.toDouble(),
      note: map['note'] ?? '',
      dateTime: (map['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}