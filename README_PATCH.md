# Lailatur Qadr — Milestone 1 patch

This patch replaces the starter dashboard with an offline-first prayer tracker and schedule setup.

## Included

- SQLite-backed prayer completion history and current/longest streaks.
- Local prayer-time calculation (no prayer-time API call), starting with the Karachi calculation method and Hanafi Asr.
- One-time foreground location access when the user explicitly taps “Calculate for my location”. Coordinates stay in the local database.
- Manual daily prayer start times and optional individual mosque Jamaat times.
- Optional local prayer notifications, scheduled seven days ahead, with user-controlled sound/vibration.
- Full-screen prayer alert route with self-confirmed completion, randomized Quran/Hadith reflection and five/ten-minute snooze logic that maintains a one-minute buffer before the next prayer.
- Custom logo asset plus Android launcher icon generation config.

## Apply the Flutter files

Back up or commit the project first. From the project root, extract this ZIP over the project. It contains `lib/`, `assets/`, `test/`, and `pubspec.yaml`.

Then run:

```bash
flutter pub get
dart run flutter_launcher_icons
dart format lib test
flutter analyze
flutter test
```

## Android native configuration still needs to be merged

Do not replace your Gradle or manifest files wholesale. See:

- `android-notes/ANDROID_MANIFEST_ADDITIONS.xml`
- `android-notes/GRADLE_CONFIGURATION.md`

The permission/receiver/lock-screen attributes must be merged into the existing `android/app/src/main/AndroidManifest.xml`. The desugaring settings must be merged into the existing `android/app/build.gradle.kts`. Share those two files (and `android/settings.gradle.kts`) before applying the native changes so they can be matched to your generated Flutter project.

## Important limitations in this milestone

- Community and AI tabs remain placeholders; core prayer use does not require sign-in.
- The reminder currently uses the device's notification sound and a short vibration pattern. A custom soothing sound will be introduced after testing the notification channel behavior on the Redmi device.
- Full-screen alarm behaviour depends on Android's full-screen-intent access, exact-alarm access, notification permission, lock-screen settings and Xiaomi/MIUI background restrictions. When Android refuses full-screen display, it falls back to a regular notification.
- Exact alarm permission is requested only after the user enables prayer reminders. It is not automatically granted on all Android versions.
- Location is requested once while the app is in use; there is no background location tracking and this code does not send coordinates to a server.
- Prayer completion is self-reported by the user; the app cannot verify that Salah was actually performed.
- Snooze is available for 10 minutes or 5 minutes only when that duration leaves at least a one-minute margin before the next prayer. Otherwise it is disabled.
