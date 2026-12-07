import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_reminder/models/notification_settings.dart';
import 'package:namaz_reminder/models/prayer_settings.dart';
import 'package:namaz_reminder/models/prayer_type.dart';
import 'package:namaz_reminder/services/hadith_service.dart';
import 'package:namaz_reminder/services/notification_service.dart';
import 'package:namaz_reminder/services/prayer_time_service.dart';
import 'package:namaz_reminder/services/timezone_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await TimezoneService.initialize();
  });

  Map<PrayerType, PrayerNotificationConfig> defaultConfigs() => {
    for (final p in PrayerType.values)
      p: PrayerNotificationConfig.defaultFor(p),
  };

  test(
    'Schedules all five daily prayers with verified Hadith and unique IDs',
    () async {
      final pts = PrayerTimeService();
      final hs = HadithService();
      final svc = NotificationService(pts, hs);
      final now = DateTime(2026, 6, 15, 0, 1);

      final entries = await svc.buildScheduleEntries(
        prayerSettings: PrayerSettings.defaults(),
        configs: defaultConfigs(),
        nowOverride: now,
        days: 1,
      );

      final atTime = entries.where((e) => !e.isPreReminder).toList();
      expect(atTime.length, 5);
      expect(
        atTime.map((e) => e.prayerType).toSet(),
        PrayerType.values.toSet(),
      );
      expect(atTime.map((e) => e.id).toSet().length, 5);
      expect(entries.map((e) => e.id).toSet().length, entries.length);
      for (final e in atTime) {
        expect(e.hadithId, isNotEmpty);
        expect(e.reference, isNotEmpty);
        expect(e.expandedText, contains('Hadith of the Day'));
        expect(e.expandedText, contains(e.reference));
      }
    },
  );

  test('Hadith rotates across consecutive days for Fajr', () async {
    final hs = HadithService();
    final day1 = await hs.selectForPrayerAndDate(
      PrayerType.fajr,
      DateTime(2026, 6, 15),
    );
    final day2 = await hs.selectForPrayerAndDate(
      PrayerType.fajr,
      DateTime(2026, 6, 16),
    );
    expect(day1, isNotNull);
    expect(day2, isNotNull);
    expect(day1!.id, isNot(equals(day2!.id)));
  });

  test('Disabling Dhuhr excludes only Dhuhr and keeps other prayers', () async {
    final pts = PrayerTimeService();
    final svc = NotificationService(pts, HadithService());
    final now = DateTime(2026, 6, 15, 0, 1);
    final configs = defaultConfigs();
    configs[PrayerType.dhuhr] = configs[PrayerType.dhuhr]!.copyWith(
      enabled: false,
    );

    final entries = await svc.buildScheduleEntries(
      prayerSettings: PrayerSettings.defaults(),
      configs: configs,
      nowOverride: now,
      days: 1,
    );

    final types = entries.map((e) => e.prayerType).toSet();
    expect(types.contains(PrayerType.dhuhr), isFalse);
    expect(types.contains(PrayerType.fajr), isTrue);
    expect(types.contains(PrayerType.asr), isTrue);
    expect(types.contains(PrayerType.maghrib), isTrue);
    expect(types.contains(PrayerType.isha), isTrue);
  });

  test(
    'Location change to Valsad updates scheduled prayer timestamps',
    () async {
      final pts = PrayerTimeService();
      final svc = NotificationService(pts, HadithService());
      final now = DateTime(2026, 6, 15, 0, 1);

      final surat = PrayerSettings.defaults();
      final valsad = surat.copyWith(
        cityName: 'Valsad',
        latitude: 20.5992,
        longitude: 72.9342,
      );

      final suratEntries = await svc.buildScheduleEntries(
        prayerSettings: surat,
        configs: defaultConfigs(),
        nowOverride: now,
        days: 1,
      );
      final valsadEntries = await svc.buildScheduleEntries(
        prayerSettings: valsad,
        configs: defaultConfigs(),
        nowOverride: now,
        days: 1,
      );

      final suratFajr = suratEntries.firstWhere(
        (e) => e.prayerType == PrayerType.fajr && !e.isPreReminder,
      );
      final valsadFajr = valsadEntries.firstWhere(
        (e) => e.prayerType == PrayerType.fajr && !e.isPreReminder,
      );

      expect(valsadFajr.scheduledAt, isNot(equals(suratFajr.scheduledAt)));
    },
  );
}
