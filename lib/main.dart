import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LailaturQadrApp());
}

abstract final class AppColors {
  static const background = Color(0xFF080617);
  static const surface = Color(0xFF121027);
  static const surfaceRaised = Color(0xFF1B1835);
  static const surfaceSoft = Color(0xFF211D3D);
  static const purple = Color(0xFF9B7BFF);
  static const purpleLight = Color(0xFFC4B3FF);
  static const cyan = Color(0xFF6CDDF2);
  static const mint = Color(0xFF61E2B8);
  static const text = Color(0xFFF5F2FF);
  static const muted = Color(0xFF9A96B5);
  static const border = Color(0xFF302B50);
}

class LailaturQadrApp extends StatelessWidget {
  const LailaturQadrApp({super.key});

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
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.purple.withValues(alpha: 0.18),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? AppColors.purpleLight : AppColors.muted,
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.purpleLight
              : AppColors.muted,
          size: 22,
        ),
      ),
    ),
    dividerColor: AppColors.border,
  );

  // The light theme is intentionally kept in the app architecture now;
  // its final visual treatment will be designed after the dark theme.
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
      title: 'Lailatur Qadr',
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
  int _selectedIndex = 0;

  static const _pages = [
    HomeScreen(),
    CommunityScreen(),
    AskScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        height: 72,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_2_outlined),
            selectedIcon: Icon(Icons.groups_2_rounded),
            label: 'Community',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Ask AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Set<String> _completed = <String>{};
  static const _prayers = [
    PrayerInfo(name: 'Fajr', arabic: 'فجر', icon: Icons.wb_twilight_rounded),
    PrayerInfo(name: 'Dhuhr', arabic: 'ظهر', icon: Icons.wb_sunny_outlined),
    PrayerInfo(name: 'Asr', arabic: 'عصر', icon: Icons.wb_sunny_rounded),
    PrayerInfo(
      name: 'Maghrib',
      arabic: 'مغرب',
      icon: Icons.wb_twilight_outlined,
    ),
    PrayerInfo(name: 'Isha', arabic: 'عشاء', icon: Icons.nights_stay_outlined),
  ];

  String get _dateLabel {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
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
    final now = DateTime.now();
    return '${weekdays[now.weekday - 1].toUpperCase()}  ·  ${now.day} ${months[now.month - 1].toUpperCase()}';
  }

  void _showTimingOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceRaised,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set up prayer timings',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose how you would like Lailatur Qadr to calculate your daily prayer schedule.',
              style: TextStyle(color: AppColors.muted, height: 1.45),
            ),
            const SizedBox(height: 20),
            _SetupOption(
              icon: Icons.my_location_rounded,
              title: 'Use my location',
              subtitle: 'Calculate timings for your area',
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 10),
            _SetupOption(
              icon: Icons.mosque_rounded,
              title: 'Enter mosque timings',
              subtitle: 'Use your local Jamaat schedule',
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 10),
            _SetupOption(
              icon: Icons.tune_rounded,
              title: 'Set timings manually',
              subtitle: 'Customize each prayer time yourself',
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = _completed.length;
    return SafeArea(
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 30),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _TopBar(
                  onNotificationTap: () => _showInfo(
                    context,
                    'Notifications',
                    'Prayer reminders and community activity will appear here.',
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  _dateLabel,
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
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 22),
                _NextPrayerCard(onSetTimings: _showTimingOptions),
                const SizedBox(height: 27),
                _SectionHeading(
                  title: "TODAY'S PRAYERS",
                  trailing: '$count / 5 completed',
                ),
                const SizedBox(height: 13),
                SizedBox(
                  height: 138,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _prayers.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final prayer = _prayers[index];
                      final done = _completed.contains(prayer.name);
                      return _PrayerTile(
                        prayer: prayer,
                        isComplete: done,
                        onTap: () => setState(() {
                          if (done) {
                            _completed.remove(prayer.name);
                          } else {
                            _completed.add(prayer.name);
                          }
                        }),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 22),
                _StreakCard(completed: count),
                const SizedBox(height: 22),
                _SectionHeading(title: 'YOUR CIRCLE', trailing: 'COMMUNITY'),
                const SizedBox(height: 12),
                _CommunityPreview(
                  onTap: () => _showInfo(
                    context,
                    'Your circle',
                    'Connect with friends and encourage one another in your daily prayers.',
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class PrayerInfo {
  const PrayerInfo({
    required this.name,
    required this.arabic,
    required this.icon,
  });
  final String name;
  final String arabic;
  final IconData icon;
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onNotificationTap});
  final VoidCallback onNotificationTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                AppColors.purple.withValues(alpha: 0.35),
                AppColors.cyan.withValues(alpha: 0.12),
              ],
            ),
            border: Border.all(color: AppColors.purple.withValues(alpha: 0.4)),
          ),
          child: const Icon(
            Icons.nights_stay_rounded,
            color: AppColors.purpleLight,
            size: 22,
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
                  letterSpacing: 1.35,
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
          onPressed: onNotificationTap,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.purpleLight,
          ),
          icon: const Icon(Icons.notifications_none_rounded, size: 21),
        ),
      ],
    );
  }
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({required this.onSetTimings});
  final VoidCallback onSetTimings;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
            color: AppColors.purple.withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -37,
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.purple.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            right: 23,
            top: 28,
            child: Icon(
              Icons.brightness_2_rounded,
              size: 55,
              color: AppColors.purpleLight.withValues(alpha: 0.10),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.mint,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'YOUR PRAYER SCHEDULE',
                    style: TextStyle(
                      color: AppColors.purpleLight,
                      fontSize: 10,
                      letterSpacing: 1.45,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'A moment to pause.',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Set your prayer timings to see what is next.',
                style: TextStyle(
                  color: Color(0xFFC0BAD8),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 19),
              SizedBox(
                height: 43,
                child: FilledButton.icon(
                  onPressed: onSetTimings,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.purple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: const Icon(Icons.schedule_rounded, size: 17),
                  label: const Text(
                    'Set prayer timings',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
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
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}

class _PrayerTile extends StatelessWidget {
  const _PrayerTile({
    required this.prayer,
    required this.isComplete,
    required this.onTap,
  });
  final PrayerInfo prayer;
  final bool isComplete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = isComplete ? AppColors.mint : AppColors.purpleLight;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 104,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isComplete
              ? AppColors.mint.withValues(alpha: 0.08)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isComplete
                ? AppColors.mint.withValues(alpha: 0.38)
                : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(prayer.icon, color: accent, size: 17),
                const Spacer(),
                Icon(
                  isComplete
                      ? Icons.check_circle_rounded
                      : Icons.circle_outlined,
                  color: accent,
                  size: 16,
                ),
              ],
            ),
            const Spacer(),
            Text(
              prayer.name,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              prayer.arabic,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
            const SizedBox(height: 7),
            Text(
              isComplete ? 'Completed' : 'Mark done',
              style: TextStyle(
                color: accent,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.completed});
  final int completed;

  @override
  Widget build(BuildContext context) {
    final progress = completed / 5;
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
                      'Your daily worship progress',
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
              backgroundColor: AppColors.surfaceSoft,
              valueColor: const AlwaysStoppedAnimation(AppColors.mint),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text(
                'TODAY',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 9,
                  letterSpacing: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}% complete',
                style: const TextStyle(color: AppColors.muted, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommunityPreview extends StatelessWidget {
  const _CommunityPreview({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(21),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              height: 45,
              child: Stack(
                children: [
                  _AvatarBubble(
                    left: 0,
                    color: AppColors.purple.withValues(alpha: 0.35),
                    icon: Icons.person_rounded,
                  ),
                  _AvatarBubble(
                    left: 17,
                    color: AppColors.cyan.withValues(alpha: 0.25),
                    icon: Icons.person_rounded,
                  ),
                  _AvatarBubble(
                    left: 34,
                    color: AppColors.mint.withValues(alpha: 0.22),
                    icon: Icons.add_rounded,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Worship is better with encouragement',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Build your circle and remind each other.',
                    style: TextStyle(color: AppColors.muted, fontSize: 10),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.purpleLight,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarBubble extends StatelessWidget {
  const _AvatarBubble({
    required this.left,
    required this.color,
    required this.icon,
  });
  final double left;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: 2,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.surface, width: 2),
        ),
        child: Icon(icon, size: 17, color: AppColors.text),
      ),
    );
  }
}

class _SetupOption extends StatelessWidget {
  const _SetupOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: AppColors.border),
      ),
      tileColor: AppColors.surface,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.purple.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.purpleLight, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.text,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.muted, fontSize: 10),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
    );
  }
}

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) => const _SecondaryPage(
    eyebrow: 'TOGETHER IN WORSHIP',
    title: 'Your community',
    description: 'Connect with people who encourage consistency, share gentle reminders and build a supportive circle.',
    icon: Icons.groups_2_rounded,
    tag: 'COMMUNITY FEATURES COMING NEXT',
  );
}

class AskScreen extends StatelessWidget {
  const AskScreen({super.key});

  @override
  Widget build(BuildContext context) => const _SecondaryPage(
    eyebrow: 'KNOWLEDGE WITH SOURCES',
    title: 'Ask with confidence.',
    description: 'A space for thoughtful Islamic questions, grounded in verified Quranic, Hadith and scholarly references.',
    icon: Icons.auto_awesome_rounded,
    tag: 'ISLAMIC ASSISTANT COMING NEXT',
  );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => const _SecondaryPage(
    eyebrow: 'YOUR PERSONAL SPACE',
    title: 'Your journey',
    description: 'Prayer preferences, Jamaat timings, reminders and account settings will live here.',
    icon: Icons.person_rounded,
    tag: 'PROFILE AND SETTINGS COMING NEXT',
  );
}

class _SecondaryPage extends StatelessWidget {
  const _SecondaryPage({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.icon,
    required this.tag,
  });
  final String eyebrow;
  final String title;
  final String description;
  final IconData icon;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 25, 22, 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _BrandHeader(),
            const Spacer(),
            Center(
              child: Container(
                width: 94,
                height: 94,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.purple.withValues(alpha: 0.12),
                  border: Border.all(
                    color: AppColors.purple.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(icon, color: AppColors.purpleLight, size: 42),
              ),
            ),
            const SizedBox(height: 30),
            Center(
              child: Text(
                eyebrow,
                style: const TextStyle(
                  color: AppColors.purpleLight,
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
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
            const SizedBox(height: 23),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    color: AppColors.purpleLight,
                    fontSize: 9,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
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
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.purple.withValues(alpha: 0.16),
          ),
          child: const Icon(
            Icons.nights_stay_rounded,
            color: AppColors.purpleLight,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'LAILATUR QADR',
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

void _showInfo(BuildContext context, String title, String message) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surfaceRaised,
    showDragHandle: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    ),
  );
}
