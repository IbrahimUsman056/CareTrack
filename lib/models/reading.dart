import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Reading {
  static const String sugar = 'sugar';
  static const String bp = 'bp';
  static const String weight = 'weight';

  final String id;
  final String type; // 'sugar', 'bp' or 'weight'
  final double value; // sugar (mg/dL), weight (kg) or BP systolic
  final double? value2; // BP diastolic (only used for 'bp')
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

  // ---------- Helpers for showing a reading ----------

  static String labelFor(String type) {
    switch (type) {
      case bp:
        return 'Blood Pressure';
      case weight:
        return 'Weight';
      default:
        return 'Blood Sugar';
    }
  }

  static String unitFor(String type) {
    switch (type) {
      case bp:
        return 'mmHg';
      case weight:
        return 'kg';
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
      default:
        return Icons.water_drop;
    }
  }

  // 120.0 -> "120", 72.5 -> "72.5"
  static String fmt(double v) {
    return v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  }

  String get typeLabel => labelFor(type);
  String get unit => unitFor(type);
  IconData get icon => iconFor(type);

  String get displayValue {
    if (type == bp) return '${fmt(value)}/${fmt(value2 ?? 0)}';
    return fmt(value);
  }

  // ---------- Firestore ----------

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