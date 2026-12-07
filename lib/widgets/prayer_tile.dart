import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../models/prayer.dart';

class PrayerTile extends StatelessWidget {
  const PrayerTile({
    super.key,
    required this.entry,
    required this.isComplete,
    required this.onTap,
  });

  final PrayerScheduleEntry entry;
  final bool isComplete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = isComplete ? AppColors.mint : AppColors.purpleLight;
    return Material(
      color: isComplete
          ? AppColors.mint.withValues(alpha: 0.075)
          : AppColors.surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: isComplete
                  ? AppColors.mint.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(entry.prayer.icon, color: accent, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          entry.prayer.label,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          entry.prayer.arabic,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      entry.jamaat == null
                          ? 'Prayer time  ${formatPrayerTime(entry.start)}'
                          : 'Start  ${formatPrayerTime(entry.start)}  ·  Jamaat  ${formatPrayerTime(entry.jamaat)}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Icon(
                    isComplete
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: accent,
                    size: 19,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isComplete ? 'DONE' : 'MARK',
                    style: TextStyle(
                      color: accent,
                      fontSize: 8,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
