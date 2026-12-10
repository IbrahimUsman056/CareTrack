import 'package:cloud_firestore/cloud_firestore.dart';

class TestItem {
  final String id;
  final String name;
  final DateTime dueDate; // date only (midnight)
  final String notes;
  final bool isDone;
  final String reportName; // '' = no report uploaded
  final String reportType; // 'image', 'pdf' or ''
  final DateTime? reportUploadedAt;

  TestItem({
    required this.id,
    required this.name,
    required this.dueDate,
    this.notes = '',
    this.isDone = false,
    this.reportName = '',
    this.reportType = '',
    this.reportUploadedAt,
  });

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool get isOverdue => !isDone && dueDate.isBefore(_today);
  bool get isDueToday => !isDone && dueDate == _today;
  bool get hasReport => reportName.isNotEmpty;

  String get statusLabel {
    if (isDone) return 'Done';
    if (isOverdue) return 'Overdue';
    if (isDueToday) return 'Due today';
    return 'Upcoming';
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'dueDate': Timestamp.fromDate(dueDate),
      'notes': notes,
      'isDone': isDone,
      'reportName': reportName,
      'reportType': reportType,
    };
  }

  factory TestItem.fromMap(Map<String, dynamic> map, String id) {
    final raw = (map['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now();
    return TestItem(
      id: id,
      name: map['name'] ?? '',
      dueDate: DateTime(raw.year, raw.month, raw.day),
      notes: map['notes'] ?? '',
      isDone: map['isDone'] ?? false,
      reportName: map['reportName'] ?? '',
      reportType: map['reportType'] ?? '',
      reportUploadedAt: (map['reportUploadedAt'] as Timestamp?)?.toDate(),
    );
  }
}