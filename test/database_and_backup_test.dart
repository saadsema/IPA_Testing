import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_reminder/database/app_database.dart';
import 'package:namaz_reminder/database/app_repository.dart';
import 'package:namaz_reminder/models/alarm_settings.dart';
import 'package:namaz_reminder/models/daily_prayer_record.dart';
import 'package:namaz_reminder/models/prayer_settings.dart';
import 'package:namaz_reminder/models/prayer_type.dart';
import 'package:namaz_reminder/services/backup_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase db;
  late AppRepository repo;
  late BackupService backupService;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = AppDatabase();
    await db.open(pathOverride: inMemoryDatabasePath);
    repo = AppRepository(db);
    backupService = BackupService(repo);
  });

  tearDown(() async {
    await db.close();
  });

  test('SQLite CRUD for profile, prayer settings, alarm and Fajr sync', () async {
    final profile = await repo.getProfile();
    await repo.saveProfile(
      profile.copyWith(name: 'Abdullah', aboutMe: 'Fajr goal'),
    );
    final loadedProfile = await repo.getProfile();
    expect(loadedProfile.name, 'Abdullah');
    expect(loadedProfile.aboutMe, 'Fajr goal');

    final ps = PrayerSettings.defaults().copyWith(
      cityName: 'Makkah',
      latitude: 21.4225,
      longitude: 39.8262,
    );
    await repo.savePrayerSettings(ps);
    expect((await repo.getPrayerSettings()).cityName, 'Makkah');

    final alarm = AlarmSettings.defaults().copyWith(offsetMinutes: 45);
    await repo.saveAlarmSettings(alarm);
    expect((await repo.getAlarmSettings()).offsetMinutes, 45);

    // Saving Fajr checklist with salahCompleted=true syncs daily_prayer_records
    await repo.saveFajrRecord(
      FajrRecord.empty(
        '2026-06-15',
      ).copyWith(wokeUp: true, wuduCompleted: true, salahCompleted: true),
    );
    final daily = await repo.getDailyRecord('2026-06-15');
    expect(daily.isPrayerCompleted(PrayerType.fajr), isTrue);
  });

  test('Backup export, validation, invalid rejection, and restore', () async {
    await repo.saveProfile((await repo.getProfile()).copyWith(name: 'Zaid'));
    await repo.saveDailyRecord(
      const DailyPrayerRecord(
        date: '2026-06-14',
        fajrCompleted: true,
        dhuhrCompleted: true,
      ),
    );
    await repo.toggleFavouriteReminder('q_2_238', true);

    final jsonStr = await backupService.buildBackupJson();
    final preview = backupService.parseAndValidateJson(jsonStr);
    expect(preview.profile.name, 'Zaid');
    expect(preview.dailyRecords.length, 1);
    expect(preview.favouriteReminderIds, contains('q_2_238'));

    // Reset and restore
    await repo.resetAllData();
    expect((await repo.getProfile()).name, isEmpty);

    await backupService.applyRestore(preview);
    expect((await repo.getProfile()).name, 'Zaid');
    expect((await repo.getDailyRecord('2026-06-14')).completedCount, 2);
    expect(await repo.getFavouriteReminderIds(), contains('q_2_238'));

    // Invalid JSON / wrong schema rejection
    expect(
      () => backupService.parseAndValidateJson('not json'),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => backupService.parseAndValidateJson('{"schemaVersion": 999}'),
      throwsA(isA<BackupException>()),
    );
  });
}
