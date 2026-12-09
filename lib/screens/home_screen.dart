import 'dart:async';

import 'package:flutter/material.dart';
import 'package:misri_hijri/misri_hijri.dart';

import '../app_colors.dart';
import '../models/prayer.dart';
import '../services/prayer_notification_service.dart';
import '../services/prayer_rules.dart';
import '../services/prayer_repository.dart';
import '../widgets/prayer_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenSettings});
  final VoidCallback onOpenSettings;

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final _repository = PrayerRepository.instance;
  Timer? _clock;
  bool _loading = true;
  List<PrayerScheduleEntry>? _schedule;
  Set<String> _completed = <String>{};
  int _streak = 0;
  int _longestStreak = 0;
  PrayerDisplayState? _displayState;
  DateTime? _countdownTarget;
  bool _remindersEnabled = false;
  bool _refreshing = false;
  String? _loadedDate;

  Future<void> refresh() => _load();

  @override
  void initState() {
    super.initState();
    _load();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _refreshing) return;

      final now = DateTime.now();
      final dateChanged = _loadedDate != dateKey(now);
      final prayerTimeReached =
          _countdownTarget != null && !now.isBefore(_countdownTarget!);

      if (dateChanged || prayerTimeReached) {
        _load();
      } else {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_refreshing) return;
    _refreshing = true;

    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final schedule = await _repository.scheduleFor(today);
      final completed = await _repository.completedPrayerKeys(today);
      final displayState = await _repository.displayPrayerState(now);
      final streak = await _repository.currentStreak(now: now);
      final longest = await _repository.longestStreak();
      final reminders = await _repository.remindersEnabled;

      if (!mounted) return;

      setState(() {
        _schedule = schedule;
        _completed = completed;
        _streak = streak;
        _longestStreak = longest;
        _displayState = displayState;
        _countdownTarget = displayState?.countdownTarget;
        _remindersEnabled = reminders;
        _loading = false;
      });

      _loadedDate = dateKey(today);
    } finally {
      _refreshing = false;
    }
  }

  void _openSettings() => widget.onOpenSettings();

  Future<void> _markPrayer(PrayerName prayer, {DateTime? prayerDate}) async {
    final date = prayerDate ?? DateTime.now();
    final completed = await _repository.isPrayerCompleted(prayer, date);

    if (completed) {
      await _repository.unmarkCompleted(prayer, date);
    } else {
      await _repository.markCompleted(prayer, date);
      await PrayerNotificationService.instance.cancelSnooze(prayer);
      await PrayerNotificationService.instance.deactivatePrayerFocus();
    }

    if (await _repository.remindersEnabled) {
      await PrayerNotificationService.instance.schedulePrayerReminders(
        scheduleForDate: _repository.scheduleFor,
        isPrayerCompleted: _repository.isPrayerCompleted,
        sound: await _repository.soundEnabled,
        vibration: await _repository.vibrationEnabled,
        prayerFocus: await _repository.prayerFocusEnabled,
      );
    }

    await _load();
  }

  Widget _dateCard() {
    const weekdays = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];
    const englishMonths = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const months = [
      'جنوری',
      'فروری',
      'مارچ',
      'اپریل',
      'مئی',
      'جون',
      'جولائی',
      'اگست',
      'ستمبر',
      'اکتوبر',
      'نومبر',
      'دسمبر',
    ];
    const hijriMonths = {
      1: 'محرم',
      2: 'صفر',
      3: 'ربیع الاول',
      4: 'ربیع الثانی',
      5: 'جمادی الاول',
      6: 'جمادی الثانی',
      7: 'رجب',
      8: 'شعبان',
      9: 'رمضان',
      10: 'شوال',
      11: 'ذوالقعدہ',
      12: 'ذوالحجہ',
    };
    const digits = '۰۱۲۳۴۵۶۷۸۹';

    String urduNumber(int number) => number
        .toString()
        .split('')
        .map((digit) => digits[int.parse(digit)])
        .join();

    final now = DateTime.now();
    final hijri = UmmAlQuraCalendar.fromDate(now);
    '${weekdays[now.weekday - 1]}، ${now.day} ${months[now.month - 1]} ${now.year}';
    final islamic =
        '${urduNumber(hijri.day)} ${hijriMonths[hijri.month]} ${urduNumber(hijri.year)} ھ';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GREGORIAN',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 8,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${now.day} ${englishMonths[now.month - 1]} ${now.year}',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  const [
                    'Monday',
                    'Tuesday',
                    'Wednesday',
                    'Thursday',
                    'Friday',
                    'Saturday',
                    'Sunday',
                  ][now.weekday - 1],
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 54, color: AppColors.border),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'اسلامی تاریخ',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  islamic,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  weekdays[now.weekday - 1],
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _countdown() {
    final next = _countdownTarget;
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
                        const SizedBox(height: 4),
                        _dateCard(),
                        const SizedBox(height: 16),
                        const Text(
                          'Assalamu Alaikum',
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
                            prayer: _displayState?.entry.prayer,
                            time: _displayState?.entry.start,
                            countdown: _countdown(),
                            isCurrent: _displayState?.isCurrent ?? false,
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
                                onTap: () => _markPrayer(
                                  entry.prayer,
                                  prayerDate: DateTime.now(),
                                ),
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

class _BrandIdentity extends StatelessWidget {
  const _BrandIdentity();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            'assets/brand/lailatur_qadr_logo.png',
            width: 38,
            height: 38,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lailatul Qadr',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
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
          const _BrandIdentity(),
          const SizedBox(height: 18),
          const Icon(Icons.explore_rounded, color: AppColors.purpleLight),
          const SizedBox(height: 12),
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
    required this.isCurrent,
  });
  final PrayerName? prayer;
  final DateTime? time;
  final String countdown;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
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
          const _BrandIdentity(),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.circle, color: AppColors.mint, size: 8),
              SizedBox(width: 8),
              Text(
                isCurrent ? 'CURRENT PRAYER' : 'UPCOMING PRAYER',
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
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.12),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Text(
                          prayer!.label,
                          key: ValueKey(prayer!.key),
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 29,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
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
                    Text(
                      isCurrent ? 'TIME LEFT' : 'STARTS IN',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 8,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: Text(
                        countdown,
                        key: ValueKey(countdown),
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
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
