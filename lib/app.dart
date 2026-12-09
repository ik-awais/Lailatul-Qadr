import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'navigation.dart';
import 'screens/home_screen.dart';
import 'screens/prayer_settings_screen.dart';
import 'services/prayer_notification_service.dart';
import 'services/prayer_repository.dart';

class LailaturQadrApp extends StatefulWidget {
  const LailaturQadrApp({super.key, this.initialNotificationPayload});

  final String? initialNotificationPayload;

  @override
  State<LailaturQadrApp> createState() => _LailaturQadrAppState();
}

class _LailaturQadrAppState extends State<LailaturQadrApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final payload = widget.initialNotificationPayload;
      if (payload != null) openPrayerAlert(payload);

      if (await PrayerRepository.instance.remindersEnabled) {
        await _refreshReminders();
      }
    });
  }

  Future<void> _refreshReminders() async {
    final repository = PrayerRepository.instance;
    await PrayerNotificationService.instance.schedulePrayerReminders(
      scheduleForDate: repository.scheduleFor,
      isPrayerCompleted: repository.isPrayerCompleted,
      sound: await repository.soundEnabled,
      vibration: await repository.vibrationEnabled,
      prayerFocus: await repository.prayerFocusEnabled,
    );
  }

  ThemeData get _darkTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      brightness: Brightness.dark,
      surface: AppColors.surface,
      primary: AppColors.purple,
      secondary: AppColors.mint,
    ),
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    dividerColor: AppColors.border,
  );

  // Light theme is wired into the application now; its visual design comes
  // after the dark experience is complete.
  ThemeData get _lightTheme => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      brightness: Brightness.light,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      title: 'Lailatul Qadr',
      debugShowCheckedModeBanner: false,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      themeMode: ThemeMode.dark,
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _homeKey = GlobalKey<HomeScreenState>();
  int _selectedIndex = 2;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _PlaceholderPage(
        icon: Icons.auto_awesome_rounded,
        eyebrow: 'KNOWLEDGE WITH SOURCES',
        title: 'Ask with confidence.',
        description: 'An Islamic assistant with sourced answers from Quran, Hadith and clearly attributed scholarship is planned for a later milestone.',
        note: 'AI ASSISTANT COMES AFTER THE OFFLINE CORE',
      ),
      const _PlaceholderPage(
        icon: Icons.groups_2_rounded,
        eyebrow: 'TOGETHER IN WORSHIP',
        title: 'Your community',
        description: 'The community will be optional. Your prayer records stay on this device unless you choose to share them.',
        note: 'COMMUNITY FEATURES COME AFTER THE OFFLINE CORE',
      ),
      HomeScreen(
        key: _homeKey,
        onOpenSettings: () => setState(() => _selectedIndex = 4),
      ),
      const _PlaceholderPage(
        icon: Icons.person_rounded,
        eyebrow: 'YOUR PERSONAL SPACE',
        title: 'Your journey',
        description: 'Your community profile and personal preferences will live here. No account is needed for daily prayer tracking.',
        note: 'PROFILE AND PRIVACY',
      ),
      const PrayerSettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.purple.withValues(alpha: 0.18),
        height: 72,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          if (index == 2) _homeKey.currentState?.refresh();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Ask AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_2_outlined),
            selectedIcon: Icon(Icons.groups_2_rounded),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.note,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;
  final String note;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 25, 22, 25),
        child: Column(
          children: [
            const _BrandHeader(),
            const Spacer(),
            Icon(icon, size: 62, color: AppColors.purpleLight),
            const SizedBox(height: 28),
            Text(
              eyebrow,
              style: const TextStyle(
                color: AppColors.purpleLight,
                fontSize: 10,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 27,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              note,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.purpleLight,
                fontSize: 9,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            'assets/brand/lailatur_qadr_logo.png',
            width: 42,
            height: 42,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 11),
        const Text(
          'Lailatul Qadr',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 12,
            letterSpacing: 1.3,
          ),
        ),
      ],
    );
  }
}
