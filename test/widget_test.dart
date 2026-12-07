import 'package:flutter_test/flutter_test.dart';
import 'package:lailaturqadr/models/prayer.dart';
import 'package:lailaturqadr/services/prayer_rules.dart';

void main() {
  group('PrayerRules.currentStreak', () {
    test('counts consecutive complete days before an unfinished today', () {
      final today = DateTime(2026, 12, 7);
      final logs = <String, Set<String>>{
        '2026-12-06': {for (final prayer in PrayerName.values) prayer.key},
        '2026-12-05': {for (final prayer in PrayerName.values) prayer.key},
        '2026-12-04': {for (final prayer in PrayerName.values) prayer.key},
        '2026-12-03': {'fajr', 'dhuhr'},
      };

      expect(PrayerRules.currentStreak(completedByDate: logs, today: today), 3);
    });

    test('counts today when all five prayers are complete', () {
      final today = DateTime(2026, 12, 7);
      final logs = <String, Set<String>>{
        '2026-12-07': {for (final prayer in PrayerName.values) prayer.key},
        '2026-12-06': {for (final prayer in PrayerName.values) prayer.key},
      };

      expect(PrayerRules.currentStreak(completedByDate: logs, today: today), 2);
    });

    test('returns zero when neither today nor yesterday is complete', () {
      final today = DateTime(2026, 12, 7);
      final logs = <String, Set<String>>{
        '2026-12-07': {'fajr'},
      };

      expect(PrayerRules.currentStreak(completedByDate: logs, today: today), 0);
    });
  });

  group('PrayerRules.safeSnoozeMinutes', () {
    final now = DateTime(2026, 12, 7, 16, 0);

    test('allows ten minutes only when there is a one-minute buffer', () {
      expect(
        PrayerRules.safeSnoozeMinutes(
          now: now,
          nextPrayer: now.add(const Duration(minutes: 12)),
        ),
        10,
      );
    });

    test('falls back to five minutes when ten would be too close', () {
      expect(
        PrayerRules.safeSnoozeMinutes(
          now: now,
          nextPrayer: now.add(const Duration(minutes: 8)),
        ),
        5,
      );
    });

    test('blocks snooze when the next prayer is too close', () {
      expect(
        PrayerRules.safeSnoozeMinutes(
          now: now,
          nextPrayer: now.add(const Duration(minutes: 5)),
        ),
        isNull,
      );
    });
  });
}
