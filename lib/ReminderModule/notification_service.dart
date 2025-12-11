import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Handles local notification initialization and scheduling.
class NotificationService {
  NotificationService._internal();
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // Callback to show notification dialog when notification is tapped
  Function(BuildContext, Map<String, dynamic>)? onNotificationTapped;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    // Initialize Android settings with icon
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    // Initialize iOS settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    // Handle notification tap
    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _initialized = true;
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Parse payload if available
    final payload = response.payload;
    if (payload != null && onNotificationTapped != null) {
      // In a real app, you'd parse JSON payload here
      // For now, we'll use a simple structure
      final data = {
        'id': response.id,
        'title': 'Time for Medication!',
        'time': '08:00 AM',
        'medication': 'AliBaba',
        'dosage': 'Biomega',
      };

      // Get the current context - in production, use a navigator key
      final context = _getCurrentContext();
      if (context != null) {
        onNotificationTapped!(context, data);
      }
    }
  }

  BuildContext? _getCurrentContext() {
    // Use a navigator key in production
    // For now, return null - the dialog will be shown via the callback
    return null;
  }

  Future<void> scheduleDaily({
    required int id,
    required DateTime time,
    required String title,
    required String body,
    String? medicationName,
    String? dosage,
  }) async {
    if (!_initialized) await init();

    final now = tz.TZDateTime.now(tz.local);
    final scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    ).add(scheduledIsPast(now, time) ? const Duration(days: 1) : Duration.zero);

    // Create rich notification with actions
    final androidDetails = AndroidNotificationDetails(
      'reminder_channel',
      'Medication Reminders',
      channelDescription: 'Notifications for medication reminders',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFF2E96B2),
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      styleInformation: BigTextStyleInformation(body),
      actions: <AndroidNotificationAction>[
        const AndroidNotificationAction(
          'taken',
          '✓ Taken',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'snooze',
          '◷ Snooze',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'skip',
          '✕ Skip',
          showsUserInterface: true,
        ),
      ],
      ticker: 'Medication reminder',
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 250, 250, 250]),
      playSound: true,
    );

    final iosDetails = const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'default',
    );

    // Create payload for notification tap handling
    final payload = {
      'id': id.toString(),
      'medication': medicationName ?? '',
      'dosage': dosage ?? '',
      'time': '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
    }.toString();

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
      payload: payload,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel(int id) async {
    if (!_initialized) await init();
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    if (!_initialized) await init();
    await _plugin.cancelAll();
  }

  bool scheduledIsPast(tz.TZDateTime now, DateTime time) {
    final todayTarget = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    return todayTarget.isBefore(now);
  }
}

