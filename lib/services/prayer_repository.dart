import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sqflite/sqflite.dart';

import '../models/prayer.dart';
import '../models/reflection.dart';
import 'prayer_calculation_service.dart';
import 'prayer_database.dart';
import 'prayer_rules.dart';

class PrayerRepository {
  PrayerRepository._();
  static final PrayerRepository instance = PrayerRepository._();

  final PrayerDatabase _database = PrayerDatabase.instance;
  final PrayerCalculationService _calculator = const PrayerCalculationService();

  Future<void> initialize() => _database.initialize();

  Future<void> _setSetting(String key, String value) async {
    await _database.db.insert('settings', {
      'setting_key': key,
      'setting_value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> _getSetting(String key) async {
    final rows = await _database.db.query(
      'settings',
      columns: ['setting_value'],
      where: 'setting_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['setting_value'] as String?;
  }

  Future<bool> get remindersEnabled async =>
      (await _getSetting('reminders_enabled')) == 'true';

  Future<bool> get soundEnabled async =>
      (await _getSetting('reminder_sound')) != 'false';

  Future<bool> get vibrationEnabled async =>
      (await _getSetting('reminder_vibration')) != 'false';

  Future<bool> get prayerFocusEnabled async =>
      (await _getSetting('prayer_focus_enabled')) == 'true';

  Future<void> savePrayerFocusEnabled(bool enabled) =>
      _setSetting('prayer_focus_enabled', enabled.toString());

  Future<void> saveReminderPreferences({
    required bool enabled,
    required bool sound,
    required bool vibration,
  }) async {
    await _setSetting('reminders_enabled', enabled.toString());
    await _setSetting('reminder_sound', sound.toString());
    await _setSetting('reminder_vibration', vibration.toString());
  }

  Future<Map<String, String>> get calculationPreferences async => {
    'method': (await _getSetting('calculation_method')) ?? 'karachi',
    'madhab': (await _getSetting('madhab')) ?? 'hanafi',
  };

  Future<bool> get isConfigured async =>
      (await _getSetting('schedule_mode')) != null;

  Future<bool> get usesManualTimings async =>
      (await _getSetting('schedule_mode')) == 'manual';

  Future<Position> requestCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw LocationServiceDisabledException();
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const _LocationDeniedException('Location permission was denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const _LocationDeniedException(
        'Location permission is blocked. Enable it in Android app settings.',
      );
    }

    // A one-time foreground location fix is enough. Lailatur Qadr does not
    // track location in the background or transmit these coordinates.
    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  Future<void> configureAutomatic({
    required double latitude,
    required double longitude,
    required String method,
    required String madhab,
  }) async {
    await _setSetting('schedule_mode', 'automatic');
    await _setSetting('latitude', latitude.toString());
    await _setSetting('longitude', longitude.toString());
    await _setSetting('calculation_method', method);
    await _setSetting('madhab', madhab);
  }

  Future<void> configureManual({
    required Map<PrayerName, TimeOfDay> starts,
    required Map<PrayerName, TimeOfDay?> jamaat,
    required TimeOfDay sunrise,
  }) async {
    for (final prayer in PrayerName.values) {
      if (starts[prayer] == null) {
        throw ArgumentError('A start time is required for ${prayer.label}.');
      }
    }

    final fajr = starts[PrayerName.fajr]!;
    final dhuhr = starts[PrayerName.dhuhr]!;
    final fajrMinutes = fajr.hour * 60 + fajr.minute;
    final sunriseMinutes = sunrise.hour * 60 + sunrise.minute;
    final dhuhrMinutes = dhuhr.hour * 60 + dhuhr.minute;

    if (fajrMinutes >= sunriseMinutes || sunriseMinutes >= dhuhrMinutes) {
      throw ArgumentError('Sunrise must fall between Fajr and Dhuhr.');
    }

    final batch = _database.db.batch();
    for (final prayer in PrayerName.values) {
      final start = starts[prayer]!;
      final jamaatTime = jamaat[prayer];
      batch.insert('prayer_times', {
        'prayer_key': prayer.key,
        'start_minutes': start.hour * 60 + start.minute,
        'jamaat_minutes': jamaatTime == null
            ? null
            : jamaatTime.hour * 60 + jamaatTime.minute,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    await _setSetting('manual_sunrise_minutes', sunriseMinutes.toString());
    await _setSetting('schedule_mode', 'manual');
  }

  Future<TimeOfDay?> loadManualSunriseTime() async {
    final minutes = int.tryParse(
      await _getSetting('manual_sunrise_minutes') ?? '',
    );
    if (minutes == null) return null;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  Future<void> saveJamaatTimes(Map<PrayerName, TimeOfDay?> jamaat) async {
    final batch = _database.db.batch();
    for (final prayer in PrayerName.values) {
      final existing = await _database.db.query(
        'prayer_times',
        columns: ['start_minutes'],
        where: 'prayer_key = ?',
        whereArgs: [prayer.key],
        limit: 1,
      );
      final start = existing.isEmpty
          ? null
          : existing.first['start_minutes'] as int?;
      final jamaatTime = jamaat[prayer];
      batch.insert('prayer_times', {
        'prayer_key': prayer.key,
        'start_minutes': start,
        'jamaat_minutes': jamaatTime == null
            ? null
            : jamaatTime.hour * 60 + jamaatTime.minute,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<Map<PrayerName, TimeOfDay?>> loadJamaatTimes() async {
    final rows = await _database.db.query('prayer_times');
    final result = <PrayerName, TimeOfDay?>{};
    for (final row in rows) {
      final minutes = row['jamaat_minutes'] as int?;
      result[PrayerNameDetails.fromKey(
        row['prayer_key'] as String,
      )] = minutes == null
          ? null
          : TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    }
    return result;
  }

  Future<Map<PrayerName, TimeOfDay>> loadManualStartTimes() async {
    final rows = await _database.db.query('prayer_times');
    final result = <PrayerName, TimeOfDay>{};
    for (final row in rows) {
      final minutes = row['start_minutes'] as int?;
      if (minutes == null) continue;
      result[PrayerNameDetails.fromKey(row['prayer_key'] as String)] =
          TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    }
    return result;
  }

  Future<List<PrayerScheduleEntry>?> scheduleFor(DateTime date) async {
    final mode = await _getSetting('schedule_mode');
    if (mode == null) return null;

    final jamaatRows = await _database.db.query('prayer_times');
    final jamaatMinutes = <String, int?>{
      for (final row in jamaatRows)
        row['prayer_key'] as String: row['jamaat_minutes'] as int?,
    };

    if (mode == 'manual') {
      final rows = await _database.db.query('prayer_times');
      final startMinutes = <String, int>{};
      for (final row in rows) {
        final minutes = row['start_minutes'] as int?;
        if (minutes != null) {
          startMinutes[row['prayer_key'] as String] = minutes;
        }
      }
      if (startMinutes.length != PrayerName.values.length) return null;
      final sunriseMinutes = int.tryParse(
        await _getSetting('manual_sunrise_minutes') ?? '',
      );
      if (sunriseMinutes == null) return null;
      return PrayerName.values
          .map((prayer) {
            final start = atMinutes(date, startMinutes[prayer.key]!);
            final jamaat = jamaatMinutes[prayer.key];
            return PrayerScheduleEntry(
              prayer: prayer,
              start: start,
              jamaat: jamaat == null ? null : atMinutes(date, jamaat),
              sunrise: prayer == PrayerName.fajr
                  ? atMinutes(date, sunriseMinutes)
                  : null,
            );
          })
          .toList(growable: false);
    }

    final latitude = double.tryParse(await _getSetting('latitude') ?? '');
    final longitude = double.tryParse(await _getSetting('longitude') ?? '');
    if (latitude == null || longitude == null) return null;
    final preferences = await calculationPreferences;
    final calculated = _calculator.calculate(
      date: date,
      latitude: latitude,
      longitude: longitude,
      method: preferences['method']!,
      madhab: preferences['madhab']!,
    );
    return calculated
        .map((entry) {
          final jamaat = jamaatMinutes[entry.prayer.key];
          return PrayerScheduleEntry(
            prayer: entry.prayer,
            start: entry.start,
            jamaat: jamaat == null ? null : atMinutes(date, jamaat),
            sunrise: entry.sunrise,
          );
        })
        .toList(growable: false);
  }

  Future<PrayerDisplayState?> displayPrayerState(DateTime now) async {
    final today = DateTime(now.year, now.month, now.day);
    final yesterdayDate = today.subtract(const Duration(days: 1));
    final tomorrowDate = today.add(const Duration(days: 1));

    final yesterday = await scheduleFor(yesterdayDate);
    final todaySchedule = await scheduleFor(today);
    final tomorrow = await scheduleFor(tomorrowDate);

    if (yesterday == null || todaySchedule == null || tomorrow == null) {
      return null;
    }

    final completedByDate = <String, Set<String>>{
      dateKey(yesterdayDate): await completedPrayerKeys(yesterdayDate),
      dateKey(today): await completedPrayerKeys(today),
      dateKey(tomorrowDate): await completedPrayerKeys(tomorrowDate),
    };

    return PrayerRules.resolveDisplayState(
      now: now,
      yesterday: yesterday,
      today: todaySchedule,
      tomorrow: tomorrow,
      completedByDate: completedByDate,
    );
  }

  Future<void> markCompleted(PrayerName prayer, DateTime date) async {
    await _database.db.insert('prayer_logs', {
      'local_date': dateKey(date),
      'prayer_key': prayer.key,
      'completed_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> unmarkCompleted(PrayerName prayer, DateTime date) async {
    await _database.db.delete(
      'prayer_logs',
      where: 'local_date = ? AND prayer_key = ?',
      whereArgs: [dateKey(date), prayer.key],
    );
  }

  Future<bool> isPrayerCompleted(PrayerName prayer, DateTime date) async {
    final rows = await _database.db.query(
      'prayer_logs',
      columns: ['prayer_key'],
      where: 'local_date = ? AND prayer_key = ?',
      whereArgs: [dateKey(date), prayer.key],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<Set<String>> completedPrayerKeys(DateTime date) async {
    final rows = await _database.db.query(
      'prayer_logs',
      columns: ['prayer_key'],
      where: 'local_date = ?',
      whereArgs: [dateKey(date)],
    );
    return rows.map((row) => row['prayer_key'] as String).toSet();
  }

  Future<int> currentStreak({DateTime? now}) async {
    final rows = await _database.db.query(
      'prayer_logs',
      columns: ['local_date', 'prayer_key'],
    );
    final grouped = <String, Set<String>>{};
    for (final row in rows) {
      grouped
          .putIfAbsent(row['local_date'] as String, () => <String>{})
          .add(row['prayer_key'] as String);
    }
    return PrayerRules.currentStreak(
      completedByDate: grouped,
      today: now ?? DateTime.now(),
    );
  }

  Future<int> longestStreak() async {
    final rows = await _database.db.query(
      'prayer_logs',
      columns: ['local_date', 'prayer_key'],
    );
    final grouped = <String, Set<String>>{};
    for (final row in rows) {
      grouped
          .putIfAbsent(row['local_date'] as String, () => <String>{})
          .add(row['prayer_key'] as String);
    }
    final completeDays =
        grouped.keys
            .where((key) => grouped[key]!.length == PrayerName.values.length)
            .toList()
          ..sort();
    if (completeDays.isEmpty) return 0;
    var best = 1;
    var run = 1;
    for (var i = 1; i < completeDays.length; i++) {
      final previous = DateTime.parse(completeDays[i - 1]);
      final current = DateTime.parse(completeDays[i]);
      if (current.difference(previous).inDays == 1) {
        run++;
        if (run > best) best = run;
      } else {
        run = 1;
      }
    }
    return best;
  }

  Future<DateTime?> nextPrayerStart(
    PrayerName current,
    DateTime prayerDate,
  ) async {
    final today = await scheduleFor(prayerDate);
    final tomorrow = await scheduleFor(prayerDate.add(const Duration(days: 1)));
    if (today == null || tomorrow == null) return null;
    return PrayerRules.nextPrayerStart(
      current: current,
      today: today,
      tomorrow: tomorrow,
    );
  }

  Future<IslamicReflection> nextReflection() async {
    final lastId = await _getSetting('last_reflection_id');
    final options = IslamicReflection.values
        .where((reflection) => reflection.id != lastId)
        .toList(growable: false);
    final picked = options[Random.secure().nextInt(options.length)];
    await _setSetting('last_reflection_id', picked.id);
    return picked;
  }
}

class _LocationDeniedException implements Exception {
  const _LocationDeniedException(this.message);
  final String message;
  @override
  String toString() => message;
}
