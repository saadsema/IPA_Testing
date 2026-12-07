import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_reminder/database/app_database.dart';
import 'package:namaz_reminder/database/app_repository.dart';
import 'package:namaz_reminder/models/alarm_settings.dart';
import 'package:namaz_reminder/models/prayer_settings.dart';
import 'package:namaz_reminder/services/prayer_time_service.dart';
import 'package:namaz_reminder/services/timezone_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await TimezoneService.initialize();
  });

  test('Fresh installation defaults to Exact Fajr Time', () {
    final defaults = AlarmSettings.defaults();
    expect(defaults.mode, FajrAlarmMode.exact);
    expect(defaults.mode.key, 'exact_fajr_time');
    expect(defaults.offsetMinutes, 0);
    expect(defaults.offsetLabel, 'Exact Fajr Time');
  });

  test('Legacy saved offset_minutes=30 migrates without losing preference', () {
    final legacy = AlarmSettings.fromMap({
      'id': 1,
      'enabled': 1,
      'offset_minutes': 30,
      'sound_key': 'default_alarm',
      'vibrate': 1,
      'snooze_minutes': 10,
    });
    expect(legacy.mode, FajrAlarmMode.preset30);
    expect(legacy.offsetMinutes, 30);
  });

  test('Exact Fajr Time and 30-min preset resolve accurate trigger times', () {
    final pts = PrayerTimeService();
    final schedule = pts.calculateForDate(
      DateTime(2026, 6, 15),
      PrayerSettings.defaults(),
    );

    final exact = AlarmSettings.defaults();
    expect(exact.resolveTriggerForSchedule(schedule), schedule.fajr);

    final pre30 = exact.copyWith(mode: FajrAlarmMode.preset30);
    expect(
      pre30.resolveTriggerForSchedule(schedule),
      schedule.fajr.subtract(const Duration(minutes: 30)),
    );
  });

  test(
    'Manual Fajr Alarm accepts inside window and rejects before Fajr or at/after Sunrise',
    () {
      final pts = PrayerTimeService();
      final schedule = pts.calculateForDate(
        DateTime(2026, 6, 15),
        PrayerSettings.defaults(),
      );

      final fajrLocal = schedule.fajr;
      final sunriseLocal = schedule.sunrise;

      // Valid: 10 minutes after Fajr start
      final inside = fajrLocal.add(const Duration(minutes: 10));
      final validManual = AlarmSettings.defaults().copyWith(
        mode: FajrAlarmMode.manual,
        manualHour: inside.hour,
        manualMinute: inside.minute,
      );
      expect(validManual.resolveTriggerForSchedule(schedule), isNotNull);

      // Invalid: 1 minute before Fajr
      final before = fajrLocal.subtract(const Duration(minutes: 1));
      final tooEarly = validManual.copyWith(
        manualHour: before.hour,
        manualMinute: before.minute,
      );
      expect(tooEarly.resolveTriggerForSchedule(schedule), isNull);

      // Invalid: exact Sunrise
      final atSunrise = validManual.copyWith(
        manualHour: sunriseLocal.hour,
        manualMinute: sunriseLocal.minute,
      );
      expect(atSunrise.resolveTriggerForSchedule(schedule), isNull);
    },
  );

  test('Manual Fajr selection persists in SQLite', () async {
    final db = AppDatabase();
    await db.open(pathOverride: inMemoryDatabasePath);
    final repo = AppRepository(db);

    final saved = AlarmSettings.defaults().copyWith(
      mode: FajrAlarmMode.manual,
      manualHour: 5,
      manualMinute: 45,
    );
    await repo.saveAlarmSettings(saved);

    final loaded = await repo.getAlarmSettings();
    expect(loaded.mode, FajrAlarmMode.manual);
    expect(loaded.manualHour, 5);
    expect(loaded.manualMinute, 45);
    await db.close();
  });
}
