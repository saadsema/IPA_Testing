import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/providers.dart';
import '../../models/daily_prayer_record.dart';
import '../../models/prayer_type.dart';
import '../../services/statistics_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/section_banner.dart';
import '../calendar/calendar_screen.dart';

class SalahTrackerScreen extends ConsumerStatefulWidget {
  const SalahTrackerScreen({super.key});

  @override
  ConsumerState<SalahTrackerScreen> createState() => _SalahTrackerScreenState();
}

class _SalahTrackerScreenState extends ConsumerState<SalahTrackerScreen> {
  DateTime _selectedDate = DateTime.now();

  bool get _isFuture {
    final today = DateTime.now();
    final d = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final t = DateTime(today.year, today.month, today.day);
    return d.isAfter(t);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final dateKey = StatisticsService.formatDateKey(_selectedDate);
    final isToday = dateKey == StatisticsService.formatDateKey(DateTime.now());

    final dailyRecord = isToday
        ? data.todayRecord
        : data.allRecords.firstWhere(
            (r) => r.date == dateKey,
            orElse: () => DailyPrayerRecord(date: dateKey),
          );

    final fajrRecord = isToday
        ? data.todayFajrRecord
        : data.allFajrRecords.firstWhere(
            (r) => r.date == dateKey,
            orElse: () => FajrRecord.empty(dateKey),
          );

    final ctrl = ref.read(appControllerProvider.notifier);
    final timeFmt = DateFormat.jm();

    return AppScaffold(
      title: 'My Salah',
      backgroundAsset: 'assets/images/mosque_interior.jpg',
      actions: [
        IconButton(
          tooltip: 'Monthly Calendar',
          icon: const Icon(Icons.calendar_month_outlined),
          onPressed: () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const CalendarScreen())),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionBanner(
            imageAsset: 'assets/images/mosque_interior.jpg',
            title: 'Daily Salah Tracker',
            subtitle: '${dailyRecord.completedCount}/5 prayers completed',
          ),
          const SizedBox(height: 14),
          // Date switcher
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(() {
                    _selectedDate = _selectedDate.subtract(
                      const Duration(days: 1),
                    );
                  }),
                ),
                Column(
                  children: [
                    Text(
                      isToday
                          ? 'Today'
                          : DateFormat('EEE, d MMM yyyy').format(_selectedDate),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${dailyRecord.completedCount}/5 prayers completed',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: isToday
                      ? null
                      : () => setState(() {
                          _selectedDate = _selectedDate.add(
                            const Duration(days: 1),
                          );
                        }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Special Fajr Checklist
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.wb_twilight,
                      color: AppColors.champagneGold,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Fajr Preparation & Check-In',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'All check-ins require your explicit confirmation.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                _EditorialCheckTile(
                  label: 'Woke up for Fajr',
                  checked: fajrRecord.wokeUp,
                  enabled: !_isFuture,
                  onTap: () => ctrl.updateFajrChecklist(
                    fajrRecord.copyWith(wokeUp: !fajrRecord.wokeUp),
                  ),
                ),
                _EditorialCheckTile(
                  label: 'Wudu completed',
                  checked: fajrRecord.wuduCompleted,
                  enabled: !_isFuture,
                  onTap: () => ctrl.updateFajrChecklist(
                    fajrRecord.copyWith(
                      wuduCompleted: !fajrRecord.wuduCompleted,
                    ),
                  ),
                ),
                _EditorialCheckTile(
                  label: 'Mosque attended',
                  checked: fajrRecord.mosqueAttended,
                  enabled: !_isFuture,
                  onTap: () => ctrl.updateFajrChecklist(
                    fajrRecord.copyWith(
                      mosqueAttended: !fajrRecord.mosqueAttended,
                    ),
                  ),
                ),
                _EditorialCheckTile(
                  label: 'Fajr Salah completed',
                  checked: fajrRecord.salahCompleted,
                  enabled: !_isFuture,
                  highlightGold: true,
                  onTap: () => ctrl.updateFajrChecklist(
                    fajrRecord.copyWith(
                      salahCompleted: !fajrRecord.salahCompleted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // All 5 Daily Prayers
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Daily Five Prayers',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ...PrayerType.values.map((type) {
                  final completed = dailyRecord.isPrayerCompleted(type);
                  final completedAt = dailyRecord.completedAtFor(type);
                  return _EditorialCheckTile(
                    label: type.displayName,
                    subtitle: completed && completedAt != null
                        ? 'Completed at ${timeFmt.format(completedAt.toLocal())}'
                        : 'Pending',
                    checked: completed,
                    enabled: !_isFuture,
                    onTap: () =>
                        ctrl.togglePrayerCompleted(dateKey, type, !completed),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialCheckTile extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool checked;
  final bool enabled;
  final bool highlightGold;
  final VoidCallback onTap;

  const _EditorialCheckTile({
    required this.label,
    this.subtitle,
    required this.checked,
    required this.enabled,
    this.highlightGold = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = highlightGold
        ? AppColors.champagneGold
        : AppColors.success;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: checked ? activeColor : Colors.transparent,
                border: Border.all(
                  color: checked
                      ? activeColor
                      : Theme.of(context).colorScheme.outline,
                  width: 1.6,
                ),
              ),
              child: checked
                  ? const Icon(Icons.check, size: 15, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontWeight: highlightGold
                          ? FontWeight.w700
                          : FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
