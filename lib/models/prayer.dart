import 'package:flutter/material.dart';

enum PrayerName { fajr, dhuhr, asr, maghrib, isha }

extension PrayerNameDetails on PrayerName {
  String get key => name;

  String get label => switch (this) {
    PrayerName.fajr => 'Fajr',
    PrayerName.dhuhr => 'Dhuhr',
    PrayerName.asr => 'Asr',
    PrayerName.maghrib => 'Maghrib',
    PrayerName.isha => 'Isha',
  };

  String get arabic => switch (this) {
    PrayerName.fajr => 'الفجر',
    PrayerName.dhuhr => 'الظهر',
    PrayerName.asr => 'العصر',
    PrayerName.maghrib => 'المغرب',
    PrayerName.isha => 'العشاء',
  };

  IconData get icon => switch (this) {
    PrayerName.fajr => Icons.wb_twilight_rounded,
    PrayerName.dhuhr => Icons.wb_sunny_outlined,
    PrayerName.asr => Icons.wb_sunny_rounded,
    PrayerName.maghrib => Icons.wb_twilight_outlined,
    PrayerName.isha => Icons.nights_stay_rounded,
  };

  static PrayerName fromKey(String key) => PrayerName.values.firstWhere(
    (prayer) => prayer.key == key,
    orElse: () => PrayerName.fajr,
  );
}

class PrayerScheduleEntry {
  const PrayerScheduleEntry({
    required this.prayer,
    required this.start,
    this.jamaat,
    this.sunrise,
  });

  final PrayerName prayer;
  final DateTime start;
  final DateTime? jamaat;
  final DateTime? sunrise;
}

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

DateTime atMinutes(DateTime date, int minutes) =>
    DateTime(date.year, date.month, date.day, minutes ~/ 60, minutes % 60);

int minutesOfDay(DateTime date) => date.hour * 60 + date.minute;

String formatPrayerTime(DateTime? value) {
  if (value == null) return 'Not set';
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${value.hour < 12 ? 'AM' : 'PM'}';
}
