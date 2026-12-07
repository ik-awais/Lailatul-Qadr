import 'package:flutter_test/flutter_test.dart';

import '../lib/models/prayer.dart';
import '../lib/services/prayer_rules.dart';

void main() {
  final yesterday = DateTime(2026, 12, 6);
  final today = DateTime(2026, 12, 7);
  final tomorrow = DateTime(2026, 12, 8);

  List<PrayerScheduleEntry> schedule(DateTime date) => [
    PrayerScheduleEntry(
      prayer: PrayerName.fajr,
      start: DateTime(date.year, date.month, date.day, 5),
      sunrise: DateTime(date.year, date.month, date.day, 6),
    ),
    for (final item in [
      (PrayerName.dhuhr, 12),
      (PrayerName.asr, 15),
      (PrayerName.maghrib, 18),
      (PrayerName.isha, 20),
    ])
      PrayerScheduleEntry(
        prayer: item.$1,
        start: DateTime(date.year, date.month, date.day, item.$2),
      ),
  ];

  PrayerDisplayState? resolve(
    DateTime now, {
    Map<String, Set<String>> completed = const {},
  }) => PrayerRules.resolveDisplayState(
    now: now,
    yesterday: schedule(yesterday),
    today: schedule(today),
    tomorrow: schedule(tomorrow),
    completedByDate: completed,
  );

  group('resolveDisplayState', () {
    test('Fajr remains current until sunrise', () {
      final state = resolve(DateTime(2026, 12, 7, 5, 30));
      expect(state?.entry.prayer, PrayerName.fajr);
      expect(state?.isCurrent, isTrue);
      expect(state?.countdownTarget, DateTime(2026, 12, 7, 6));
    });

    test('Dhuhr is upcoming after sunrise', () {
      final state = resolve(DateTime(2026, 12, 7, 6, 1));
      expect(state?.entry.prayer, PrayerName.dhuhr);
      expect(state?.isCurrent, isFalse);
    });

    test('completed Dhuhr advances to upcoming Asr', () {
      final state = resolve(
        DateTime(2026, 12, 7, 13),
        completed: {
          dateKey(today): {'dhuhr'},
        },
      );
      expect(state?.entry.prayer, PrayerName.asr);
      expect(state?.isCurrent, isFalse);
    });

    test('yesterday Isha remains current after midnight', () {
      final state = resolve(DateTime(2026, 12, 7, 0, 30));
      expect(state?.entry.prayer, PrayerName.isha);
      expect(state?.prayerDate, DateTime(2026, 12, 6, 20));
      expect(state?.isCurrent, isTrue);
      expect(state?.countdownTarget, DateTime(2026, 12, 7, 5));
    });

    test('Fajr ends exactly at sunrise', () {
      final state = resolve(DateTime(2026, 12, 7, 6));
      expect(state?.entry.prayer, PrayerName.dhuhr);
      expect(state?.isCurrent, isFalse);
    });

    test('returns null when all supplied prayers are completed', () {
      final Map<String, Set<String>> completed = {
        for (final date in [yesterday, today, tomorrow])
          dateKey(date): PrayerName.values.map((p) => p.key).toSet(),
      };
      expect(resolve(DateTime(2026, 12, 7, 13), completed: completed), isNull);
    });
  });
}
