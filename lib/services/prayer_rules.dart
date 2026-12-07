import '../models/prayer.dart';

class PrayerDisplayState {
  const PrayerDisplayState({
    required this.entry,
    required this.prayerDate,
    required this.isCurrent,
    required this.countdownTarget,
  });

  final PrayerScheduleEntry entry;
  final DateTime prayerDate;
  final bool isCurrent;
  final DateTime countdownTarget;
}

abstract final class PrayerRules {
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

  static int? safeSnoozeMinutes({
    required DateTime now,
    required DateTime nextPrayer,
  }) {
    final remaining = nextPrayer.difference(now);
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

  static PrayerDisplayState? resolveDisplayState({
    required DateTime now,
    required List<PrayerScheduleEntry> yesterday,
    required List<PrayerScheduleEntry> today,
    required List<PrayerScheduleEntry> tomorrow,
    required Map<String, Set<String>> completedByDate,
  }) {
    final entries = [...yesterday, ...today, ...tomorrow]
      ..sort((a, b) => a.start.compareTo(b.start));

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final nextStart = i + 1 < entries.length ? entries[i + 1].start : null;

      final end = entry.prayer == PrayerName.fajr
          ? entry.sunrise ?? nextStart
          : nextStart;

      if (end == null) continue;

      final completed =
          completedByDate[dateKey(entry.start)]?.contains(entry.prayer.key) ??
          false;

      if (!completed && !now.isBefore(entry.start) && now.isBefore(end)) {
        return PrayerDisplayState(
          entry: entry,
          prayerDate: entry.start,
          isCurrent: true,
          countdownTarget: end,
        );
      }
    }

    for (final entry in entries) {
      if (!entry.start.isAfter(now)) continue;

      final completed =
          completedByDate[dateKey(entry.start)]?.contains(entry.prayer.key) ??
          false;

      if (!completed) {
        return PrayerDisplayState(
          entry: entry,
          prayerDate: entry.start,
          isCurrent: false,
          countdownTarget: entry.start,
        );
      }
    }

    return null;
  }
}
