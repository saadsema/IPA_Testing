import 'package:intl/intl.dart';
import '../models/daily_prayer_record.dart';

class PrayerStatistics {
  final int totalTrackedDays;
  final int totalCompletedPrayers;
  final int fajrCompletionCount;
  final int currentStreak;
  final int longestStreak;
  final int weeklyCompleted;
  final int weeklyPossible;
  final int monthlyCompleted;
  final int monthlyPossible;
  final double completionPercentage;

  const PrayerStatistics({
    required this.totalTrackedDays,
    required this.totalCompletedPrayers,
    required this.fajrCompletionCount,
    required this.currentStreak,
    required this.longestStreak,
    required this.weeklyCompleted,
    required this.weeklyPossible,
    required this.monthlyCompleted,
    required this.monthlyPossible,
    required this.completionPercentage,
  });
}

/// Computes accurate local prayer statistics without pressure or future-date penalties.
class StatisticsService {
  static String formatDateKey(DateTime dt) =>
      DateFormat('yyyy-MM-dd').format(DateTime(dt.year, dt.month, dt.day));

  PrayerStatistics calculate(
    List<DailyPrayerRecord> records, {
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayKey = formatDateKey(today);

    // Filter out any future dates if present
    final validRecords =
        records.where((r) => r.date.compareTo(todayKey) <= 0).toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    if (validRecords.isEmpty) {
      return const PrayerStatistics(
        totalTrackedDays: 0,
        totalCompletedPrayers: 0,
        fajrCompletionCount: 0,
        currentStreak: 0,
        longestStreak: 0,
        weeklyCompleted: 0,
        weeklyPossible: 0,
        monthlyCompleted: 0,
        monthlyPossible: 0,
        completionPercentage: 0,
      );
    }

    int totalCompleted = 0;
    int fajrCount = 0;
    int trackedDays = 0;

    final Map<String, DailyPrayerRecord> byDate = {};
    for (final rec in validRecords) {
      byDate[rec.date] = rec;
      final c = rec.completedCount;
      if (c > 0) trackedDays++;
      totalCompleted += c;
      if (rec.fajrCompleted) fajrCount++;
    }

    // Streak: consecutive days with all 5 prayers completed.
    // Current streak counts backwards from today (or yesterday if today is not yet complete).
    int currentStreak = 0;
    DateTime cursor = today;
    final todayRec = byDate[todayKey];
    if (todayRec == null || !todayRec.isComplete) {
      cursor = today.subtract(const Duration(days: 1));
    }
    while (true) {
      final key = formatDateKey(cursor);
      final rec = byDate[key];
      if (rec != null && rec.isComplete) {
        currentStreak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    int longestStreak = 0;
    int running = 0;
    DateTime? prevDate;
    for (final rec in validRecords) {
      final d = DateTime.tryParse(rec.date);
      if (d == null) continue;
      if (rec.isComplete) {
        if (prevDate != null && d.difference(prevDate).inDays == 1) {
          running++;
        } else {
          running = 1;
        }
        if (running > longestStreak) longestStreak = running;
        prevDate = d;
      } else {
        running = 0;
        prevDate = d;
      }
    }

    // Weekly (last 7 days including today, only counting days that have a record)
    int weeklyCompleted = 0;
    int weeklyTrackedDays = 0;
    for (int i = 0; i < 7; i++) {
      final key = formatDateKey(today.subtract(Duration(days: i)));
      final rec = byDate[key];
      if (rec != null && rec.completedCount > 0) {
        weeklyTrackedDays++;
        weeklyCompleted += rec.completedCount;
      }
    }

    // Monthly (current calendar month up to today)
    int monthlyCompleted = 0;
    int monthlyTrackedDays = 0;
    final monthPrefix = DateFormat('yyyy-MM').format(today);
    for (final rec in validRecords) {
      if (rec.date.startsWith(monthPrefix) && rec.completedCount > 0) {
        monthlyTrackedDays++;
        monthlyCompleted += rec.completedCount;
      }
    }

    final double completionPct = trackedDays == 0
        ? 0.0
        : (totalCompleted / (trackedDays * 5)) * 100.0;

    return PrayerStatistics(
      totalTrackedDays: trackedDays,
      totalCompletedPrayers: totalCompleted,
      fajrCompletionCount: fajrCount,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
      weeklyCompleted: weeklyCompleted,
      weeklyPossible: weeklyTrackedDays * 5,
      monthlyCompleted: monthlyCompleted,
      monthlyPossible: monthlyTrackedDays * 5,
      completionPercentage: completionPct,
    );
  }
}
