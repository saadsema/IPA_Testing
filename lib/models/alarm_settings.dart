import 'package:timezone/timezone.dart' as tz;
import '../services/prayer_time_service.dart';

enum FajrAlarmMode {
  preset60('preset_60_minutes', '60 minutes before Fajr', 60),
  preset45('preset_45_minutes', '45 minutes before Fajr', 45),
  preset30('preset_30_minutes', '30 minutes before Fajr', 30),
  preset15('preset_15_minutes', '15 minutes before Fajr', 15),
  exact('exact_fajr_time', 'Exact Fajr Time', 0),
  manual('manual_fajr_time', 'Manual Fajr Alarm', 0);

  final String key;
  final String label;
  final int offsetMinutes;

  const FajrAlarmMode(this.key, this.label, this.offsetMinutes);

  static FajrAlarmMode fromKey(String? key) {
    return FajrAlarmMode.values.firstWhere(
      (m) => m.key == key,
      orElse: () => FajrAlarmMode.exact,
    );
  }

  static FajrAlarmMode fromLegacyOffset(int offset) {
    switch (offset) {
      case 60:
        return FajrAlarmMode.preset60;
      case 45:
        return FajrAlarmMode.preset45;
      case 30:
        return FajrAlarmMode.preset30;
      case 15:
        return FajrAlarmMode.preset15;
      default:
        return FajrAlarmMode.exact;
    }
  }
}

enum AlarmDismissalMethod {
  normal(
    'normal',
    'Normal Dismiss',
    'Turn off your alarm normally without completing a task.',
  ),
  longPress(
    'long_press',
    'Long Press Challenge',
    'Press and hold continuously for the chosen duration.',
  ),
  tap(
    'tap',
    'Tap Challenge',
    'Tap five targets on the screen to turn off the alarm.',
  ),
  swipe(
    'swipe',
    'Swipe Challenge',
    'Perform five valid swipes in the displayed direction.',
  ),
  quickMath(
    'quick_math',
    'Quick Math',
    'Answer one simple arithmetic question correctly.',
  ),
  shake(
    'shake',
    'Shake Challenge',
    'Shake your phone intentionally to dismiss the alarm.',
  );

  final String key;
  final String label;
  final String description;

  const AlarmDismissalMethod(this.key, this.label, this.description);

  static AlarmDismissalMethod fromKey(String? key) {
    return AlarmDismissalMethod.values.firstWhere(
      (m) => m.key == key,
      orElse: () => AlarmDismissalMethod.normal,
    );
  }
}

enum MathDifficulty {
  easy('easy', 'Easy'),
  medium('medium', 'Medium');

  final String key;
  final String label;

  const MathDifficulty(this.key, this.label);

  static MathDifficulty fromKey(String? key) {
    return MathDifficulty.values.firstWhere(
      (d) => d.key == key,
      orElse: () => MathDifficulty.easy,
    );
  }
}

class AlarmSettings {
  final int id;
  final bool enabled;
  final FajrAlarmMode mode;
  final int offsetMinutes;
  final int? manualHour;
  final int? manualMinute;
  final String soundKey; // 'default_alarm', 'gentle_chime'
  final bool vibrate;
  final int snoozeMinutes;
  final AlarmDismissalMethod dismissalMethod;
  final int longPressSeconds; // 3, 5, 7, 10, 15
  final MathDifficulty mathDifficulty;
  final int shakeCount; // 3 or 5

  const AlarmSettings({
    this.id = 1,
    required this.enabled,
    required this.mode,
    required this.offsetMinutes,
    this.manualHour,
    this.manualMinute,
    required this.soundKey,
    required this.vibrate,
    required this.snoozeMinutes,
    this.dismissalMethod = AlarmDismissalMethod.normal,
    this.longPressSeconds = 5,
    this.mathDifficulty = MathDifficulty.easy,
    this.shakeCount = 3,
  });

  factory AlarmSettings.defaults() {
    return const AlarmSettings(
      id: 1,
      enabled: true,
      mode: FajrAlarmMode.exact,
      offsetMinutes: 0,
      manualHour: null,
      manualMinute: null,
      soundKey: 'default_alarm',
      vibrate: true,
      snoozeMinutes: 10,
      dismissalMethod: AlarmDismissalMethod.normal,
      longPressSeconds: 5,
      mathDifficulty: MathDifficulty.easy,
      shakeCount: 3,
    );
  }

  static const List<int> allowedOffsets = [60, 45, 30, 15, 0];
  static const List<int> allowedLongPressDurations = [3, 5, 7, 10, 15];
  static const List<int> allowedShakeCounts = [3, 5];

  bool get isManual => mode == FajrAlarmMode.manual;

  String get offsetLabel {
    if (mode == FajrAlarmMode.manual &&
        manualHour != null &&
        manualMinute != null) {
      final hh = manualHour.toString().padLeft(2, '0');
      final mm = manualMinute.toString().padLeft(2, '0');
      return 'Manual ($hh:$mm)';
    }
    return mode.label;
  }

  /// Checks whether [hour]:[minute] falls inside [schedule.fajr, schedule.sunrise).
  static bool isWithinFajrWindow(
    DailyPrayerSchedule schedule,
    int hour,
    int minute,
  ) {
    final fajr = schedule.fajr;
    final sunrise = schedule.sunrise;
    final fajrMins = fajr.hour * 60 + fajr.minute;
    final sunriseMins = sunrise.hour * 60 + sunrise.minute;
    final candidateMins = hour * 60 + minute;
    return candidateMins >= fajrMins && candidateMins < sunriseMins;
  }

  /// Resolves the exact trigger DateTime for [schedule], or null if manual time
  /// is missing or outside the [Fajr, before Sunrise) window.
  DateTime? resolveTriggerForSchedule(DailyPrayerSchedule schedule) {
    if (mode != FajrAlarmMode.manual) {
      return schedule.fajr.subtract(Duration(minutes: mode.offsetMinutes));
    }
    if (manualHour == null || manualMinute == null) return null;
    if (!isWithinFajrWindow(schedule, manualHour!, manualMinute!)) {
      return null;
    }
    final fajr = schedule.fajr;
    if (fajr is tz.TZDateTime) {
      return tz.TZDateTime(
        fajr.location,
        fajr.year,
        fajr.month,
        fajr.day,
        manualHour!,
        manualMinute!,
      );
    }
    return DateTime(
      fajr.year,
      fajr.month,
      fajr.day,
      manualHour!,
      manualMinute!,
    );
  }

  AlarmSettings copyWith({
    bool? enabled,
    FajrAlarmMode? mode,
    int? offsetMinutes,
    int? manualHour,
    int? manualMinute,
    bool clearManualTime = false,
    String? soundKey,
    bool? vibrate,
    int? snoozeMinutes,
    AlarmDismissalMethod? dismissalMethod,
    int? longPressSeconds,
    MathDifficulty? mathDifficulty,
    int? shakeCount,
  }) {
    final FajrAlarmMode nextMode;
    if (mode != null) {
      nextMode = mode;
    } else if (offsetMinutes != null) {
      nextMode = FajrAlarmMode.fromLegacyOffset(offsetMinutes);
    } else {
      nextMode = this.mode;
    }
    return AlarmSettings(
      id: id,
      enabled: enabled ?? this.enabled,
      mode: nextMode,
      offsetMinutes: offsetMinutes ?? nextMode.offsetMinutes,
      manualHour: clearManualTime ? null : (manualHour ?? this.manualHour),
      manualMinute: clearManualTime
          ? null
          : (manualMinute ?? this.manualMinute),
      soundKey: soundKey ?? this.soundKey,
      vibrate: vibrate ?? this.vibrate,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      dismissalMethod: dismissalMethod ?? this.dismissalMethod,
      longPressSeconds: longPressSeconds ?? this.longPressSeconds,
      mathDifficulty: mathDifficulty ?? this.mathDifficulty,
      shakeCount: shakeCount ?? this.shakeCount,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'enabled': enabled ? 1 : 0,
    'offset_minutes': offsetMinutes,
    'alarm_mode': mode.key,
    'manual_hour': manualHour,
    'manual_minute': manualMinute,
    'sound_key': soundKey,
    'vibrate': vibrate ? 1 : 0,
    'snooze_minutes': snoozeMinutes,
    'dismissal_method': dismissalMethod.key,
    'long_press_seconds': longPressSeconds,
    'math_difficulty': mathDifficulty.key,
    'shake_count': shakeCount,
  };

  factory AlarmSettings.fromMap(Map<String, dynamic> map) {
    final rawOffset = (map['offset_minutes'] as int?) ?? 0;
    final rawMode = map['alarm_mode'] as String?;
    final resolvedMode = rawMode != null && rawMode.isNotEmpty
        ? FajrAlarmMode.fromKey(rawMode)
        : FajrAlarmMode.fromLegacyOffset(rawOffset);

    final rawLp = (map['long_press_seconds'] as int?) ?? 5;
    final rawShake = (map['shake_count'] as int?) ?? 3;

    return AlarmSettings(
      id: (map['id'] as int?) ?? 1,
      enabled: ((map['enabled'] as int?) ?? 1) == 1,
      mode: resolvedMode,
      offsetMinutes: resolvedMode == FajrAlarmMode.manual
          ? 0
          : resolvedMode.offsetMinutes,
      manualHour: map['manual_hour'] as int?,
      manualMinute: map['manual_minute'] as int?,
      soundKey: (map['sound_key'] as String?) ?? 'default_alarm',
      vibrate: ((map['vibrate'] as int?) ?? 1) == 1,
      snoozeMinutes: (map['snooze_minutes'] as int?) ?? 10,
      dismissalMethod: AlarmDismissalMethod.fromKey(
        map['dismissal_method'] as String?,
      ),
      longPressSeconds: allowedLongPressDurations.contains(rawLp) ? rawLp : 5,
      mathDifficulty: MathDifficulty.fromKey(map['math_difficulty'] as String?),
      shakeCount: allowedShakeCounts.contains(rawShake) ? rawShake : 3,
    );
  }
}
