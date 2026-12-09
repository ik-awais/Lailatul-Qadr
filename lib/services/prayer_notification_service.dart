import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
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

  static const _channelId = 'lq_prayer_alerts_v4';
  static const _channelName = 'Prayer reminders';
  static const _channelDescription =
      'Gentle reminders when each daily prayer time begins.';
  static const _snoozeIdBase = 900000;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  void Function(String? payload)? _onNotificationTap;
  bool _initialized = false;

  static const MethodChannel _focusChannel = MethodChannel(
    'com.awais.lailaturqadr/prayer_focus',
  );

  static bool get supportsPrayerFocus =>
      defaultTargetPlatform == TargetPlatform.android;

  Future<bool> hasPrayerFocusAccess() async {
    if (!supportsPrayerFocus) return false;
    try {
      return await _focusChannel.invokeMethod<bool>('isDndAccessGranted') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> requestPrayerFocusAccess() async {
    if (supportsPrayerFocus) {
      await _focusChannel.invokeMethod<void>('requestDndAccess');
    }
  }

  Future<void> _scheduleFocusAlarm(int id, DateTime at) async {
    if (!supportsPrayerFocus) return;
    await _focusChannel.invokeMethod<void>('scheduleFocusAlarm', {
      'id': id,
      'atMillis': at.millisecondsSinceEpoch,
    });
  }

  Future<void> _scheduleFocusEnd(int id, DateTime at) async {
    if (!supportsPrayerFocus) return;
    await _focusChannel.invokeMethod<void>('scheduleFocusEnd', {
      'id': id,
      'atMillis': at.millisecondsSinceEpoch,
    });
  }

  Future<void> _cancelFocusAlarm(int id) async {
    if (!supportsPrayerFocus) return;
    await _focusChannel.invokeMethod<void>('cancelFocusAlarm', {'id': id});
  }

  Future<void> setSalahModeActive(bool active) async {
    if (!supportsPrayerFocus) return;
    await _focusChannel.invokeMethod<void>('setSalahModeActive', {
      'active': active,
    });
  }

  Future<void> deactivatePrayerFocus() async {
    if (!supportsPrayerFocus) return;
    await _focusChannel.invokeMethod<void>('deactivatePrayerFocus');
  }

  Future<void> cancelAllPrayerFocusAlarms() async {
    if (!supportsPrayerFocus) return;
    await _focusChannel.invokeMethod<void>('cancelAllFocusAlarms');
  }

  Future<void> initialize({
    required void Function(String? payload) onNotificationTap,
  }) async {
    _onNotificationTap = onNotificationTap;
    if (_initialized) return;

    tz_data.initializeTimeZones();
    final localZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localZone.identifier));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_prayer'),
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
    required bool prayerFocus,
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
        final startId = _notificationId(date, prayer);
        final jamaatId = _jamaatNotificationId(date, prayer);

        await _plugin.cancel(startId);
        await _plugin.cancel(jamaatId);
        await _cancelFocusAlarm(startId);
        await _cancelFocusAlarm(jamaatId);
      }

      final dayEntries = await scheduleForDate(date);
      if (dayEntries == null) continue;

      final entries = dayEntries.toList()
        ..sort((a, b) => a.start.compareTo(b.start));

      final tomorrowEntries = await scheduleForDate(
        date.add(const Duration(days: 1)),
      );
      final tomorrow = tomorrowEntries == null
          ? null
          : (tomorrowEntries.toList()
              ..sort((a, b) => a.start.compareTo(b.start)));

      for (var i = 0; i < entries.length; i++) {
        final entry = entries[i];

        if (await isPrayerCompleted(entry.prayer, date)) continue;

        DateTime? nextPrayerStart;
        if (i + 1 < entries.length) {
          nextPrayerStart = entries[i + 1].start;
        } else if (tomorrow != null && tomorrow.isNotEmpty) {
          nextPrayerStart = tomorrow.first.start;
        }

        // Fajr ends at sunrise; all other prayer windows end at
        // the following prayer's start.
        final prayerWindowEnd = entry.prayer == PrayerName.fajr
            ? entry.sunrise
            : nextPrayerStart;

        final jamaat = entry.jamaat;
        final validJamaat =
            jamaat != null &&
            prayerWindowEnd != null &&
            jamaat.isAfter(entry.start) &&
            jamaat.isBefore(prayerWindowEnd);

        final payloadDate = dateKey(date);

        // Stage 1: ordinary notification when the prayer time begins.
        if (entry.start.isAfter(now.add(const Duration(seconds: 20)))) {
          final body = validJamaat
              ? 'Salah time has started. Jamaat is at ${_formatTime(jamaat)}.'
              : 'It is time for ${entry.prayer.label}.';

          await _plugin.zonedSchedule(
            _notificationId(date, entry.prayer),
            '${entry.prayer.label} time has started',
            body,
            tz.TZDateTime.from(entry.start, tz.local),
            _details(
              sound: sound,
              vibration: vibration,
              prayer: entry.prayer,
              fullScreen: false,
            ),
            androidScheduleMode: mode,
            payload: 'start|${entry.prayer.key}|$payloadDate',
          );
        }

        // Stage 2: Jamaat alarm. Never invent a Jamaat time.
        if (validJamaat &&
            jamaat.isAfter(now.add(const Duration(seconds: 20)))) {
          final jamaatId = _jamaatNotificationId(date, entry.prayer);

          await _plugin.zonedSchedule(
            jamaatId,
            '${entry.prayer.label} Jamaat',
            "Hayya 'alas-Salah. Hayya 'alal-Falah. It is time for Jamaat.",
            tz.TZDateTime.from(jamaat, tz.local),
            _details(
              sound: false,
              vibration: true,
              prayer: entry.prayer,
              fullScreen: true,
              ongoing: true,
            ),
            androidScheduleMode: mode,
            payload: 'jamaat|${entry.prayer.key}|$payloadDate',
          );

          if (prayerFocus) {
            await _scheduleFocusAlarm(jamaatId, jamaat);
            await _scheduleFocusEnd(jamaatId, prayerWindowEnd);
          }
        }
      }
    }
  }

  Future<void> scheduleSnooze({
    required PrayerName prayer,
    required DateTime prayerDate,
    required DateTime remindAt,
    required DateTime nextPrayerStart,
    required bool sound,
    required bool vibration,
    required bool prayerFocus,
  }) async {
    final id = _snoozeIdBase + PrayerName.values.indexOf(prayer);
    final startId = _notificationId(prayerDate, prayer);
    final jamaatId = _jamaatNotificationId(prayerDate, prayer);

    await _plugin.cancel(startId);
    await _cancelFocusAlarm(startId);
    await _plugin.cancel(jamaatId);
    await _cancelFocusAlarm(jamaatId);
    await _plugin.cancel(id);
    await _cancelFocusAlarm(id);

    final exact = await canScheduleExactAlarms();
    await _plugin.zonedSchedule(
      id,
      '${prayer.label} prayer reminder',
      'Your snoozed Jamaat reminder is due.',
      tz.TZDateTime.from(remindAt, tz.local),
      _details(
        sound: false,
        vibration: true,
        prayer: prayer,
        fullScreen: true,
        ongoing: true,
      ),
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: 'jamaat|${prayer.key}|${dateKey(prayerDate)}',
    );

    if (prayerFocus) {
      await _scheduleFocusAlarm(id, remindAt);
      await _scheduleFocusEnd(id, nextPrayerStart);
    }

    // Release DND while snoozed. The native alarm reactivates it at remindAt.
    await deactivatePrayerFocus();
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

  Future<void> cancelPrayerReminder(DateTime date, PrayerName prayer) async {
    final startId = _notificationId(date, prayer);
    final jamaatId = _jamaatNotificationId(date, prayer);
    await _plugin.cancel(startId);
    await _plugin.cancel(jamaatId);
    await _cancelFocusAlarm(startId);
    await _cancelFocusAlarm(jamaatId);
  }

  Future<void> cancelSnooze(PrayerName prayer) async {
    final id = _snoozeIdBase + PrayerName.values.indexOf(prayer);
    await _plugin.cancel(id);
    await _cancelFocusAlarm(id);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
    await cancelAllPrayerFocusAlarms();
  }

  NotificationDetails _details({
    required bool sound,
    required bool vibration,
    required PrayerName prayer,
    bool fullScreen = true,
    bool ongoing = false,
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
        autoCancel: !ongoing,
        ongoing: ongoing,
        channelShowBadge: false,
      ),
    );
  }

  int _notificationId(DateTime date, PrayerName prayer) {
    final compact = date.year * 10000 + date.month * 100 + date.day;
    return compact * 10 + PrayerName.values.indexOf(prayer);
  }

  int _jamaatNotificationId(DateTime date, PrayerName prayer) =>
      _notificationId(date, prayer) + 1000000000;

  String _formatTime(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
