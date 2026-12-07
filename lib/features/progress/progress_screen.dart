import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tokens.dart';
import '../../core/providers.dart';
import '../../services/statistics_service.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/editorial_reveal.dart';
import '../../shared/widgets/section_banner.dart';
import '../calendar/calendar_screen.dart';
import '../reminders/reminders_screen.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appControllerProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final stats = ref
        .read(statisticsServiceProvider)
        .calculate(data.allRecords);

    return AppScaffold(
      title: 'Progress & Consistency',
      backgroundAsset: 'assets/images/geometric_arch.jpg',
      actions: [
        IconButton(
          tooltip: 'Calendar',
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
            imageAsset: 'assets/images/geometric_arch.jpg',
            title: 'Salah Consistency',
            subtitle:
                '${stats.completionPercentage.toStringAsFixed(1)}% across ${stats.totalTrackedDays} tracked day(s)',
          ),
          const SizedBox(height: 14),
          // 7-Day Editorial Bar Visualization
          EditorialReveal(
            delayMs: 80,
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Last 7 Days Rhythm',
                    style: AppTypography.editorialDisplay(fontSize: 21),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: List.generate(7, (idx) {
                      final day = DateTime.now().subtract(
                        Duration(days: 6 - idx),
                      );
                      final key = StatisticsService.formatDateKey(day);
                      final rec = data.allRecords
                          .where((r) => r.date == key)
                          .firstOrNull;
                      final count = rec?.completedCount ?? 0;
                      final ratio = (count / 5.0).clamp(0.08, 1.0);
                      final dayLbl = [
                        'M',
                        'T',
                        'W',
                        'T',
                        'F',
                        'S',
                        'S',
                      ][day.weekday - 1];
                      return Column(
                        children: [
                          Text(
                            '$count',
                            style: AppTypography.tabularTime(
                              fontSize: 11.5,
                              color: count == 5
                                  ? AppColors.champagneGold
                                  : Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 24,
                            height: 68 * ratio,
                            decoration: BoxDecoration(
                              color: count == 5
                                  ? AppColors.champagneGold
                                  : count > 0
                                  ? AppColors.success
                                  : Theme.of(
                                      context,
                                    ).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            dayLbl,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Summary Grid
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Current Streak',
                  value: '${stats.currentStreak} days',
                  icon: Icons.local_fire_department_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'Longest Streak',
                  value: '${stats.longestStreak} days',
                  icon: Icons.emoji_events_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Total Prayers',
                  value: '${stats.totalCompletedPrayers}',
                  icon: Icons.check_circle_outline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'Fajr Completed',
                  value: '${stats.fajrCompletionCount}',
                  icon: Icons.wb_twilight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Overall Consistency',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${stats.completionPercentage.toStringAsFixed(1)}% across ${stats.totalTrackedDays} tracked day(s)',
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (stats.completionPercentage / 100.0).clamp(0.0, 1.0),
                    minHeight: 10,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.success,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _ProgressRow(
                  title: 'Last 7 Days',
                  completed: stats.weeklyCompleted,
                  possible: stats.weeklyPossible,
                ),
                const SizedBox(height: 10),
                _ProgressRow(
                  title: 'This Month',
                  completed: stats.monthlyCompleted,
                  possible: stats.monthlyPossible,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          AppCard(
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const RemindersScreen())),
            child: const Row(
              children: [
                Icon(Icons.menu_book_outlined, color: AppColors.champagneGold),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quran & Hadith Reminders',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Read authentic verses, Hadith, and saved favourites',
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.champagneGold),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  final String title;
  final int completed;
  final int possible;

  const _ProgressRow({
    required this.title,
    required this.completed,
    required this.possible,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = possible == 0 ? 0.0 : (completed / possible).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text('$completed / $possible'),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppColors.champagneGold,
            ),
          ),
        ),
      ],
    );
  }
}
