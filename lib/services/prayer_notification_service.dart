import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/prayer.dart';

class ReminderPermissionResult {
  const ReminderPermissionResult({
    required this.notifications,
    required this.exactAlarms,
  });

  final bool notifications;
  final bool exactAlarms;
}

class PrayerNotificationService {
  PrayerNotificationService._();
  static final PrayerNotificationService instance =
      PrayerNotificationService._();

  static const _channelId = 'lq_prayer_alerts_v3';
  static const _channelName = 'Prayer reminders';
  static const _channelDescription =
      'Gentle reminders when each daily prayer time begins.';
  static const _snoozeIdBase = 900000;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  void Function(String? payload)? _onNotificationTap;
  bool _initialized = false;

  Future<void> initialize({
    required void Function(String? payload) onNotificationTap,
  }) async {
    _onNotificationTap = onNotificationTap;
    if (_initialized) return;

    tz_data.initializeTimeZones();
    final localZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localZone.identifier));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        _onNotificationTap?.call(response.payload);
      },
    );
    _initialized = true;
  }

  Future<String?> getLaunchDetails() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      return details?.notificationResponse?.payload;
    }
    return null;
  }

  Future<ReminderPermissionResult> requestPermissions() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) {
      return const ReminderPermissionResult(
        notifications: false,
        exactAlarms: false,
      );
    }

    final notificationsGranted =
        await android.requestNotificationsPermission() ?? true;

    var exactGranted = await android.canScheduleExactNotifications() ?? false;
    if (!exactGranted) {
      await android.requestExactAlarmsPermission();
      exactGranted = await android.canScheduleExactNotifications() ?? false;
    }

    // Full-screen access is a separate special access on Android 14+.
    // If denied, Android still displays a normal high-priority notification.
    await android.requestFullScreenIntentPermission();

    return ReminderPermissionResult(
      notifications: notificationsGranted,
      exactAlarms: exactGranted,
    );
  }

  Future<bool> canScheduleExactAlarms() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.canScheduleExactNotifications() ?? false;
  }

  Future<void> schedulePrayerReminders({
    required Future<List<PrayerScheduleEntry>?> Function(DateTime date)
    scheduleForDate,
    required Future<bool> Function(PrayerName prayer, DateTime date)
    isPrayerCompleted,
    required bool sound,
    required bool vibration,
    int daysAhead = 7,
  }) async {
    final now = DateTime.now();
    final exact = await canScheduleExactAlarms();
    final mode = exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    for (var day = 0; day < daysAhead; day++) {
      final date = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(Duration(days: day));
      for (final prayer in PrayerName.values) {
        await _plugin.cancel(_notificationId(date, prayer));
      }
      final entries = await scheduleForDate(date);
      if (entries == null) continue;
      for (final entry in entries) {
        if (await isPrayerCompleted(entry.prayer, date)) continue;
        if (!entry.start.isAfter(now.add(const Duration(seconds: 20)))) {
          continue;
        }
        final payload = '${entry.prayer.key}|${dateKey(date)}';
        await _plugin.zonedSchedule(
          _notificationId(date, entry.prayer),
          '${entry.prayer.label} prayer time',
          'It is time for ${entry.prayer.label}. Take a peaceful moment for Salah.',
          tz.TZDateTime.from(entry.start, tz.local),
          _details(
            sound: sound,
            vibration: vibration,
            prayer: entry.prayer,
            fullScreen: false,
          ),
          androidScheduleMode: mode,
          payload: payload,
        );
      }
    }
  }

  Future<void> scheduleSnooze({
    required PrayerName prayer,
    required DateTime prayerDate,
    required DateTime remindAt,
    required bool sound,
    required bool vibration,
  }) async {
    final exact = await canScheduleExactAlarms();
    await _plugin.zonedSchedule(
      _snoozeIdBase + PrayerName.values.indexOf(prayer),
      '${prayer.label} prayer reminder',
      'A gentle reminder to return to your Salah.',
      tz.TZDateTime.from(remindAt, tz.local),
      _details(
        sound: sound,
        vibration: vibration,
        prayer: prayer,
        fullScreen: false,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: '${prayer.key}|${dateKey(prayerDate)}',
    );
  }

  Future<void> showTestNotification({
    required bool sound,
    required bool vibration,
  }) async {
    await _plugin.show(
      999999,
      'Lailatur Qadr reminders are ready',
      'This is a test of your prayer reminder settings.',
      _details(
        sound: sound,
        vibration: vibration,
        prayer: PrayerName.fajr,
        fullScreen: false,
      ),
      payload: null,
    );
  }

  Future<void> scheduleTestNotification({
    required bool sound,
    required bool vibration,
  }) async {
    await _plugin.cancel(999998);

    final exact = await canScheduleExactAlarms();
    final scheduledAt = tz.TZDateTime.now(tz.local)
        .add(const Duration(minutes: 1));

    await _plugin.zonedSchedule(
      999998,
      'Scheduled notification test',
      'Android delivered this scheduled test.',
      scheduledAt,
      _details(
        sound: sound,
        vibration: vibration,
        prayer: PrayerName.fajr,
        fullScreen: false,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelPrayerReminder(DateTime date, PrayerName prayer) =>
      _plugin.cancel(_notificationId(date, prayer));

  Future<void> cancelSnooze(PrayerName prayer) =>
      _plugin.cancel(_snoozeIdBase + PrayerName.values.indexOf(prayer));

  Future<void> cancelAll() => _plugin.cancelAll();

  NotificationDetails _details({
    required bool sound,
    required bool vibration,
    required PrayerName prayer,
    bool fullScreen = true,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        '${_channelId}_${prayer.key}_${sound ? 'sound' : 'silent'}_${vibration ? 'vibrate' : 'still'}',
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        visibility: NotificationVisibility.public,
        fullScreenIntent: fullScreen,
        playSound: sound,
        sound: sound ? RawResourceAndroidNotificationSound(prayer.key) : null,
        enableVibration: vibration,
        vibrationPattern: vibration
            ? Int64List.fromList([0, 280, 180, 280])
            : null,
        autoCancel: true,
        ongoing: false,
        channelShowBadge: false,
      ),
    );
  }

  int _notificationId(DateTime date, PrayerName prayer) {
    final compact = date.year * 10000 + date.month * 100 + date.day;
    return compact * 10 + PrayerName.values.indexOf(prayer);
  }
}
