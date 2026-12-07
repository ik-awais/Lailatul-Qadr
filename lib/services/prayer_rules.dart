import '../models/prayer.dart';

abstract final class PrayerRules {
  /// Counts consecutive complete days. If today is still in progress,
  /// yesterday's completed streak remains active until today's day ends.
  static int currentStreak({
    required Map<String, Set<String>> completedByDate,
    required DateTime today,
  }) {
    final todayKey = dateKey(today);
    final todayCount = completedByDate[todayKey]?.length ?? 0;
    var cursor = DateTime(today.year, today.month, today.day);
    if (todayCount < PrayerName.values.length) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    while (true) {
      final count = completedByDate[dateKey(cursor)]?.length ?? 0;
      if (count < PrayerName.values.length) break;
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Chooses a 10-minute snooze, or a 5-minute snooze when that is the
  /// longest safe option. A reminder is never scheduled at/after the next
  /// prayer's start. Returns null when neither duration fits.
  static int? safeSnoozeMinutes({
    required DateTime now,
    required DateTime nextPrayer,
  }) {
    final remaining = nextPrayer.difference(now);
    // Keep a one-minute buffer before the next prayer begins.
    if (remaining > const Duration(minutes: 11)) return 10;
    if (remaining > const Duration(minutes: 6)) return 5;
    return null;
  }

  static DateTime nextPrayerStart({
    required PrayerName current,
    required List<PrayerScheduleEntry> today,
    required List<PrayerScheduleEntry> tomorrow,
  }) {
    final index = PrayerName.values.indexOf(current);
    if (index < PrayerName.values.length - 1) {
      return today[index + 1].start;
    }
    return tomorrow.first.start;
  }
}
