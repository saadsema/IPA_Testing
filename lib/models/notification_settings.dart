import 'prayer_type.dart';

class PrayerNotificationConfig {
  final PrayerType prayerType;
  final bool enabled;
  final bool soundEnabled;
  final bool vibrate;
  final int preReminderMinutes; // 0 = off, or 5, 10, 15, 30
  final bool atPrayerTime;

  const PrayerNotificationConfig({
    required this.prayerType,
    required this.enabled,
    required this.soundEnabled,
    required this.vibrate,
    required this.preReminderMinutes,
    required this.atPrayerTime,
  });

  factory PrayerNotificationConfig.defaultFor(PrayerType type) {
    return PrayerNotificationConfig(
      prayerType: type,
      enabled: true,
      soundEnabled: true,
      vibrate: true,
      preReminderMinutes: type == PrayerType.fajr ? 0 : 10,
      atPrayerTime: true,
    );
  }

  PrayerNotificationConfig copyWith({
    bool? enabled,
    bool? soundEnabled,
    bool? vibrate,
    int? preReminderMinutes,
    bool? atPrayerTime,
  }) {
    return PrayerNotificationConfig(
      prayerType: prayerType,
      enabled: enabled ?? this.enabled,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrate: vibrate ?? this.vibrate,
      preReminderMinutes: preReminderMinutes ?? this.preReminderMinutes,
      atPrayerTime: atPrayerTime ?? this.atPrayerTime,
    );
  }

  Map<String, dynamic> toMap() => {
    'prayer_type': prayerType.key,
    'enabled': enabled ? 1 : 0,
    'sound_enabled': soundEnabled ? 1 : 0,
    'vibrate': vibrate ? 1 : 0,
    'pre_reminder_minutes': preReminderMinutes,
    'at_prayer_time': atPrayerTime ? 1 : 0,
  };

  factory PrayerNotificationConfig.fromMap(Map<String, dynamic> map) {
    return PrayerNotificationConfig(
      prayerType: PrayerType.fromKey((map['prayer_type'] as String?) ?? 'fajr'),
      enabled: ((map['enabled'] as int?) ?? 1) == 1,
      soundEnabled: ((map['sound_enabled'] as int?) ?? 1) == 1,
      vibrate: ((map['vibrate'] as int?) ?? 1) == 1,
      preReminderMinutes: (map['pre_reminder_minutes'] as int?) ?? 0,
      atPrayerTime: ((map['at_prayer_time'] as int?) ?? 1) == 1,
    );
  }
}
