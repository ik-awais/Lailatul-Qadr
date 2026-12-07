import 'package:flutter/material.dart';

import 'models/prayer.dart';
import 'screens/prayer_alert_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void openPrayerAlert(String payload) {
  final parts = payload.split('|');
  if (parts.length < 2) return;
  final prayerKey = parts[0];
  final date = DateTime.tryParse(parts[1]);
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
