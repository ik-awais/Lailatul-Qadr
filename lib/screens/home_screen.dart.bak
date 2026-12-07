import 'dart:async';

import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../models/prayer.dart';
import '../services/prayer_notification_service.dart';
import '../services/prayer_repository.dart';
import '../widgets/prayer_tile.dart';
import 'prayer_settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onChanged});
  final VoidCallback onChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repository = PrayerRepository.instance;
  Timer? _clock;
  bool _loading = true;
  List<PrayerScheduleEntry>? _schedule;
  Set<String> _completed = <String>{};
  int _streak = 0;
  int _longestStreak = 0;
  DateTime? _nextPrayerTime;
  PrayerName? _nextPrayer;
  bool _remindersEnabled = false;

  @override
  void initState() {
    super.initState();
    _load();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final schedule = await _repository.scheduleFor(today);
    final completed = await _repository.completedPrayerKeys(today);
    final streak = await _repository.currentStreak(now: now);
    final longest = await _repository.longestStreak();
    final reminders = await _repository.remindersEnabled;

    DateTime? nextTime;
    PrayerName? nextPrayer;
    if (schedule != null) {
      for (final entry in schedule) {
        if (entry.start.isAfter(now)) {
          nextTime = entry.start;
          nextPrayer = entry.prayer;
          break;
        }
      }
      if (nextTime == null) {
        final tomorrow = await _repository.scheduleFor(
          today.add(const Duration(days: 1)),
        );
        if (tomorrow != null && tomorrow.isNotEmpty) {
          nextTime = tomorrow.first.start;
          nextPrayer = tomorrow.first.prayer;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _schedule = schedule;
      _completed = completed;
      _streak = streak;
      _longestStreak = longest;
      _nextPrayerTime = nextTime;
      _nextPrayer = nextPrayer;
      _remindersEnabled = reminders;
      _loading = false;
    });
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PrayerSettingsScreen()),
    );
    await _load();
    widget.onChanged();
  }

  Future<void> _markPrayer(PrayerName prayer) async {
    final today = DateTime.now();
    final completed = _completed.contains(prayer.key);
    if (completed) {
      await _repository.unmarkCompleted(prayer, today);
    } else {
      await _repository.markCompleted(prayer, today);
      await PrayerNotificationService.instance.cancelSnooze(prayer);
    }
    if (await _repository.remindersEnabled) {
      await PrayerNotificationService.instance.schedulePrayerReminders(
        scheduleForDate: _repository.scheduleFor,
        isPrayerCompleted: _repository.isPrayerCompleted,
        sound: await _repository.soundEnabled,
        vibration: await _repository.vibrationEnabled,
      );
    }
    await _load();
  }

  String _dateLabel() {
    const weekdays = [
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
      'SUNDAY',
    ];
    const months = [
      'JANUARY',
      'FEBRUARY',
      'MARCH',
      'APRIL',
      'MAY',
      'JUNE',
      'JULY',
      'AUGUST',
      'SEPTEMBER',
      'OCTOBER',
      'NOVEMBER',
      'DECEMBER',
    ];
    final now = DateTime.now();
    return '${weekdays[now.weekday - 1]}  ·  ${now.day} ${months[now.month - 1]}';
  }

  String _countdown() {
    final next = _nextPrayerTime;
    if (next == null) return '--:--:--';
    var seconds = next.difference(DateTime.now()).inSeconds;
    if (seconds < 0) seconds = 0;
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final remainingSeconds = (seconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$remainingSeconds';
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _completed.length;
    final progress = completedCount / PrayerName.values.length;

    return SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _TopBar(onSettings: _openSettings),
                        const SizedBox(height: 28),
                        Text(
                          _dateLabel(),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 9),
                        const Text(
                          'Assalamu Alaikum,',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.7,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Make today a little more intentional.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),
                        if (_schedule == null)
                          _SetupCard(onTap: _openSettings)
                        else
                          _NextPrayerCard(
                            prayer: _nextPrayer,
                            time: _nextPrayerTime,
                            countdown: _countdown(),
                          ),
                        const SizedBox(height: 26),
                        _SectionHeading(
                          title: "TODAY'S PRAYERS",
                          trailing: '$completedCount / 5 completed',
                        ),
                        const SizedBox(height: 12),
                        if (_schedule == null)
                          const _ScheduleEmptyState()
                        else
                          ..._schedule!.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: PrayerTile(
                                entry: entry,
                                isComplete: _completed.contains(
                                  entry.prayer.key,
                                ),
                                onTap: () => _markPrayer(entry.prayer),
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        _StreakCard(
                          completed: completedCount,
                          currentStreak: _streak,
                          longestStreak: _longestStreak,
                          progress: progress,
                        ),
                        const SizedBox(height: 17),
                        _ReminderStatus(
                          enabled: _remindersEnabled,
                          onTap: _openSettings,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Your daily worship stays on this device. No account is required.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                            height: 1.4,
                          ),
                        ),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onSettings});
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Image.asset(
            'assets/brand/lailatur_qadr_logo.png',
            width: 45,
            height: 45,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LAILATUR QADR',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  letterSpacing: 1.25,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Your faith, with intention',
                style: TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onSettings,
          tooltip: 'Prayer settings',
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.purpleLight,
          ),
          icon: const Icon(Icons.tune_rounded, size: 21),
        ),
      ],
    );
  }
}

class _SetupCard extends StatelessWidget {
  const _SetupCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF30245D), Color(0xFF17152F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.purple.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.explore_rounded, color: AppColors.purpleLight),
          const SizedBox(height: 15),
          const Text(
            'Set your local prayer schedule',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Use your location for calculated prayer times, or enter your own mosque and Jamaat timings. Your location is used on this device only.',
            style: TextStyle(
              color: Color(0xFFC0BAD8),
              height: 1.45,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.schedule_rounded, size: 18),
            label: const Text('Set up prayer times'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.purple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({
    required this.prayer,
    required this.time,
    required this.countdown,
  });
  final PrayerName? prayer;
  final DateTime? time;
  final String countdown;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF30245D), Color(0xFF17152F), Color(0xFF11152A)],
        ),
        border: Border.all(color: AppColors.purple.withValues(alpha: 0.32)),
        boxShadow: [
          BoxShadow(
            color: AppColors.purple.withValues(alpha: 0.09),
            blurRadius: 26,
            offset: const Offset(0, 11),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.circle, color: AppColors.mint, size: 8),
              SizedBox(width: 8),
              Text(
                'NEXT PRAYER',
                style: TextStyle(
                  color: AppColors.purpleLight,
                  fontSize: 10,
                  letterSpacing: 1.45,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          if (prayer == null || time == null)
            const Text(
              'Your schedule is ready.',
              style: TextStyle(color: AppColors.text, fontSize: 19),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prayer!.label,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 29,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatPrayerTime(time),
                        style: const TextStyle(
                          color: AppColors.purpleLight,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'TIME REMAINING',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 8,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      countdown,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          const SizedBox(height: 16),
          const Text(
            'A gentle reminder to pause and reconnect.',
            style: TextStyle(color: Color(0xFFC0BAD8), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ScheduleEmptyState extends StatelessWidget {
  const _ScheduleEmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 18),
      child: Text(
        'Your five daily prayers will appear here once timings are configured.',
        style: TextStyle(color: AppColors.muted, fontSize: 12),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.trailing});
  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 11,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        Text(
          trailing,
          style: const TextStyle(
            color: AppColors.purpleLight,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({
    required this.completed,
    required this.currentStreak,
    required this.longestStreak,
    required this.progress,
  });
  final int completed;
  final int currentStreak;
  final int longestStreak;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: AppColors.purple.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.purpleLight,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Consistency grows one prayer at a time',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'A complete day means all five prayers.',
                      style: TextStyle(color: AppColors.muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Text(
                '$completed/5',
                style: const TextStyle(
                  color: AppColors.mint,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.soft,
              valueColor: const AlwaysStoppedAnimation(AppColors.mint),
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              _StreakValue(
                label: 'CURRENT STREAK',
                value: '$currentStreak days',
              ),
              const Spacer(),
              _StreakValue(
                label: 'PERSONAL BEST',
                value: '$longestStreak days',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StreakValue extends StatelessWidget {
  const _StreakValue({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 8,
            letterSpacing: 0.9,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.purpleLight,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _ReminderStatus extends StatelessWidget {
  const _ReminderStatus({required this.enabled, required this.onTap});
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(
              enabled
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color: enabled ? AppColors.mint : AppColors.purpleLight,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    enabled
                        ? 'Prayer reminders are on'
                        : 'Set up prayer reminders',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'You control sound, vibration and lock-screen alerts.',
                    style: TextStyle(color: AppColors.muted, fontSize: 9),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
