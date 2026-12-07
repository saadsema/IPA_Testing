import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_reminder/database/app_database.dart';
import 'package:namaz_reminder/database/app_repository.dart';
import 'package:namaz_reminder/models/daily_prayer_record.dart';
import 'package:namaz_reminder/models/prayer_type.dart';
import 'package:namaz_reminder/models/user_profile.dart';
import 'package:namaz_reminder/services/backup_service.dart';
import 'package:namaz_reminder/services/statistics_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late AppDatabase db;
  late AppRepository repo;

  setUp(() async {
    db = AppDatabase();
    await db.open(pathOverride: inMemoryDatabasePath);
    repo = AppRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('SQLite CRUD for profile, daily records, and Fajr checklist', () async {
    final profile = UserProfile(
      name: 'Ahmed',
      aboutMe: 'Consistent Fajr',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );
    await repo.saveProfile(profile);
    final loaded = await repo.getProfile();
    expect(loaded.name, 'Ahmed');
    expect(loaded.aboutMe, 'Consistent Fajr');

    final fajr = FajrRecord(
      date: '2026-06-15',
      wokeUp: true,
      wuduCompleted: true,
      mosqueAttended: false,
      salahCompleted: true,
      updatedAt: DateTime.now(),
    );
    await repo.saveFajrRecord(fajr);

    final daily = await repo.getDailyRecord('2026-06-15');
    expect(daily.fajrCompleted, isTrue);
    expect(daily.completedCount, 1);

    await repo.saveDailyRecord(daily.withPrayerStatus(PrayerType.dhuhr, true));
    final updated = await repo.getDailyRecord('2026-06-15');
    expect(updated.completedCount, 2);
  });

  test('Statistics calculation ignores future dates and untracked days', () {
    final statsSvc = StatisticsService();
    final records = [
      const DailyPrayerRecord(
        date: '2026-06-13',
        fajrCompleted: true,
        dhuhrCompleted: true,
        asrCompleted: true,
        maghribCompleted: true,
        ishaCompleted: true,
      ),
      const DailyPrayerRecord(
        date: '2026-06-14',
        fajrCompleted: true,
        dhuhrCompleted: true,
        asrCompleted: true,
        maghribCompleted: true,
        ishaCompleted: true,
      ),
      const DailyPrayerRecord(
        date: '2026-06-20', // future relative to referenceDate
        fajrCompleted: true,
      ),
    ];

    final stats = statsSvc.calculate(
      records,
      referenceDate: DateTime(2026, 6, 15),
    );

    expect(stats.totalTrackedDays, 2);
    expect(stats.totalCompletedPrayers, 10);
    expect(stats.fajrCompletionCount, 2);
    expect(stats.currentStreak, 2);
    expect(stats.longestStreak, 2);
    expect(stats.completionPercentage, 100.0);
  });

  test('Backup export, validation, and transactional restore', () async {
    await repo.saveProfile(
      UserProfile(
        name: 'Bilal',
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    );
    await repo.saveDailyRecord(
      const DailyPrayerRecord(date: '2026-06-10', fajrCompleted: true),
    );

    final backupSvc = BackupService(repo);
    final jsonStr = await backupSvc.buildBackupJson();

    final preview = backupSvc.parseAndValidateJson(jsonStr);
    expect(preview.profile.name, 'Bilal');
    expect(preview.dailyRecords.length, 1);

    await repo.clearPrayerHistory();
    expect((await repo.getAllDailyRecords()).isEmpty, isTrue);

    await backupSvc.applyRestore(preview);
    final restored = await repo.getAllDailyRecords();
    expect(restored.length, 1);
    expect(restored.first.fajrCompleted, isTrue);

    expect(
      () => backupSvc.parseAndValidateJson('{invalid json'),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => backupSvc.parseAndValidateJson('{"schemaVersion": 999}'),
      throwsA(isA<BackupException>()),
    );
  });
}
