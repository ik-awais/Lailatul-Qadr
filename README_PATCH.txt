LAILATUR QADR — OFFLINE PRAYER ENGINE PATCH (MILESTONE 1)

Included:
- SQLite persistence for daily prayer completion and streak history.
- Local prayer-time calculation using Adhan's Karachi preset by default, with Hanafi/Shafi Asr selection.
- One-time foreground location permission; coordinates are stored locally and never transmitted by this code.
- Manual daily prayer start times and optional mosque Jamaat times.
- Local prayer notifications scheduled for the next seven days, with notification, exact-alarm, sound, vibration and full-screen-intent permissions requested from the user.
- Full-screen prayer alert route, self-confirmed completion, random Quran/Hadith reflections, and snooze capped at five or ten minutes only when it leaves a one-minute buffer before the next prayer.
- Original generated Lailatur Qadr logo asset, including Android launcher icon generation configuration.

Before applying:
- Back up your current project or commit it to Git.
- The Android manifest and Gradle requirements must be merged into your existing files; see android-notes/.
- The project targets Android first. Community and AI tabs intentionally remain placeholders in this milestone.

Important:
- This is the first implementation milestone, not a claim that alarms are production-proof. Test reboot rescheduling, battery restrictions, lock-screen behaviour, exact-alarm access and Redmi/MIUI background management on the actual phone.
- The full-screen alarm is a best-effort Android experience and depends on OS access and policy. When denied, Android shows a regular notification.
- Notification sound uses the user's system notification sound for now. A dedicated original soothing tone can be added after device behaviour is verified.
- Prayer logs are self-reported, not independently verified.
