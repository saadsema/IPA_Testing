import 'package:adhan/adhan.dart';
import 'package:timezone/timezone.dart' as tz;
import '../models/prayer_settings.dart';
import '../models/prayer_type.dart';
import 'timezone_service.dart';

/// Calculated prayer schedule for a single calendar date.
class DailyPrayerSchedule {
  final DateTime date;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  const DailyPrayerSchedule({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  DateTime timeFor(PrayerType type) {
    switch (type) {
      case PrayerType.fajr:
        return fajr;
      case PrayerType.dhuhr:
        return dhuhr;
      case PrayerType.asr:
        return asr;
      case PrayerType.maghrib:
        return maghrib;
      case PrayerType.isha:
        return isha;
    }
  }

  /// Returns the currently active prayer window, or null if between Sunrise and Dhuhr.
  PrayerType? currentPrayer(DateTime now) {
    if (!now.isBefore(isha)) return PrayerType.isha;
    if (!now.isBefore(maghrib)) return PrayerType.maghrib;
    if (!now.isBefore(asr)) return PrayerType.asr;
    if (!now.isBefore(dhuhr)) return PrayerType.dhuhr;
    if (!now.isBefore(fajr) && now.isBefore(sunrise)) return PrayerType.fajr;
    return null;
  }

  /// Returns the next upcoming prayer today, or null if after Isha.
  PrayerType? nextPrayer(DateTime now) {
    if (now.isBefore(fajr)) return PrayerType.fajr;
    if (now.isBefore(dhuhr)) return PrayerType.dhuhr;
    if (now.isBefore(asr)) return PrayerType.asr;
    if (now.isBefore(maghrib)) return PrayerType.maghrib;
    if (now.isBefore(isha)) return PrayerType.isha;
    return null;
  }
}

/// Pure offline prayer time calculation engine backed by Adhan Dart.
class PrayerTimeService {
  DailyPrayerSchedule calculateForDate(DateTime date, PrayerSettings settings) {
    final coordinates = Coordinates(settings.latitude, settings.longitude);
    final dateComponents = DateComponents(date.year, date.month, date.day);
    final params = _mapMethod(settings.calculationMethod);
    params.madhab = settings.madhab == MadhabPreference.hanafi
        ? Madhab.hanafi
        : Madhab.shafi;

    params.adjustments = PrayerAdjustments(
      fajr: settings.fajrOffset,
      sunrise: settings.sunriseOffset,
      dhuhr: settings.dhuhrOffset,
      asr: settings.asrOffset,
      maghrib: settings.maghribOffset,
      isha: settings.ishaOffset,
    );

    final prayerTimes = PrayerTimes(coordinates, dateComponents, params);
    final location = TimezoneService.locationOrLocal(settings.timezoneId);

    DateTime toTargetTz(DateTime dt) {
      return tz.TZDateTime.from(dt.toUtc(), location);
    }

    return DailyPrayerSchedule(
      date: DateTime(date.year, date.month, date.day),
      fajr: toTargetTz(prayerTimes.fajr),
      sunrise: toTargetTz(prayerTimes.sunrise),
      dhuhr: toTargetTz(prayerTimes.dhuhr),
      asr: toTargetTz(prayerTimes.asr),
      maghrib: toTargetTz(prayerTimes.maghrib),
      isha: toTargetTz(prayerTimes.isha),
    );
  }

  CalculationParameters _mapMethod(PrayerCalcMethod method) {
    switch (method) {
      case PrayerCalcMethod.karachi:
        return CalculationMethod.karachi.getParameters();
      case PrayerCalcMethod.mwl:
        return CalculationMethod.muslim_world_league.getParameters();
      case PrayerCalcMethod.isna:
        return CalculationMethod.north_america.getParameters();
      case PrayerCalcMethod.egyptian:
        return CalculationMethod.egyptian.getParameters();
      case PrayerCalcMethod.ummAlQura:
        return CalculationMethod.umm_al_qura.getParameters();
      case PrayerCalcMethod.dubai:
        return CalculationMethod.dubai.getParameters();
      case PrayerCalcMethod.singapore:
        return CalculationMethod.singapore.getParameters();
      case PrayerCalcMethod.turkey:
        return CalculationMethod.turkey.getParameters();
      case PrayerCalcMethod.kuwait:
        return CalculationMethod.kuwait.getParameters();
      case PrayerCalcMethod.qatar:
        return CalculationMethod.qatar.getParameters();
    }
  }
}
