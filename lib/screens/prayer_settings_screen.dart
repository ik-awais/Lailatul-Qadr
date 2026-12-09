import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../app_colors.dart';
import '../models/prayer.dart';
import '../services/prayer_notification_service.dart';
import '../services/prayer_repository.dart';

class PrayerSettingsScreen extends StatefulWidget {
  const PrayerSettingsScreen({super.key});

  @override
  State<PrayerSettingsScreen> createState() => _PrayerSettingsScreenState();
}

class _PrayerSettingsScreenState extends State<PrayerSettingsScreen>
    with WidgetsBindingObserver {
  final _repository = PrayerRepository.instance;
  bool _loading = true;
  bool _saving = false;
  bool _manual = false;
  bool _reminders = false;
  bool _sound = true;
  bool _vibration = true;
  bool _prayerFocus = false;
  bool _prayerFocusAccess = false;
  String _method = 'karachi';
  String _madhab = 'hanafi';
  String? _locationSummary;
  final Map<PrayerName, TimeOfDay?> _startTimes = {};
  final Map<PrayerName, TimeOfDay?> _jamaatTimes = {};
  TimeOfDay? _sunriseTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPrayerFocusAccess();
    }
  }

  Future<void> _load() async {
    final manual = await _repository.usesManualTimings;
    final preferences = await _repository.calculationPreferences;
    final starts = await _repository.loadManualStartTimes();
    final sunrise = await _repository.loadManualSunriseTime();
    final jamaat = await _repository.loadJamaatTimes();
    final schedule = await _repository.scheduleFor(DateTime.now());
    final reminders = await _repository.remindersEnabled;
    final sound = await _repository.soundEnabled;
    final vibration = await _repository.vibrationEnabled;
    final savedPrayerFocus = await _repository.prayerFocusEnabled;
    final prayerFocusAccess = await PrayerNotificationService.instance
        .hasPrayerFocusAccess();
    if (savedPrayerFocus && !prayerFocusAccess) {
      await _repository.savePrayerFocusEnabled(false);
      await PrayerNotificationService.instance.cancelAllPrayerFocusAlarms();
    }

    if (!mounted) return;
    setState(() {
      _manual = manual;
      _method = preferences['method']!;
      _madhab = preferences['madhab']!;
      _reminders = reminders;
      _sound = sound;
      _vibration = vibration;
      _prayerFocusAccess = prayerFocusAccess;
      _prayerFocus = savedPrayerFocus && prayerFocusAccess;
      _sunriseTime = sunrise;
      for (final prayer in PrayerName.values) {
        final existing = starts[prayer];
        PrayerScheduleEntry? entry;
        if (schedule != null) {
          for (final candidate in schedule) {
            if (candidate.prayer == prayer) {
              entry = candidate;
              break;
            }
          }
        }
        _startTimes[prayer] =
            existing ??
            (entry == null
                ? null
                : TimeOfDay(
                    hour: entry.start.hour,
                    minute: entry.start.minute,
                  ));
        _jamaatTimes[prayer] = jamaat[prayer];
      }
      _loading = false;
    });
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _saving = true);
    try {
      final position = await _repository.requestCurrentLocation();
      await _repository.configureAutomatic(
        latitude: position.latitude,
        longitude: position.longitude,
        method: _method,
        madhab: _madhab,
      );
      await _repository.saveJamaatTimes(_jamaatTimes);
      await _syncRemindersIfEnabled();
      if (!mounted) return;
      setState(() {
        _manual = false;
        _locationSummary =
            'Using this device location · ${position.latitude.toStringAsFixed(3)}, ${position.longitude.toStringAsFixed(3)}';
      });
      _message('Prayer times calculated locally for your location.');
    } on LocationServiceDisabledException {
      _message('Turn on Location Services and try again.');
    } catch (error) {
      _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickTime(PrayerName prayer, {required bool jamaat}) async {
    final current = jamaat ? _jamaatTimes[prayer] : _startTimes[prayer];
    final picked = await showTimePicker(
      context: context,
      initialTime: current ?? const TimeOfDay(hour: 5, minute: 0),
      helpText: jamaat
          ? '${prayer.label}: Jamaat time'
          : '${prayer.label}: prayer start time',
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (jamaat) {
        _jamaatTimes[prayer] = picked;
      } else {
        _startTimes[prayer] = picked;
      }
    });
  }

  Future<void> _pickSunrise() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _sunriseTime ?? const TimeOfDay(hour: 6, minute: 0),
      helpText: 'Sunrise time · Fajr ends',
    );
    if (picked == null || !mounted) return;
    setState(() => _sunriseTime = picked);
  }

  Future<void> _saveManual() async {
    if (PrayerName.values.any((prayer) => _startTimes[prayer] == null)) {
      _message('Set a start time for all five prayers first.');
      return;
    }
    if (_sunriseTime == null) {
      _message('Set the sunrise time first.');
      return;
    }

    int minutes(TimeOfDay time) => time.hour * 60 + time.minute;
    final fajr = minutes(_startTimes[PrayerName.fajr]!);
    final sunrise = minutes(_sunriseTime!);
    final dhuhr = minutes(_startTimes[PrayerName.dhuhr]!);
    if (fajr >= sunrise || sunrise >= dhuhr) {
      _message('Sunrise must be after Fajr and before Dhuhr.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _repository.configureManual(
        starts: {
          for (final prayer in PrayerName.values) prayer: _startTimes[prayer]!,
        },
        jamaat: _jamaatTimes,
        sunrise: _sunriseTime!,
      );
      await _syncRemindersIfEnabled();
      if (!mounted) return;
      setState(() => _manual = true);
      _message('Your manual prayer and Jamaat schedule has been saved.');
    } catch (error) {
      _message('Could not save your timings: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveJamaatOnly() async {
    setState(() => _saving = true);
    try {
      await _repository.saveJamaatTimes(_jamaatTimes);
      await _syncRemindersIfEnabled();
      _message('Jamaat timings saved.');
    } catch (error) {
      _message('Could not save Jamaat timings: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refreshPrayerFocusAccess() async {
    if (!PrayerNotificationService.supportsPrayerFocus) return;

    final access = await PrayerNotificationService.instance
        .hasPrayerFocusAccess();
    final saved = await _repository.prayerFocusEnabled;

    if (!access && saved) {
      await _repository.savePrayerFocusEnabled(false);
      await PrayerNotificationService.instance.cancelAllPrayerFocusAlarms();
    }

    if (!mounted) return;
    setState(() {
      _prayerFocusAccess = access;
      _prayerFocus = access && saved;
    });
  }

  Future<void> _setPrayerFocus(bool enabled) async {
    final service = PrayerNotificationService.instance;

    try {
      if (enabled && !await service.hasPrayerFocusAccess()) {
        await service.requestPrayerFocusAccess();
        _message(
          'Grant Notification Policy Access, return here, then enable Prayer Focus again.',
        );
        return;
      }

      await _repository.savePrayerFocusEnabled(enabled);

      if (!enabled) {
        await service.cancelAllPrayerFocusAlarms();
      }

      if (_reminders) await _syncRemindersIfEnabled();

      if (!mounted) return;
      setState(() {
        _prayerFocus = enabled;
        _prayerFocusAccess = enabled || _prayerFocusAccess;
      });

      _message(
        enabled
            ? 'Prayer Focus enabled. Alarms-only DND will activate at prayer time.'
            : 'Prayer Focus disabled.',
      );
    } catch (error) {
      _message('Could not update Prayer Focus: $error');
    }
  }

  Future<void> _syncRemindersIfEnabled() async {
    if (!_reminders) return;
    await PrayerNotificationService.instance.schedulePrayerReminders(
      scheduleForDate: _repository.scheduleFor,
      isPrayerCompleted: _repository.isPrayerCompleted,
      sound: _sound,
      vibration: _vibration,
      prayerFocus: await _repository.prayerFocusEnabled,
    );
  }

  Future<void> _setReminders(bool enabled) async {
    if (!enabled) {
      await _repository.saveReminderPreferences(
        enabled: false,
        sound: _sound,
        vibration: _vibration,
      );
      await PrayerNotificationService.instance.cancelAll();
      if (mounted) setState(() => _reminders = false);
      return;
    }

    if (!await _repository.isConfigured) {
      _message('Set up prayer times before enabling reminders.');
      return;
    }

    setState(() => _saving = true);
    try {
      final permissions = await PrayerNotificationService.instance
          .requestPermissions();
      if (!permissions.notifications) {
        _message('Notification permission is required for prayer reminders.');
        return;
      }
      await _repository.saveReminderPreferences(
        enabled: true,
        sound: _sound,
        vibration: _vibration,
      );
      await PrayerNotificationService.instance.schedulePrayerReminders(
        scheduleForDate: _repository.scheduleFor,
        isPrayerCompleted: _repository.isPrayerCompleted,
        sound: _sound,
        vibration: _vibration,
        prayerFocus: await _repository.prayerFocusEnabled,
      );
      if (!mounted) return;
      setState(() => _reminders = true);
      _message(
        permissions.exactAlarms
            ? 'Prayer reminders enabled with exact scheduling.'
            : 'Reminders enabled. Android may deliver them a little late because exact-alarm access is off.',
      );
    } catch (error) {
      _message('Could not enable reminders: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveReminderToggles() async {
    await _repository.saveReminderPreferences(
      enabled: _reminders,
      sound: _sound,
      vibration: _vibration,
    );
    if (_reminders) await _syncRemindersIfEnabled();
  }

  Future<void> _testReminder() async {
    await PrayerNotificationService.instance.showTestNotification(
      sound: _sound,
      vibration: _vibration,
    );
  }

  Future<void> _scheduleTestReminder() async {
    await PrayerNotificationService.instance.scheduleTestNotification(
      sound: _sound,
      vibration: _vibration,
    );
    _message('Scheduled test for one minute from now.');
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Prayer settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
          children: [
            const _IntroCard(),
            const SizedBox(height: 18),
            const _Heading('PRAYER TIME SOURCE'),
            const SizedBox(height: 9),
            _OptionCard(
              selected: !_manual,
              icon: Icons.my_location_rounded,
              title: 'Calculate for my location',
              subtitle:
                  'Uses a one-time location reading; no background tracking.',
              onTap: _useCurrentLocation,
            ),
            const SizedBox(height: 9),
            _OptionCard(
              selected: _manual,
              icon: Icons.tune_rounded,
              title: 'Enter times manually',
              subtitle: 'Use your local timetable or mosque schedule.',
              onTap: () => setState(() => _manual = true),
            ),
            if (_locationSummary != null) ...[
              const SizedBox(height: 8),
              Text(
                _locationSummary!,
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
            const SizedBox(height: 16),
            if (!_manual) ...[
              const _Heading('CALCULATION PREFERENCES'),
              const SizedBox(height: 8),
              _DropdownCard<String>(
                title: 'Calculation method',
                value: _method,
                options: const {
                  'karachi': 'University of Islamic Sciences, Karachi',
                  'muslim_world_league': 'Muslim World League',
                  'egyptian': 'Egyptian General Authority of Survey',
                },
                onChanged: (value) => setState(() => _method = value),
              ),
              const SizedBox(height: 9),
              _DropdownCard<String>(
                title: 'Asr calculation',
                value: _madhab,
                options: const {
                  'hanafi': 'Hanafi',
                  'shafi': 'Shafi’i / Standard',
                },
                onChanged: (value) => setState(() => _madhab = value),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saving ? null : _useCurrentLocation,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Apply method and refresh location'),
              ),
            ],
            if (_manual) ...[
              const _Heading('DAILY PRAYER START TIMES'),
              const SizedBox(height: 8),
              for (final prayer in PrayerName.values) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _TimeSettingTile(
                    prayer: prayer,
                    value: _startTimes[prayer],
                    label: 'Prayer begins',
                    onTap: () => _pickTime(prayer, jamaat: false),
                  ),
                ),
                if (prayer == PrayerName.fajr)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _TimeSettingTile(
                      prayer: prayer,
                      title: 'Sunrise',
                      icon: Icons.wb_sunny_outlined,
                      value: _sunriseTime,
                      label: 'Fajr ends',
                      onTap: _pickSunrise,
                    ),
                  ),
              ],
              FilledButton.icon(
                onPressed: _saving ? null : _saveManual,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Save manual prayer times'),
              ),
            ],
            const SizedBox(height: 18),
            const _Heading('MOSQUE JAMAAT TIMES (OPTIONAL)'),
            const SizedBox(height: 8),
            ...PrayerName.values.map(
              (prayer) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _TimeSettingTile(
                  prayer: prayer,
                  value: _jamaatTimes[prayer],
                  label: 'Jamaat',
                  onTap: () => _pickTime(prayer, jamaat: true),
                  onClear: _jamaatTimes[prayer] == null
                      ? null
                      : () => setState(() => _jamaatTimes[prayer] = null),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _saving ? null : _saveJamaatOnly,
              icon: const Icon(Icons.mosque_rounded),
              label: const Text('Save Jamaat times'),
            ),
            const SizedBox(height: 22),
            const _Heading('PRAYER REMINDERS'),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              value: _reminders,
              activeTrackColor: AppColors.mint,
              title: const Text(
                'Enable prayer reminders',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              subtitle: const Text(
                'Schedule local reminders for the five prayer start times.',
                style: TextStyle(color: AppColors.muted, fontSize: 10),
              ),
              onChanged: _saving ? null : _setReminders,
            ),
            if (PrayerNotificationService.supportsPrayerFocus)
              SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                value: _prayerFocus,
                activeTrackColor: AppColors.mint,
                title: const Text(
                  'Prayer Focus (DND)',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  _prayerFocusAccess
                      ? 'Allow alarms only during prayer reminders.'
                      : 'Requires Notification Policy Access. Tap to grant it.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 10),
                ),
                onChanged: _saving ? null : _setPrayerFocus,
              ),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              value: _sound,
              activeTrackColor: AppColors.mint,
              title: const Text(
                'Sound',
                style: TextStyle(color: AppColors.text, fontSize: 12),
              ),
              subtitle: const Text(
                'Use the phone’s notification sound.',
                style: TextStyle(color: AppColors.muted, fontSize: 10),
              ),
              onChanged: (value) async {
                setState(() => _sound = value);
                await _saveReminderToggles();
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              value: _vibration,
              activeTrackColor: AppColors.mint,
              title: const Text(
                'Vibration',
                style: TextStyle(color: AppColors.text, fontSize: 12),
              ),
              subtitle: const Text(
                'Use a short, gentle vibration pattern.',
                style: TextStyle(color: AppColors.muted, fontSize: 10),
              ),
              onChanged: (value) async {
                setState(() => _vibration = value);
                await _saveReminderToggles();
              },
            ),
            OutlinedButton.icon(
              onPressed: _testReminder,
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Send a test reminder'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _scheduleTestReminder,
              icon: const Icon(Icons.schedule),
              label: const Text('Schedule test in 1 minute'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Exact alarms and full-screen alerts depend on Android access settings. If full-screen access is unavailable, Android falls back to a regular notification. Battery restrictions on some phones may also delay reminders.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                height: 1.45,
              ),
            ),
            if (_saving) ...[
              const SizedBox(height: 14),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.raised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        children: [
          Icon(Icons.shield_moon_rounded, color: AppColors.mint, size: 25),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your schedule is calculated and stored on your device. No account or external prayer-time service is required.',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 11,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      color: AppColors.purpleLight,
      letterSpacing: 1.1,
      fontSize: 10,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? AppColors.purple : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? AppColors.purpleLight : AppColors.muted,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.purpleLight : AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DropdownCard<T> extends StatelessWidget {
  const _DropdownCard({
    required this.title,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 6, 8, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonFormField<T>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: title,
          labelStyle: const TextStyle(color: AppColors.muted, fontSize: 11),
          border: InputBorder.none,
        ),
        dropdownColor: AppColors.raised,
        items: options.entries
            .map(
              (entry) => DropdownMenuItem<T>(
                value: entry.key,
                child: Text(entry.value, style: const TextStyle(fontSize: 11)),
              ),
            )
            .toList(),
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      ),
    );
  }
}

class _TimeSettingTile extends StatelessWidget {
  const _TimeSettingTile({
    required this.prayer,
    required this.value,
    required this.label,
    required this.onTap,
    this.onClear,
    this.title,
    this.icon,
  });
  final PrayerName prayer;
  final TimeOfDay? value;
  final String? title;
  final IconData? icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon ?? prayer.icon, color: AppColors.purpleLight, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title ?? prayer.label,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              if (onClear != null)
                IconButton(
                  onPressed: onClear,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.muted,
                  ),
                ),
              Text(
                value?.format(context) ?? 'Set time',
                style: TextStyle(
                  color: value == null
                      ? AppColors.muted
                      : AppColors.purpleLight,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
