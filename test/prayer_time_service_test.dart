import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_reminder/models/prayer_settings.dart';
import 'package:namaz_reminder/models/prayer_type.dart';
import 'package:namaz_reminder/services/prayer_time_service.dart';
import 'package:namaz_reminder/services/timezone_service.dart';

void main() {
  late PrayerTimeService service;

  setUpAll(() async {
    await TimezoneService.initialize();
    service = PrayerTimeService();
  });

  test('calculates ordered daily prayer times for Surat offline', () {
    final settings = PrayerSettings.defaults();
    final schedule = service.calculateForDate(DateTime(2026, 5, 15), settings);

    expect(schedule.fajr.isBefore(schedule.sunrise), isTrue);
    expect(schedule.sunrise.isBefore(schedule.dhuhr), isTrue);
    expect(schedule.dhuhr.isBefore(schedule.asr), isTrue);
    expect(schedule.asr.isBefore(schedule.maghrib), isTrue);
    expect(schedule.maghrib.isBefore(schedule.isha), isTrue);
  });

  test('Hanafi Asr is later than Shafi Asr for the same city and date', () {
    final shafi = PrayerSettings.defaults().copyWith(
      madhab: MadhabPreference.shafi,
    );
    final hanafi = PrayerSettings.defaults().copyWith(
      madhab: MadhabPreference.hanafi,
    );

    final date = DateTime(2026, 6, 10);
    final shafiSchedule = service.calculateForDate(date, shafi);
    final hanafiSchedule = service.calculateForDate(date, hanafi);

    expect(hanafiSchedule.asr.isAfter(shafiSchedule.asr), isTrue);
  });

  test('manual minute adjustments shift calculated prayer times', () {
    final base = PrayerSettings.defaults();
    final adjusted = base.copyWith(fajrOffset: 5, maghribOffset: -3);

    final date = DateTime(2026, 4, 20);
    final baseSchedule = service.calculateForDate(date, base);
    final adjSchedule = service.calculateForDate(date, adjusted);

    expect(adjSchedule.fajr.difference(baseSchedule.fajr).inMinutes, 5);
    expect(adjSchedule.maghrib.difference(baseSchedule.maghrib).inMinutes, -3);
  });

  test('currentPrayer and nextPrayer resolve accurately across the day', () {
    final settings = PrayerSettings.defaults();
    final schedule = service.calculateForDate(DateTime(2026, 5, 15), settings);

    final beforeFajr = schedule.fajr.subtract(const Duration(minutes: 20));
    expect(schedule.currentPrayer(beforeFajr), isNull);
    expect(schedule.nextPrayer(beforeFajr), PrayerType.fajr);

    final duringAsr = schedule.asr.add(const Duration(minutes: 10));
    expect(schedule.currentPrayer(duringAsr), PrayerType.asr);
    expect(schedule.nextPrayer(duringAsr), PrayerType.maghrib);

    final afterIsha = schedule.isha.add(const Duration(minutes: 10));
    expect(schedule.currentPrayer(afterIsha), PrayerType.isha);
    expect(schedule.nextPrayer(afterIsha), isNull);
  });
}
