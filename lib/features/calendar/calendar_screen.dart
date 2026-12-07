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

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final ctrl = ref.read(appControllerProvider.notifier);
    final Map<String, DailyPrayerRecord> byDate = {
      for (final r in data.allRecords) r.date: r,
    };
    final Map<String, FajrRecord> fajrByDate = {
      for (final r in data.allFajrRecords) r.date: r,
    };

    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    final daysInMonth = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    final firstWeekday = DateTime(
      _visibleMonth.year,
      _visibleMonth.month,
      1,
    ).weekday; // 1=Mon

    final selectedKey = StatisticsService.formatDateKey(_selectedDay);
    final selectedRec =
        byDate[selectedKey] ?? DailyPrayerRecord(date: selectedKey);
    final selectedFajr =
        fajrByDate[selectedKey] ?? FajrRecord.empty(selectedKey);
    final isSelectedFuture = _selectedDay.isAfter(today);

    return AppScaffold(
      title: 'Calendar & History',
      backgroundAsset: 'assets/images/limestone_courtyard.jpg',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setState(() {
                        _visibleMonth = DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month - 1,
                        );
                      }),
                    ),
                    Text(
                      DateFormat('MMMM yyyy').format(_visibleMonth),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => setState(() {
                        _visibleMonth = DateTime(
                          _visibleMonth.year,
                          _visibleMonth.month + 1,
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _WeekdayLabel('Mon'),
                    _WeekdayLabel('Tue'),
                    _WeekdayLabel('Wed'),
                    _WeekdayLabel('Thu'),
                    _WeekdayLabel('Fri'),
                    _WeekdayLabel('Sat'),
                    _WeekdayLabel('Sun'),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemCount: (firstWeekday - 1) + daysInMonth,
                  itemBuilder: (context, index) {
                    if (index < firstWeekday - 1) {
                      return const SizedBox.shrink();
                    }
                    final dayNum = index - (firstWeekday - 1) + 1;
                    final date = DateTime(
                      _visibleMonth.year,
                      _visibleMonth.month,
                      dayNum,
                    );
                    final key = StatisticsService.formatDateKey(date);
                    final rec = byDate[key];
                    final isFuture = date.isAfter(today);
                    final isSelected = date == _selectedDay;

                    Color? dotColor;
                    if (!isFuture && rec != null) {
                      if (rec.isComplete) {
                        dotColor = AppColors.success;
                      } else if (rec.completedCount > 0) {
                        dotColor = AppColors.champagneGold;
                      }
                    }

                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => _selectedDay = date),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: isSelected
                              ? Border.all(
                                  color: AppColors.champagneGold,
                                  width: 2,
                                )
                              : null,
                          color: isSelected
                              ? AppColors.champagneGold.withValues(alpha: 0.14)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNum',
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isFuture
                                    ? Theme.of(context).colorScheme.onSurface
                                          .withValues(alpha: 0.35)
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: dotColor ?? Colors.transparent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _LegendItem(color: AppColors.success, label: 'All 5'),
                    SizedBox(width: 18),
                    _LegendItem(
                      color: AppColors.champagneGold,
                      label: 'Partial',
                    ),
                    SizedBox(width: 18),
                    _LegendItem(color: Colors.grey, label: 'Untracked'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Selected Date Details
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, d MMM yyyy').format(_selectedDay),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isSelectedFuture
                      ? 'Future date — cannot be marked in advance.'
                      : selectedRec.completedCount == 0
                      ? 'No prayers recorded for this date.'
                      : '${selectedRec.completedCount}/5 prayers completed',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (!isSelectedFuture) ...[
                  const SizedBox(height: 10),
                  ...PrayerType.values.map((type) {
                    final done = selectedRec.isPrayerCompleted(type);
                    return CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.success,
                      title: Text(type.displayName),
                      value: done,
                      onChanged: (v) => ctrl.togglePrayerCompleted(
                        selectedKey,
                        type,
                        v ?? false,
                      ),
                    );
                  }),
                  const Divider(),
                  Text(
                    'Fajr Details: '
                    '${selectedFajr.wokeUp ? 'Woke up • ' : ''}'
                    '${selectedFajr.wuduCompleted ? 'Wudu • ' : ''}'
                    '${selectedFajr.mosqueAttended ? 'Mosque • ' : ''}'
                    '${selectedFajr.salahCompleted ? 'Salah Completed' : 'Salah Not Marked'}',
                    style: Theme.of(context).textTheme.bodySmall,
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

class _WeekdayLabel extends StatelessWidget {
  final String text;
  const _WeekdayLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
