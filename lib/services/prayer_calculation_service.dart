import 'package:adhan_dart/adhan_dart.dart' as adhan;

import '../models/prayer.dart';

class PrayerCalculationService {
  const PrayerCalculationService();

  List<PrayerScheduleEntry> calculate({
    required DateTime date,
    required double latitude,
    required double longitude,
    required String method,
    required String madhab,
  }) {
    final parameters = switch (method) {
      'muslim_world_league' =>
        adhan.CalculationMethodParameters.muslimWorldLeague(),
      'egyptian' => adhan.CalculationMethodParameters.egyptian(),
      _ => adhan.CalculationMethodParameters.karachi(),
    };

    parameters.madhab = madhab == 'shafi'
        ? adhan.Madhab.shafi
        : adhan.Madhab.hanafi;

    final times = adhan.PrayerTimes(
      coordinates: adhan.Coordinates(latitude, longitude),
      date: DateTime(date.year, date.month, date.day),
      calculationParameters: parameters,
      precision: false,
    );

    DateTime local(DateTime time) => time.toLocal();

    return [
      PrayerScheduleEntry(
        prayer: PrayerName.fajr,
        start: local(times.fajr),
        sunrise: local(times.sunrise),
      ),
      PrayerScheduleEntry(prayer: PrayerName.dhuhr, start: local(times.dhuhr)),
      PrayerScheduleEntry(prayer: PrayerName.asr, start: local(times.asr)),
      PrayerScheduleEntry(
        prayer: PrayerName.maghrib,
        start: local(times.maghrib),
      ),
      PrayerScheduleEntry(prayer: PrayerName.isha, start: local(times.isha)),
    ];
  }
}
