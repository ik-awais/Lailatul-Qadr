import 'package:flutter/widgets.dart';

import 'app.dart';
import 'navigation.dart';
import 'services/prayer_notification_service.dart';
import 'services/prayer_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PrayerRepository.instance.initialize();
  await PrayerNotificationService.instance.initialize(
    onNotificationTap: (payload) {
      if (payload != null) {
        openPrayerAlert(payload);
      }
    },
  );

  final launchDetails = await PrayerNotificationService.instance
      .getLaunchDetails();
  runApp(LailaturQadrApp(initialNotificationPayload: launchDetails));
}
