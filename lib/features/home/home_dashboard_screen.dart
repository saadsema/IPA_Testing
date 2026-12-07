import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/providers.dart';
import '../../models/prayer_type.dart';
import '../../services/statistics_service.dart';
import '../../shared/widgets/editorial_reveal.dart';
import '../alarm/fajr_alarm_screen.dart';
import '../calendar/calendar_screen.dart';
import '../prayer_times/city_picker_sheet.dart';
import '../reminders/reminders_screen.dart';

class HomeDashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpenSalahTab;

  const HomeDashboardScreen({super.key, required this.onOpenSalahTab});

  @override
  ConsumerState<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    if (d.isNegative) return '00:00:00';
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  Widget _translucentCard({
    required BuildContext context,
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
    VoidCallback? onTap,
    bool highlightGold = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? AppColors.deepEmerald.withValues(alpha: 0.78)
        : Colors.white.withValues(alpha: 0.88);
    final borderColor = highlightGold
        ? AppColors.champagneGold.withValues(alpha: 0.75)
        : isDark
        ? AppColors.champagneGold.withValues(alpha: 0.22)
        : const Color(0xFFD8D0BE);

    final box = Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: highlightGold ? 1.4 : 1),
        boxShadow: [
          BoxShadow(
            color: AppColors.midnightTeal.withValues(
              alpha: isDark ? 0.28 : 0.08,
            ),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );

    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: box,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ctrl = ref.read(appControllerProvider.notifier);
    final schedule = data.todaySchedule;
    final tomorrowSchedule = ref
        .read(prayerTimeServiceProvider)
        .calculateForDate(
          _now.add(const Duration(days: 1)),
          data.prayerSettings,
        );

    final currentPrayer = schedule.currentPrayer(_now);
    final nextPrayerToday = schedule.nextPrayer(_now);
    final nextPrayer = nextPrayerToday ?? PrayerType.fajr;
    final nextPrayerTime = nextPrayerToday != null
        ? schedule.timeFor(nextPrayerToday)
        : tomorrowSchedule.fajr;
    final nextCountdown = nextPrayerTime.difference(_now);

    final nextFajrTime = schedule.fajr.isAfter(_now)
        ? schedule.fajr
        : tomorrowSchedule.fajr;
    final fajrCountdown = nextFajrTime.difference(_now);

    final hijri = HijriCalendar.fromDate(_now);
    final hijriStr = '${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear} AH';
    final gregorianStr = DateFormat('EEE, d MMM yyyy').format(_now);
    final timeFmt = DateFormat.jm();

    final name = data.profile.name.trim();
    final greeting = name.isNotEmpty
        ? 'Assalamu Alaikum, $name'
        : 'Assalamu Alaikum';

    final dailyReminder = data.reminders.isNotEmpty
        ? data.reminders[_now.difference(DateTime(_now.year, 1, 1)).inDays %
              data.reminders.length]
        : null;

    final todayKey = StatisticsService.formatDateKey(_now);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Locally bundled person-free mosque courtyard architectural photo
          Image.asset(
            'assets/images/mosque_courtyard.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
          // Tuned gradient overlay for crisp legibility in both Light and Dark themes
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [
                        AppColors.midnightTeal.withValues(alpha: 0.72),
                        AppColors.midnightTeal.withValues(alpha: 0.86),
                        AppColors.midnightTeal.withValues(alpha: 0.94),
                      ]
                    : [
                        AppColors.midnightTeal.withValues(alpha: 0.45),
                        AppColors.warmIvory.withValues(alpha: 0.86),
                        AppColors.warmIvory.withValues(alpha: 0.95),
                      ],
                stops: const [0.0, 0.36, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                // Header
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.lightIvoryText,
                                ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '$gregorianStr • $hijriStr',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: AppColors.lightIvoryText.withValues(
                                    alpha: 0.88,
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ),
                    ActionChip(
                      backgroundColor: AppColors.midnightTeal.withValues(
                        alpha: 0.72,
                      ),
                      side: BorderSide(
                        color: AppColors.champagneGold.withValues(alpha: 0.55),
                      ),
                      avatar: const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: AppColors.champagneGold,
                      ),
                      label: Text(
                        data.prayerSettings.cityName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.lightIvoryText),
                      ),
                      onPressed: () async {
                        final city = await CityPickerSheet.show(context);
                        if (city != null) {
                          await ctrl.updatePrayerSettings(
                            data.prayerSettings.copyWith(
                              locationMode: 'manual',
                              cityName: city.name,
                              countryName: city.country,
                              latitude: city.latitude,
                              longitude: city.longitude,
                              timezoneId: city.timezone,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Hero Next Prayer Countdown Card
                EditorialReveal(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.midnightTeal.withValues(alpha: 0.88),
                          AppColors.deepEmerald.withValues(alpha: 0.92),
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.champagneGold.withValues(alpha: 0.65),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.midnightTeal.withValues(alpha: 0.32),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'NEXT: ${nextPrayer.displayName.toUpperCase()}',
                              style: const TextStyle(
                                color: AppColors.champagneGold,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                              ),
                            ),
                            Text(
                              timeFmt.format(nextPrayerTime.toLocal()),
                              style: const TextStyle(
                                color: AppColors.lightIvoryText,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatDuration(nextCountdown),
                          style: AppTypography.heroCountdown(),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Fajr in ${_formatDuration(fajrCountdown)}',
                              style: const TextStyle(
                                color: AppColors.mutedSage,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Sunrise ${timeFmt.format(schedule.sunrise.toLocal())}',
                              style: const TextStyle(
                                color: AppColors.mutedSage,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Fajr Alarm Status + Today's Salah Progress
                Row(
                  children: [
                    Expanded(
                      child: _translucentCard(
                        context: context,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FajrAlarmScreen(),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              data.alarmSettings.enabled
                                  ? Icons.alarm_on
                                  : Icons.alarm_off,
                              color: data.alarmSettings.enabled
                                  ? AppColors.champagneGold
                                  : Theme.of(context).colorScheme.outline,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Fajr Alarm',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    data.alarmSettings.enabled
                                        ? data.alarmSettings.offsetLabel
                                        : 'Disabled',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _translucentCard(
                        context: context,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CalendarScreen(),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_outlined,
                              color: AppColors.champagneGold,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Today\'s Salah',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${data.todayRecord.completedCount}/5 Completed',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Timetable header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Today\'s Prayer Timetable',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: widget.onOpenSalahTab,
                      child: const Text('Detailed Tracker'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                _translucentCard(
                  context: context,
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 12,
                  ),
                  child: Column(
                    children: PrayerType.values.map((type) {
                      final pTime = schedule.timeFor(type);
                      final isCurrent = currentPrayer == type;
                      final isNext = nextPrayerToday == type && !isCurrent;
                      final isCompleted = data.todayRecord.isPrayerCompleted(
                        type,
                      );
                      final isUpcoming = _now.isBefore(pTime);

                      String statusLabel;
                      Color statusColor;
                      if (isCompleted) {
                        statusLabel = 'Completed';
                        statusColor = AppColors.success;
                      } else if (isCurrent) {
                        statusLabel = 'Current';
                        statusColor = AppColors.champagneGold;
                      } else if (isUpcoming) {
                        statusLabel = isNext ? 'Next' : 'Upcoming';
                        statusColor = isNext
                            ? AppColors.champagneGold
                            : Theme.of(context).colorScheme.onSurfaceVariant;
                      } else {
                        statusLabel = 'Pending';
                        statusColor = AppColors.warning;
                      }

                      return Container(
                        decoration: (isCurrent || isNext)
                            ? BoxDecoration(
                                color: AppColors.champagneGold.withValues(
                                  alpha: 0.1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              )
                            : null,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 6,
                          ),
                          leading: Checkbox(
                            value: isCompleted,
                            activeColor: AppColors.success,
                            onChanged: (val) => ctrl.togglePrayerCompleted(
                              todayKey,
                              type,
                              val ?? false,
                            ),
                          ),
                          title: Row(
                            children: [
                              Text(
                                type.displayName,
                                style: TextStyle(
                                  fontWeight: (isCurrent || isNext)
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  statusLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: statusColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          trailing: Text(
                            timeFmt.format(pTime.toLocal()),
                            style: AppTypography.tabularTime(
                              fontSize: 15,
                              color: (isCurrent || isNext)
                                  ? AppColors.champagneGold
                                  : null,
                            ),
                          ),
                          onTap: () => ctrl.togglePrayerCompleted(
                            todayKey,
                            type,
                            !isCompleted,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 18),

                // Daily Islamic Reminder
                if (dailyReminder != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Daily Islamic Reminder',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RemindersScreen(),
                          ),
                        ),
                        child: const Text('All Reminders'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _translucentCard(
                    context: context,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                dailyReminder.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                dailyReminder.isFavourite
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                                color: AppColors.champagneGold,
                              ),
                              onPressed: () => ctrl.toggleReminderFavourite(
                                dailyReminder.id,
                              ),
                            ),
                          ],
                        ),
                        if (dailyReminder.arabic != null) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              dailyReminder.arabic!,
                              textDirection: TextDirection.rtl,
                              style: AppTypography.arabic(fontSize: 20),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          dailyReminder.english,
                          style: const TextStyle(height: 1.45),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          dailyReminder.reference,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: AppColors.champagneGold,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
