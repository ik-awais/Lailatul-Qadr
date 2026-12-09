import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../models/prayer.dart';
import '../models/reflection.dart';
import '../services/prayer_notification_service.dart';
import '../services/prayer_repository.dart';
import '../services/prayer_rules.dart';

class PrayerAlertScreen extends StatefulWidget {
  const PrayerAlertScreen({
    super.key,
    required this.prayer,
    required this.prayerDate,
  });

  final PrayerName prayer;
  final DateTime prayerDate;

  @override
  State<PrayerAlertScreen> createState() => _PrayerAlertScreenState();
}

class _PrayerAlertScreenState extends State<PrayerAlertScreen> {
  final _repository = PrayerRepository.instance;
  bool _loading = true;
  bool _allowPop = false;
  bool _decisionOpen = false;
  int? _snoozeMinutes;
  DateTime? _nextPrayer;

  @override
  void initState() {
    super.initState();
    PrayerNotificationService.instance.setSalahModeActive(true);
    _loadSnoozeAvailability();
  }

  @override
  void dispose() {
    PrayerNotificationService.instance.setSalahModeActive(false);
    super.dispose();
  }

  Future<void> _loadSnoozeAvailability() async {
    final next = await _repository.nextPrayerStart(
      widget.prayer,
      widget.prayerDate,
    );
    final minutes = next == null
        ? null
        : PrayerRules.safeSnoozeMinutes(now: DateTime.now(), nextPrayer: next);
    if (!mounted) return;
    setState(() {
      _nextPrayer = next;
      _snoozeMinutes = minutes;
      _loading = false;
    });
  }

  Future<void> _dismissAndAsk() async {
    if (_decisionOpen || _allowPop || !mounted) return;
    _decisionOpen = true;

    final offered = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text('Did you offer ${widget.prayer.label}?'),
        content: const Text('Choose the answer that reflects what happened.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('I have not offered it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('I have offered it'),
          ),
        ],
      ),
    );

    _decisionOpen = false;
    if (offered != null) await _handlePrayerOutcome(offered);
  }

  Future<void> _handlePrayerOutcome(bool offered) async {
    final notifications = PrayerNotificationService.instance;

    await notifications.cancelPrayerReminder(widget.prayerDate, widget.prayer);
    await notifications.cancelSnooze(widget.prayer);
    await notifications.deactivatePrayerFocus();

    if (offered) {
      await _repository.markCompleted(widget.prayer, widget.prayerDate);

      if (await _repository.remindersEnabled) {
        await notifications.schedulePrayerReminders(
          scheduleForDate: _repository.scheduleFor,
          isPrayerCompleted: _repository.isPrayerCompleted,
          sound: await _repository.soundEnabled,
          vibration: await _repository.vibrationEnabled,
          prayerFocus: await _repository.prayerFocusEnabled,
        );
      }
    }

    final reflection = offered
        ? IslamicReflection.prayerOffered
        : IslamicReflection.prayerNotOffered;

    if (!mounted) return;
    await _showReflection(
      reflection,
      title: offered ? 'Alhamdulillah' : 'A reminder to return to Salah',
      subtitle: offered ? '${widget.prayer.label} marked as completed.' : 'Your prayer has not been marked as completed. There is still an opportunity to return to Allah.',
    );
    if (mounted) {
      setState(() => _allowPop = true);
      Navigator.of(context).pop();
    }
  }

  Future<void> _snooze() async {
    final minutes = _snoozeMinutes;
    final nextPrayer = _nextPrayer;
    if (minutes == null || nextPrayer == null) return;

    final now = DateTime.now();
    final safeMinutes = PrayerRules.safeSnoozeMinutes(
      now: now,
      nextPrayer: nextPrayer,
    );
    if (safeMinutes == null) {
      await _loadSnoozeAvailability();
      return;
    }
    final remindAt = now.add(Duration(minutes: safeMinutes));
    if (!remindAt.add(const Duration(minutes: 1)).isBefore(nextPrayer)) {
      await _loadSnoozeAvailability();
      return;
    }

    await PrayerNotificationService.instance.scheduleSnooze(
      prayer: widget.prayer,
      prayerDate: widget.prayerDate,
      remindAt: remindAt,
      nextPrayerStart: nextPrayer,
      sound: await _repository.soundEnabled,
      vibration: await _repository.vibrationEnabled,
      prayerFocus: await _repository.prayerFocusEnabled,
    );
    final reflection = await _repository.nextReflection();
    if (!mounted) return;
    await _showReflection(
      reflection,
      title: 'Reminder set',
      subtitle: 'We will gently remind you again in $safeMinutes minutes.',
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _showReflection(
    IslamicReflection reflection, {
    required String title,
    required String subtitle,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.raised,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(23, 5, 23, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
            const SizedBox(height: 21),
            Text(
              reflection.kind,
              style: const TextStyle(
                color: AppColors.purpleLight,
                letterSpacing: 1.3,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              '“${reflection.text}”',
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 17,
                height: 1.55,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 13),
            Text(
              reflection.reference,
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _dismissAndAsk();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(25, 22, 25, 30),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.nights_stay_rounded,
                      color: AppColors.gold,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'LAILATUR QADR',
                      style: TextStyle(
                        color: AppColors.muted,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _dismissAndAsk,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.muted,
                      ),
                      tooltip: 'Close reminder',
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.purple.withValues(alpha: 0.12),
                    border: Border.all(
                      color: AppColors.purple.withValues(alpha: 0.35),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.purple.withValues(alpha: 0.16),
                        blurRadius: 32,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.prayer.icon,
                    color: AppColors.purpleLight,
                    size: 43,
                  ),
                ),
                const SizedBox(height: 31),
                const Text(
                  'A MOMENT FOR SALAH',
                  style: TextStyle(
                    color: AppColors.purpleLight,
                    fontSize: 10,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.prayer.label,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.prayer.arabic,
                  style: const TextStyle(color: AppColors.gold, fontSize: 22),
                ),
                const SizedBox(height: 14),
                Text(
                  'It is time for ${widget.prayer.label}. Take a peaceful moment to reconnect.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _dismissAndAsk,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.mint,
                      foregroundColor: AppColors.background,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    icon: const Icon(Icons.close_rounded),
                    label: const Text(
                      'Dismiss reminder',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _loading || _snoozeMinutes == null
                        ? null
                        : _snooze,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.purpleLight,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    icon: const Icon(Icons.snooze_rounded),
                    label: Text(
                      _loading
                          ? 'Checking prayer window…'
                          : _snoozeMinutes == null
                          ? 'No snooze before the next prayer'
                          : 'Remind me in $_snoozeMinutes minutes',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                const Text(
                  'Snoozing is only available when the next prayer time will not be crossed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 9,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
