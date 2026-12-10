import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/medicine.dart';

class ReminderTime {
  final int hour; // 24-hour clock
  final int minute;

  const ReminderTime(this.hour, this.minute);
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  // ---------- Change the reminder times here (24-hour clock) ----------
  static const Map<String, ReminderTime> reminderTimes = {
    Medicine.morning: ReminderTime(8, 0),
    Medicine.afternoon: ReminderTime(14, 0),
    Medicine.evening: ReminderTime(20, 0),
  };

  static const String _channelId = 'medicine_reminders';
  static const String _channelName = 'Medicine reminders';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Reminders to take your medicines',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  bool _ready = false;
  bool _askedForPermission = false;

  // Jobs run one after another, so two updates can never mix together
  Future<void> _queue = Future.value();

  // Times of day that currently have a reminder (shown on the Profile tab)
  final ValueNotifier<Set<String>> activeSlots =
  ValueNotifier<Set<String>>({});

  // True when the phone blocks notifications for CareTrack
  final ValueNotifier<bool> blocked = ValueNotifier<bool>(false);

  // "8:00 AM"
  static String timeText(String slot) {
    final t = reminderTimes[slot]!;
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  // ---------- Setup (called once from main.dart) ----------
  Future<void> init() async {
    if (_ready) return;

    try {
      tzdata.initializeTimeZones();

      // Use the phone's own time zone (falls back to Pakistan time)
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Asia/Karachi'));
      }

      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Notification setup failed: $e');
    }
  }

  // ---------- Permission (Android 13+ asks the user) ----------
  Future<bool> _ensurePermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;

    final enabled = await android.areNotificationsEnabled() ?? false;
    if (enabled) return true;

    // Ask only once per app start, so the patient is not nagged
    if (_askedForPermission) return false;
    _askedForPermission = true;
    return await android.requestNotificationsPermission() ?? false;
  }

  // Next date that falls on [weekday] at the reminder time
  tz.TZDateTime _nextInstance(int weekday, ReminderTime time) {
    final now = tz.TZDateTime.now(tz.local);
    var date = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    while (date.weekday != weekday || date.isBefore(now)) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  // ---------- Main job: rebuild all reminders from the medicine list ----------
  Future<void> syncMedicineReminders(List<Medicine> medicines) {
    _queue = _queue.then((_) => _sync(medicines)).catchError((Object e) {
      debugPrint('Reminder sync failed: $e');
    });
    return _queue;
  }

  Future<void> _sync(List<Medicine> medicines) async {
    await init();
    await _plugin.cancelAll(); // start clean

    // Which times of day have at least one medicine?
    final active = Medicine.allTimes
        .where((slot) => medicines.any((m) => m.hasTime(slot)))
        .toSet();

    if (active.isNotEmpty) {
      final allowed = await _ensurePermission();
      blocked.value = !allowed;

      if (allowed) {
        for (var weekday = 1; weekday <= 7; weekday++) {
          for (var i = 0; i < Medicine.allTimes.length; i++) {
            final slot = Medicine.allTimes[i];

            // Skip this day/time if no medicine is assigned to it
            final hasMedicine =
            medicines.any((m) => m.takenOn(weekday) && m.hasTime(slot));
            if (!hasMedicine) continue;

            await _plugin.zonedSchedule(
              weekday * 10 + i, // unique id for each day + time
              'Medicine reminder',
              'Take your ${Medicine.timeLabel(slot).toLowerCase()} '
                  'medicines as prescribed.',
              _nextInstance(weekday, reminderTimes[slot]!),
              _details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              // Repeats every week on the same day and time
              matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            );
          }
        }
      }
    }

    activeSlots.value = active;
  }

  // ---------- Called on logout ----------
  Future<void> cancelAll() {
    _queue = _queue.then((_) async {
      await init();
      await _plugin.cancelAll();
      activeSlots.value = {};
      blocked.value = false;
    }).catchError((Object e) {
      debugPrint('Cancel reminders failed: $e');
    });
    return _queue;
  }
}