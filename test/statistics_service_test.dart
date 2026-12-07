import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_reminder/models/daily_prayer_record.dart';
import 'package:namaz_reminder/services/statistics_service.dart';

void main() {
  final service = StatisticsService();

  DailyPrayerRecord completeDay(String date) => DailyPrayerRecord(
    date: date,
    fajrCompleted: true,
    dhuhrCompleted: true,
    asrCompleted: true,
    maghribCompleted: true,
    ishaCompleted: true,
  );

  test('Empty records yield zero statistics', () {
    final stats = service.calculate([], referenceDate: DateTime(2026, 6, 15));
    expect(stats.totalTrackedDays, 0);
    expect(stats.totalCompletedPrayers, 0);
    expect(stats.currentStreak, 0);
    expect(stats.longestStreak, 0);
    expect(stats.completionPercentage, 0);
  });

  test('Ignores future dates and calculates streaks accurately', () {
    final records = [
      completeDay('2026-06-12'),
      completeDay('2026-06-13'),
      completeDay('2026-06-14'),
      const DailyPrayerRecord(date: '2026-06-15', fajrCompleted: true),
      completeDay('2026-06-20'), // Future date relative to 2026-06-15
    ];

    final stats = service.calculate(
      records,
      referenceDate: DateTime(2026, 6, 15),
    );

    expect(stats.totalTrackedDays, 4);
    expect(stats.totalCompletedPrayers, 16);
    expect(stats.fajrCompletionCount, 4);
    expect(stats.currentStreak, 3); // 12, 13, 14 (15 is in progress)
    expect(stats.longestStreak, 3);
  });

  test(
    'Untracked days do not inflate denominator of completion percentage',
    () {
      final records = [
        completeDay('2026-06-10'),
        // 2026-06-11..14 untracked
        completeDay('2026-06-15'),
      ];
      final stats = service.calculate(
        records,
        referenceDate: DateTime(2026, 6, 15),
      );

      expect(stats.totalTrackedDays, 2);
      expect(stats.completionPercentage, 100.0);
    },
  );
}
