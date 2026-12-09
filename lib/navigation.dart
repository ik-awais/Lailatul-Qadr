import 'package:flutter/material.dart';

import 'models/prayer.dart';
import 'screens/prayer_alert_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void openPrayerAlert(String payload) {
  final parts = payload.split('|');

  String prayerKey;
  String dateText;

  if (parts.length == 3 && parts[0] == 'jamaat') {
    prayerKey = parts[1];
    dateText = parts[2];
  } else if (parts.length == 2) {
    // Backward compatibility with older scheduled notifications.
    prayerKey = parts[0];
    dateText = parts[1];
  } else {
    // Ordinary Salah-start notifications do not open the alarm screen.
    return;
  }

  final date = DateTime.tryParse(dateText);
  if (date == null) return;

  WidgetsBinding.instance.addPostFrameCallback((_) {
    appNavigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => PrayerAlertScreen(
          prayer: PrayerNameDetails.fromKey(prayerKey),
          prayerDate: date,
        ),
      ),
    );
  });
}
